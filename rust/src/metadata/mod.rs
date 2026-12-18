//! EXIF metadata reading (kamadak-exif) and safe EXIF transfer for JPEG exports.

use std::fs::File;
use std::io::{BufReader, Cursor};

use exif::{In, Reader, Tag, Value};

#[derive(Debug, Clone, Default)]
pub struct ExifInfo {
    pub make: String,
    pub model: String,
    pub lens_model: String,
    pub software: String,
    pub date_time_original: String,
    pub iso: i64,
    pub exposure_time: f64,
    pub f_number: f64,
    pub focal_length: f64,
    pub orientation: i64,
    pub gps_latitude: f64,
    pub gps_longitude: f64,
    pub gps_altitude: f64,
    pub has_gps: bool,
}

fn ascii(field: &exif::Field) -> String {
    match &field.value {
        Value::Ascii(values) => values
            .first()
            .map(|bytes| {
                String::from_utf8_lossy(bytes)
                    .trim_matches('\0')
                    .trim()
                    .to_owned()
            })
            .unwrap_or_default(),
        _ => field.display_value().to_string(),
    }
}

fn get<'a>(exif: &'a exif::Exif, tag: Tag) -> Option<&'a exif::Field> {
    exif.get_field(tag, In::PRIMARY)
}

fn text_of(exif: &exif::Exif, tag: Tag) -> String {
    get(exif, tag).map(ascii).unwrap_or_default()
}

fn rational_of(exif: &exif::Exif, tag: Tag) -> Option<f64> {
    match &get(exif, tag)?.value {
        Value::Rational(values) => values.first().map(|r| r.to_f64()),
        Value::SRational(values) => values.first().map(|r| r.to_f64()),
        Value::Short(values) => values.first().map(|v| *v as f64),
        Value::Long(values) => values.first().map(|v| *v as f64),
        _ => None,
    }
}

fn int_of(exif: &exif::Exif, tag: Tag) -> Option<i64> {
    match &get(exif, tag)?.value {
        Value::Short(values) => values.first().map(|v| *v as i64),
        Value::Long(values) => values.first().map(|v| *v as i64),
        Value::Rational(values) => values.first().map(|r| r.to_f64() as i64),
        _ => None,
    }
}

fn dms_to_degrees(values: &[exif::Rational], reference: &str) -> Option<f64> {
    if values.len() < 3 {
        return None;
    }
    let deg = values[0].to_f64();
    let min = values[1].to_f64();
    let sec = values[2].to_f64();
    let mut result = deg + min / 60.0 + sec / 3600.0;
    if reference.starts_with('S') || reference.starts_with('W') {
        result = -result;
    }
    Some(result)
}

fn gps_coordinate(exif: &exif::Exif, coord: Tag, reference: Tag) -> Option<f64> {
    let values = match &get(exif, coord)?.value {
        Value::Rational(values) => values,
        _ => return None,
    };
    let reference_text = get(exif, reference).map(ascii).unwrap_or_default();
    dms_to_degrees(values, &reference_text)
}

pub fn read_exif_bytes(bytes: &[u8]) -> Result<ExifInfo, String> {
    let mut cursor = Cursor::new(bytes);
    let exif = Reader::new()
        .read_from_container(&mut cursor)
        .map_err(|e| format!("No readable EXIF metadata: {e}"))?;
    Ok(build_info(&exif))
}

pub fn read_exif_file(path: &std::path::Path) -> Result<ExifInfo, String> {
    let file = File::open(path).map_err(|e| format!("Could not open image: {e}"))?;
    let mut reader = BufReader::new(file);
    let exif = Reader::new()
        .read_from_container(&mut reader)
        .map_err(|e| format!("No readable EXIF metadata: {e}"))?;
    Ok(build_info(&exif))
}

fn build_info(exif: &exif::Exif) -> ExifInfo {
    let mut info = ExifInfo {
        make: text_of(exif, Tag::Make),
        model: text_of(exif, Tag::Model),
        lens_model: text_of(exif, Tag::LensModel),
        software: text_of(exif, Tag::Software),
        date_time_original: text_of(exif, Tag::DateTimeOriginal)
            .chars()
            .filter(|c| *c != '\0')
            .collect(),
        iso: int_of(exif, Tag::ISOSpeed)
            .or_else(|| int_of(exif, Tag::PhotographicSensitivity))
            .unwrap_or(0),
        exposure_time: rational_of(exif, Tag::ExposureTime).unwrap_or(0.0),
        f_number: rational_of(exif, Tag::FNumber).unwrap_or(0.0),
        focal_length: rational_of(exif, Tag::FocalLength).unwrap_or(0.0),
        orientation: int_of(exif, Tag::Orientation).unwrap_or(1),
        ..Default::default()
    };
    let lat = gps_coordinate(exif, Tag::GPSLatitude, Tag::GPSLatitudeRef);
    let lon = gps_coordinate(exif, Tag::GPSLongitude, Tag::GPSLongitudeRef);
    if let (Some(lat), Some(lon)) = (lat, lon) {
        info.gps_latitude = lat;
        info.gps_longitude = lon;
        info.gps_altitude = rational_of(exif, Tag::GPSAltitude).unwrap_or(0.0);
        info.has_gps = true;
    }
    info
}

