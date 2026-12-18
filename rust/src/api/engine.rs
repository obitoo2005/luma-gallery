//! Public Rust API exposed to Dart through flutter_rust_bridge.
//! Every function is plain synchronous Rust; flutter_rust_bridge runs them on
//! its worker pool so the Flutter UI isolate is never blocked.

use std::path::Path;

use crate::{compression, duplicates, encryption, hashing, image_processing, metadata};

#[derive(Clone, Debug)]
pub struct Adjustments {
    pub exposure: f32,
    pub contrast: f32,
    pub brightness: f32,
    pub highlights: f32,
    pub shadows: f32,
    pub saturation: f32,
    pub vibrance: f32,
    pub temperature: f32,
    pub tint: f32,
    pub fade: f32,
    pub vignette: f32,
    pub grain: f32,
    pub blur: f32,
    pub sharpen: f32,
    pub clarity: f32,
    pub rotation_degrees: i32,
    pub straighten_degrees: f32,
    pub flip_horizontal: bool,
    pub flip_vertical: bool,
    pub crop_left: f32,
    pub crop_top: f32,
    pub crop_right: f32,
    pub crop_bottom: f32,
    pub grain_seed: f32,
}

impl Default for Adjustments {
    fn default() -> Self {
        Self {
            exposure: 0.0,
            contrast: 0.0,
            brightness: 0.0,
            highlights: 0.0,
            shadows: 0.0,
            saturation: 0.0,
            vibrance: 0.0,
            temperature: 0.0,
            tint: 0.0,
            fade: 0.0,
            vignette: 0.0,
            grain: 0.0,
            blur: 0.0,
            sharpen: 0.0,
            clarity: 0.0,
            rotation_degrees: 0,
            straighten_degrees: 0.0,
            flip_horizontal: false,
            flip_vertical: false,
            crop_left: 0.0,
            crop_top: 0.0,
            crop_right: 1.0,
            crop_bottom: 1.0,
            grain_seed: 0.0,
        }
    }
}

#[derive(Clone, Debug)]
pub struct EditRequest {
    /// Absolute file path, or empty when `input_bytes` is used.
    pub input_path: String,
    /// Encoded image bytes (used when path access is unavailable), or empty.
    pub input_bytes: Vec<u8>,
    /// "jpeg", "png" or "webp".
    pub format: String,
    /// 1..100.
    pub quality: u8,
    /// 0 keeps full resolution.
    pub max_dimension: u32,
    pub preserve_metadata: bool,
    /// Row-major 4x5 colour matrix in 0..1 space; empty means identity.
    pub color_matrix: Vec<f32>,
    pub adjustments: Adjustments,
}

#[derive(Clone, Debug)]
pub struct ProcessedImage {
    pub bytes: Vec<u8>,
    pub width: u32,
    pub height: u32,
    pub mime_type: String,
}

pub fn edit_image(request: EditRequest) -> Result<ProcessedImage, String> {
    let path = if request.input_path.is_empty() {
        None
    } else {
        Some(Path::new(&request.input_path))
    };
    let bytes = if request.input_bytes.is_empty() {
        None
    } else {
        Some(request.input_bytes.as_slice())
    };
    let source = compression::decode_upright(path, bytes)?;
    let edited = image_processing::apply_edit(source, &request.adjustments, &request.color_matrix)?;
    let edited = compression::resize_max(edited, request.max_dimension);
    let format = if request.format.trim().is_empty() {
        "jpeg".to_owned()
    } else {
        request.format.trim().to_ascii_lowercase()
    };
    let (mut output, mime) = compression::encode(&edited, &format, request.quality.max(1))?;

    if request.preserve_metadata && matches!(format.as_str(), "jpeg" | "jpg") {
        let original = if let Some(path) = path {
            std::fs::read(path).ok()
        } else {
            bytes.map(|b| b.to_vec())
        };
        if let Some(original) = original {
            if let Some(segment) = metadata::find_exif_app1(&original) {
                metadata::inject_app1(&mut output, &segment);
            }
        }
    }

    Ok(ProcessedImage {
        bytes: output,
        width: edited.width(),
        height: edited.height(),
        mime_type: mime.to_owned(),
    })
}

pub fn generate_thumbnail(
    path: String,
    bytes: Vec<u8>,
    max_size: u32,
    quality: u8,
) -> Result<Vec<u8>, String> {
    let path_ref = if path.is_empty() {
        None
    } else {
        Some(Path::new(&path))
    };
    let bytes_ref = if bytes.is_empty() {
        None
    } else {
        Some(bytes.as_slice())
    };
    compression::thumbnail(path_ref, bytes_ref, max_size, quality)
}

#[derive(Clone, Debug)]
pub struct ImageAnalysis {
    pub content_hash: String,
    pub phash: String,
    pub blur_score: f32,
    pub dominant_color: u32,
    pub width: u32,
    pub height: u32,
}

