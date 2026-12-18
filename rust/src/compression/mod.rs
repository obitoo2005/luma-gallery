//! Decoding, encoding and thumbnail generation on top of the `image` crate.

use std::io::Cursor;
use std::path::Path;

use image::codecs::jpeg::JpegEncoder;
use image::codecs::webp::WebPEncoder;
use image::imageops::FilterType;
use image::{DynamicImage, ExtendedColorType, ImageFormat, ImageReader};

use crate::metadata;

pub fn decode(path: Option<&Path>, bytes: Option<&[u8]>) -> Result<DynamicImage, String> {
    if let Some(path) = path {
        let reader = ImageReader::open(path)
            .map_err(|e| format!("Could not open image: {e}"))?
            .with_guessed_format()
            .map_err(|e| format!("Could not read image format: {e}"))?;
        return reader.decode().map_err(|e| format!("Unsupported or corrupt image: {e}"));
    }
    if let Some(bytes) = bytes {
        if bytes.is_empty() {
            return Err("No image data".to_owned());
        }
        return image::load_from_memory(bytes)
            .map_err(|e| format!("Unsupported or corrupt image: {e}"));
    }
    Err("No image source provided".to_owned())
}

pub fn exif_orientation(path: Option<&Path>, bytes: Option<&[u8]>) -> u32 {
    let info = if let Some(path) = path {
        metadata::read_exif_file(path).ok()
    } else if let Some(bytes) = bytes {
        metadata::read_exif_bytes(bytes).ok()
    } else {
        None
    };
    info.map(|i| i.orientation.clamp(1, 8) as u32).unwrap_or(1)
}

/// Applies EXIF orientation so pixels are stored upright.
pub fn apply_orientation(image: DynamicImage, orientation: u32) -> DynamicImage {
    match orientation {
        2 => image.fliph(),
        3 => image.rotate180(),
        4 => image.flipv(),
        5 => image.fliph().rotate270(),
        6 => image.rotate90(),
        7 => image.fliph().rotate90(),
        8 => image.rotate270(),
        _ => image,
    }
}

pub fn decode_upright(path: Option<&Path>, bytes: Option<&[u8]>) -> Result<DynamicImage, String> {
    let image = decode(path, bytes)?;
    let orientation = exif_orientation(path, bytes);
    Ok(apply_orientation(image, orientation))
}

pub fn encode_jpeg(image: &DynamicImage, quality: u8) -> Result<Vec<u8>, String> {
    let rgb = image.to_rgb8();
    let mut out = Vec::new();
    let mut encoder = JpegEncoder::new_with_quality(&mut out, quality.clamp(1, 100));
    encoder
        .encode_image(&DynamicImage::ImageRgb8(rgb))
        .map_err(|e| format!("JPEG encoding failed: {e}"))?;
    Ok(out)
}

pub fn encode_png(image: &DynamicImage) -> Result<Vec<u8>, String> {
    let mut out = Vec::new();
    image
        .write_to(&mut Cursor::new(&mut out), ImageFormat::Png)
        .map_err(|e| format!("PNG encoding failed: {e}"))?;
    Ok(out)
}

/// The `image` crate ships a lossless WebP encoder; exports are therefore
/// mathematically lossless WebP (larger than lossy WebP but artifact-free).
pub fn encode_webp(image: &DynamicImage) -> Result<Vec<u8>, String> {
    let rgba = image.to_rgba8();
    let mut out = Vec::new();
    let encoder = WebPEncoder::new_lossless(&mut out);
    encoder
        .encode(rgba.as_raw(), rgba.width(), rgba.height(), ExtendedColorType::Rgba8)
        .map_err(|e| format!("WebP encoding failed: {e}"))?;
    Ok(out)
}

pub fn encode(image: &DynamicImage, format: &str, quality: u8) -> Result<(Vec<u8>, &'static str), String> {
    match format.to_ascii_lowercase().as_str() {
        "jpeg" | "jpg" => Ok((encode_jpeg(image, quality)?, "image/jpeg")),
        "png" => Ok((encode_png(image)?, "image/png")),
        "webp" => Ok((encode_webp(image)?, "image/webp")),
        other => Err(format!("Unsupported output format: {other}")),
    }
}

pub fn resize_max(image: DynamicImage, max_dimension: u32) -> DynamicImage {
    if max_dimension == 0 {
        return image;
    }
    let (w, h) = (image.width(), image.height());
    if w <= max_dimension && h <= max_dimension {
        return image;
    }
    let scale = max_dimension as f32 / w.max(h) as f32;
    let nw = ((w as f32 * scale).round() as u32).max(1);
    let nh = ((h as f32 * scale).round() as u32).max(1);
    image.resize_exact(nw, nh, FilterType::Lanczos3)
}

/// Produces a small JPEG preview (used for vault thumbnails and quick shares).
pub fn thumbnail(
    path: Option<&Path>,
    bytes: Option<&[u8]>,
    max_size: u32,
    quality: u8,
) -> Result<Vec<u8>, String> {
    let image = decode_upright(path, bytes)?;
    let max_size = max_size.clamp(16, 2048);
    let (w, h) = (image.width(), image.height());
    let scale = max_size as f32 / w.max(h) as f32;
    let thumb = if scale < 1.0 {
        let nw = ((w as f32 * scale).round() as u32).max(1);
        let nh = ((h as f32 * scale).round() as u32).max(1);
        image.resize_exact(nw, nh, FilterType::Triangle)
    } else {
        image
    };
    encode_jpeg(&thumb, quality)
}

#[cfg(test)]
mod tests {
    use super::*;
    use image::{Rgb, RgbImage};

    fn sample_png() -> Vec<u8> {
        let mut img = RgbImage::new(40, 20);
        for (x, y, p) in img.enumerate_pixels_mut() {
            *p = Rgb([(x * 6) as u8, (y * 12) as u8, 128]);
        }
        let mut out = Vec::new();
        DynamicImage::ImageRgb8(img)
            .write_to(&mut Cursor::new(&mut out), ImageFormat::Png)
            .unwrap();
        out
    }

    #[test]
    fn encodes_jpeg_png_webp_and_thumbnail() {
        let png = sample_png();
        let decoded = decode(None, Some(&png)).unwrap();
        assert_eq!((decoded.width(), decoded.height()), (40, 20));
        let jpeg = encode_jpeg(&decoded, 85).unwrap();
        assert!(jpeg.starts_with(&[0xFF, 0xD8]));
        let webp = encode_webp(&decoded).unwrap();
        assert!(webp.starts_with(b"RIFF"));
        let thumb = thumbnail(None, Some(&png), 20, 70).unwrap();
        let thumb_img = decode(None, Some(&thumb)).unwrap();
        assert_eq!(thumb_img.width(), 20);
        assert_eq!(thumb_img.height(), 10);
        // Minimum bounds are enforced so tiny requests still yield decodable thumbs.
        let tiny = thumbnail(None, Some(&png), 2, 70).unwrap();
        let tiny_img = decode(None, Some(&tiny)).unwrap();
        assert_eq!(tiny_img.width(), 16);
        assert_eq!(tiny_img.height(), 8);
    }

    #[test]
    fn rejects_garbage_input() {
        assert!(decode(None, Some(b"not an image")).is_err());
    }
}