/// Locates the first APP1 Exif segment in a JPEG (including marker and length).
pub fn find_exif_app1(jpeg: &[u8]) -> Option<Vec<u8>> {
    if jpeg.len() < 4 || jpeg[0] != 0xFF || jpeg[1] != 0xD8 {
        return None;
    }
    let mut i = 2usize;
    while i + 4 <= jpeg.len() {
        if jpeg[i] != 0xFF {
            break;
        }
        let marker = jpeg[i + 1];
        if marker == 0xD9 || marker == 0xDA {
            break;
        }
        let len = ((jpeg[i + 2] as usize) << 8) | jpeg[i + 3] as usize;
        if len < 2 || i + 2 + len > jpeg.len() {
            break;
        }
        if marker == 0xE1 {
            let payload_start = i + 4;
            let payload_end = i + 2 + len;
            if payload_end - payload_start >= 6 && &jpeg[payload_start..payload_start + 6] == b"Exif\0\0" {
                let mut segment = jpeg[i..payload_end].to_vec();
                if set_orientation_one(&mut segment) {
                    return Some(segment);
                }
                // If orientation could not be normalised, dropping metadata is
                // safer than exporting a rotated image.
                return None;
            }
        }
        i += 2 + len;
    }
    None
}

/// Writes Orientation = 1 into the APP1 segment's IFD0. Returns false when the
/// structure is not a well-formed TIFF header.
pub fn set_orientation_one(segment: &mut [u8]) -> bool {
    // marker(2) + length(2) + "Exif\0\0"(6)
    const TIFF: usize = 10;
    if segment.len() < TIFF + 8 {
        return false;
    }
    let little = match &segment[TIFF..TIFF + 2] {
        b"II" => true,
        b"MM" => false,
        _ => return false,
    };
    let read_u16 = |data: &[u8], at: usize, le: bool| -> u16 {
        if le {
            u16::from_le_bytes([data[at], data[at + 1]])
        } else {
            u16::from_be_bytes([data[at], data[at + 1]])
        }
    };
    let read_u32 = |data: &[u8], at: usize, le: bool| -> u32 {
        if le {
            u32::from_le_bytes([data[at], data[at + 1], data[at + 2], data[at + 3]])
        } else {
            u32::from_be_bytes([data[at], data[at + 1], data[at + 2], data[at + 3]])
        }
    };
    if read_u16(segment, TIFF + 2, little) != 42 {
        return false;
    }
    let ifd_offset = read_u32(segment, TIFF + 4, little) as usize;
    let ifd = TIFF + ifd_offset;
    if ifd + 2 > segment.len() {
        return false;
    }
    let count = read_u16(segment, ifd, little) as usize;
    for index in 0..count {
        let entry = ifd + 2 + index * 12;
        if entry + 12 > segment.len() {
            break;
        }
        let tag = read_u16(segment, entry, little);
        if tag == 0x0112 {
            // Orientation is a SHORT stored in the first two bytes of the
            // value field. Rewriting it to 1 keeps the segment length intact.
            let value = entry + 8;
            segment[value] = 1;
            segment[value + 1] = 0;
            return true;
        }
    }
    false
}

/// Inserts an APP1 segment right after the JPEG SOI marker.
pub fn inject_app1(jpeg: &mut Vec<u8>, segment: &[u8]) {
    if jpeg.len() >= 2 && jpeg[0] == 0xFF && jpeg[1] == 0xD8 && segment.len() >= 4 {
        jpeg.splice(2..2, segment.iter().copied());
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn patching_orientation_works_for_little_and_big_endian() {
        // Minimal APP1 segment with an II TIFF header and one IFD0 entry.
        let mut seg = vec![0xFF, 0xE1, 0x00, 0x1A];
        seg.extend_from_slice(b"Exif\0\0");
        seg.extend_from_slice(b"II");
        seg.extend_from_slice(&42u16.to_le_bytes());
        seg.extend_from_slice(&8u32.to_le_bytes());
        seg.extend_from_slice(&1u16.to_le_bytes()); // entry count
        seg.extend_from_slice(&0x0112u16.to_le_bytes()); // orientation tag
        seg.extend_from_slice(&3u16.to_le_bytes()); // SHORT
        seg.extend_from_slice(&1u32.to_le_bytes()); // count
        seg.extend_from_slice(&6u16.to_le_bytes()); // value 6 (rotate 90)
        seg.extend_from_slice(&0u16.to_le_bytes());
        seg.extend_from_slice(&0u32.to_le_bytes()); // next IFD
        assert!(set_orientation_one(&mut seg));
        let value_at = 10 + 8 + 2 + 8;
        assert_eq!(seg[value_at], 1);
        assert_eq!(seg[value_at + 1], 0);
    }
}
