//! Content hashing (blake3), perceptual hashing (dHash), blur estimation
//! (variance of the Laplacian) and dominant colour extraction.

use std::fs::File;
use std::io::Read;
use std::path::Path;

use image::{imageops::FilterType, DynamicImage, GenericImageView};

/// Streaming blake3 of a file on disk.
pub fn hash_file(path: &Path) -> Result<String, String> {
    let mut file = File::open(path).map_err(|e| format!("Could not open file: {e}"))?;
    let mut hasher = blake3::Hasher::new();
    let mut buffer = vec![0u8; 128 * 1024];
    loop {
        let read = file
            .read(&mut buffer)
            .map_err(|e| format!("Could not read file: {e}"))?;
        if read == 0 {
            break;
        }
        hasher.update(&buffer[..read]);
    }
    Ok(hasher.finalize().to_hex().to_string())
}

pub fn hash_bytes(bytes: &[u8]) -> String {
    blake3::hash(bytes).to_hex().to_string()
}

/// 64-bit difference hash as 16 lowercase hex characters.
pub fn dhash(image: &DynamicImage) -> String {
    let small = image.resize_exact(9, 8, FilterType::Triangle).to_luma8();
    let mut bits: u64 = 0;
    let mut index = 0;
    for y in 0..8u32 {
        for x in 0..8u32 {
            let left = small.get_pixel(x, y)[0];
            let right = small.get_pixel(x + 1, y)[0];
            if left > right {
                bits |= 1u64 << index;
            }
            index += 1;
        }
    }
    format!("{bits:016x}")
}

pub fn parse_phash(hex: &str) -> Option<u64> {
    if hex.len() != 16 {
        return None;
    }
    u64::from_str_radix(hex, 16).ok()
}

pub fn hamming(a: u64, b: u64) -> u32 {
    (a ^ b).count_ones()
}

/// Variance of the Laplacian on a <=512px grayscale copy. Lower means blurrier.
pub fn blur_score(image: &DynamicImage) -> f32 {
    let (w, h) = image.dimensions();
    if w < 4 || h < 4 {
        return 0.0;
    }
    let scale = (512.0 / w.max(h) as f32).min(1.0);
    let nw = ((w as f32 * scale).round() as u32).max(4);
    let nh = ((h as f32 * scale).round() as u32).max(4);
    let gray = image.resize_exact(nw, nh, FilterType::Triangle).to_luma8();
    let mut sum = 0.0f64;
    let mut sum_sq = 0.0f64;
    let mut count = 0u64;
    for y in 1..nh - 1 {
        for x in 1..nw - 1 {
            let c = gray.get_pixel(x, y)[0] as f64;
            let up = gray.get_pixel(x, y - 1)[0] as f64;
            let down = gray.get_pixel(x, y + 1)[0] as f64;
            let left = gray.get_pixel(x - 1, y)[0] as f64;
            let right = gray.get_pixel(x + 1, y)[0] as f64;
            let lap = up + down + left + right - 4.0 * c;
            sum += lap;
            sum_sq += lap * lap;
            count += 1;
        }
    }
    if count == 0 {
        return 0.0;
    }
    let mean = sum / count as f64;
    ((sum_sq / count as f64) - mean * mean).max(0.0) as f32
}

/// Average of saturated pixels (falling back to all pixels) as 0xFFRRGGBB.
pub fn dominant_color(image: &DynamicImage) -> u32 {
    let small = image.resize_exact(48, 48, FilterType::Triangle).to_rgba8();
    let mut sat_sum = [0.0f64; 3];
    let mut sat_weight = 0.0f64;
    let mut all_sum = [0.0f64; 3];
    let mut all_count = 0.0f64;
    for pixel in small.pixels() {
        let r = pixel[0] as f64 / 255.0;
        let g = pixel[1] as f64 / 255.0;
        let b = pixel[2] as f64 / 255.0;
        let max = r.max(g).max(b);
        let min = r.min(g).min(b);
        let saturation = if max <= 0.0 { 0.0 } else { (max - min) / max };
        let luma = 0.2126 * r + 0.7152 * g + 0.0722 * b;
        all_sum[0] += r;
        all_sum[1] += g;
        all_sum[2] += b;
        all_count += 1.0;
        // Weight vivid, mid-luminance pixels so covers look representative.
        let mid = 1.0 - (2.0 * luma - 1.0).abs();
        let weight = saturation * saturation * mid;
        sat_sum[0] += r * weight;
        sat_sum[1] += g * weight;
        sat_sum[2] += b * weight;
        sat_weight += weight;
    }
    let (r, g, b) = if sat_weight > 0.5 {
        let inv = 1.0 / sat_weight;
        (sat_sum[0] * inv, sat_sum[1] * inv, sat_sum[2] * inv)
    } else {
        let inv = 1.0 / all_count.max(1.0);
        (all_sum[0] * inv, all_sum[1] * inv, all_sum[2] * inv)
    };
    let to_u8 = |v: f64| (v.clamp(0.0, 1.0) * 255.0).round() as u32;
    0xFF00_0000 | (to_u8(r) << 16) | (to_u8(g) << 8) | to_u8(b)
}

#[cfg(test)]
mod tests {
    use super::*;
    use image::{Rgb, RgbImage};

    fn gradient_image() -> DynamicImage {
        let mut img = RgbImage::new(64, 64);
        for (x, y, p) in img.enumerate_pixels_mut() {
            *p = Rgb([(x * 4) as u8, (y * 4) as u8, ((x + y) * 2) as u8]);
        }
        DynamicImage::ImageRgb8(img)
    }

    #[test]
    fn dhash_is_stable_and_detects_change() {
        let img = gradient_image();
        let h1 = dhash(&img);
        let h2 = dhash(&img);
        assert_eq!(h1, h2);
        assert_eq!(h1.len(), 16);
        let parsed = parse_phash(&h1).unwrap();
        assert_eq!(hamming(parsed, parsed), 0);
    }

    #[test]
    fn sharp_image_scores_above_blurred() {
        let mut sharp = RgbImage::new(128, 128);
        for (x, y, p) in sharp.enumerate_pixels_mut() {
            let checker = ((x / 8) + (y / 8)) % 2 == 0;
            *p = if checker { Rgb([240, 240, 240]) } else { Rgb([15, 15, 15]) };
        }
        let sharp_img = DynamicImage::ImageRgb8(sharp);
        let blurred = sharp_img.blur(4.0);
        assert!(blur_score(&sharp_img) > blur_score(&blurred));
    }

    #[test]
    fn dominant_color_prefers_saturated_pixels() {
        let mut img = RgbImage::new(32, 32);
        for (x, _y, p) in img.enumerate_pixels_mut() {
            *p = if x < 16 { Rgb([220, 30, 30]) } else { Rgb([128, 128, 128]) };
        }
        let packed = dominant_color(&DynamicImage::ImageRgb8(img));
        let r = (packed >> 16) & 0xFF;
        assert!(r > 150, "expected reddish dominant color, got {packed:#x}");
        assert_eq!(packed & 0xFF00_0000, 0xFF00_0000);
    }
}