pub fn analyze_image(path: String, bytes: Vec<u8>) -> Result<ImageAnalysis, String> {
    let path_ref = if path.is_empty() {
        None
    } else {
        Some(Path::new(&path))
    };
    let bytes_ref = if bytes.is_empty() {
        None
    } else {
        Some(bytes.as_slice())
    };
    let image = compression::decode_upright(path_ref, bytes_ref)?;
    let content_hash = if let Some(path) = path_ref {
        hashing::hash_file(path)?
    } else {
        hashing::hash_bytes(bytes_ref.unwrap_or(&[]))
    };
    Ok(ImageAnalysis {
        content_hash,
        phash: hashing::dhash(&image),
        blur_score: hashing::blur_score(&image),
        dominant_color: hashing::dominant_color(&image),
        width: image.width(),
        height: image.height(),
    })
}

pub fn hash_file(path: String) -> Result<String, String> {
    hashing::hash_file(Path::new(&path))
}

#[derive(Clone, Debug, Default)]
pub struct ExifData {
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

pub fn read_exif(path: String, bytes: Vec<u8>) -> Result<ExifData, String> {
    let info = if path.is_empty() {
        metadata::read_exif_bytes(&bytes)?
    } else {
        metadata::read_exif_file(Path::new(&path))?
    };
    Ok(ExifData {
        make: info.make,
        model: info.model,
        lens_model: info.lens_model,
        software: info.software,
        date_time_original: info.date_time_original,
        iso: info.iso,
        exposure_time: info.exposure_time,
        f_number: info.f_number,
        focal_length: info.focal_length,
        orientation: info.orientation,
        gps_latitude: info.gps_latitude,
        gps_longitude: info.gps_longitude,
        gps_altitude: info.gps_altitude,
        has_gps: info.has_gps,
    })
}

#[derive(Clone, Debug, Default)]
pub struct ScanItem {
    pub id: String,
    pub content_hash: String,
    pub phash: String,
    pub blur_score: f32,
    pub size_bytes: i64,
    pub is_video: bool,
}

#[derive(Clone, Debug)]
pub struct DuplicateGroup {
    pub kind: String,
    pub ids: Vec<String>,
    pub max_distance: i32,
}

pub fn find_duplicate_groups(
    items: Vec<ScanItem>,
    similar_threshold: u32,
) -> Vec<DuplicateGroup> {
    let mapped: Vec<duplicates::DupScanItem> = items
        .into_iter()
        .map(|item| duplicates::DupScanItem {
            id: item.id,
            content_hash: item.content_hash,
            phash: item.phash,
            blur_score: item.blur_score,
            size_bytes: item.size_bytes,
            is_video: item.is_video,
        })
        .collect();
    duplicates::find_duplicate_groups(&mapped, similar_threshold.min(64))
        .into_iter()
        .map(|group| DuplicateGroup {
            kind: group.kind,
            ids: group.ids,
            max_distance: group.max_distance,
        })
        .collect()
}

// --- Private vault cryptography -------------------------------------------

pub fn vault_generate_key() -> Vec<u8> {
    encryption::generate_key()
}

pub fn vault_encrypt_bytes(plain: Vec<u8>, key: Vec<u8>) -> Result<Vec<u8>, String> {
    encryption::encrypt_bytes(&plain, &key)
}

pub fn vault_decrypt_bytes(encrypted: Vec<u8>, key: Vec<u8>) -> Result<Vec<u8>, String> {
    encryption::decrypt_bytes(&encrypted, &key)
}

#[derive(Clone, Debug)]
pub struct EncryptOutcome {
    pub plain_size: i64,
    pub plain_hash: String,
}

pub fn vault_encrypt_file(
    src_path: String,
    dst_path: String,
    key: Vec<u8>,
) -> Result<EncryptOutcome, String> {
    let outcome = encryption::encrypt_file(Path::new(&src_path), Path::new(&dst_path), &key)?;
    Ok(EncryptOutcome {
        plain_size: outcome.plain_size,
        plain_hash: outcome.plain_hash,
    })
}

#[derive(Clone, Debug)]
pub struct DecryptOutcome {
    pub plain_size: i64,
    pub plain_hash: String,
}

pub fn vault_decrypt_file(
    src_path: String,
    dst_path: String,
    key: Vec<u8>,
) -> Result<DecryptOutcome, String> {
    let outcome = encryption::decrypt_file(Path::new(&src_path), Path::new(&dst_path), &key)?;
    Ok(DecryptOutcome {
        plain_size: outcome.plain_size,
        plain_hash: outcome.plain_hash,
    })
}

/// Decrypts the encrypted file without writing plaintext, returning the
/// blake3 hash of the plaintext for import verification.
pub fn vault_verify_file(encrypted_path: String, key: Vec<u8>) -> Result<String, String> {
    let outcome = encryption::verify_file(Path::new(&encrypted_path), &key)?;
    Ok(outcome.plain_hash)
}

pub fn pin_hash(pin: String, salt_hex: String, iterations: u32) -> Result<String, String> {
    encryption::pin_hash(&pin, &salt_hex, iterations)
}

pub fn random_salt_hex() -> String {
    encryption::random_salt_hex()
}

#[allow(dead_code)]
fn _keep_transforms_linked() {
    // Ensures helper transforms remain compiled in release builds for future
    // platform integrations.
    let _ = image_processing::transform_rotate;
    let _ = image_processing::transform_flip;
}
