//! Non-destructive edit pipeline. Mirrors `shaders/editor_preview.frag` so the
//! on-screen GPU preview matches the Rust export closely.

use image::imageops::{blur, crop_imm};
use image::{DynamicImage, RgbaImage};
use rayon::prelude::*;

use crate::api::engine::Adjustments;

const LUMA: [f32; 3] = [0.2126, 0.7152, 0.0722];

#[inline]
fn smoothstep(edge0: f32, edge1: f32, x: f32) -> f32 {
    let t = ((x - edge0) / (edge1 - edge0)).clamp(0.0, 1.0);
    t * t * (3.0 - 2.0 * t)
}

#[inline]
fn fract(x: f32) -> f32 {
    x - x.floor()
}

#[inline]
fn dot3(c: [f32; 3], w: [f32; 3]) -> f32 {
    c[0] * w[0] + c[1] * w[1] + c[2] * w[2]
}

fn hash12(px: f32, py: f32) -> f32 {
    let mut p3 = [fract(px * 0.1031), fract(py * 0.1031), fract(px * 0.1031)];
    let d = p3[0] * (p3[1] + 33.33) + p3[1] * (p3[2] + 33.33) + p3[2] * (p3[0] + 33.33);
    p3[0] += d;
    p3[1] += d;
    p3[2] += d;
    fract((p3[0] + p3[1]) * p3[2])
}

fn tone_pass(img: &mut RgbaImage, adj: &Adjustments) {
    let exposure_gain = (adj.exposure * 1.35).exp2();
    let brightness = adj.brightness * 0.22;
    let contrast = 1.0 + adj.contrast * 0.9;
    img.as_mut()
        .par_chunks_exact_mut(4)
        .for_each(|px| {
            let mut c = [
                px[0] as f32 / 255.0,
                px[1] as f32 / 255.0,
                px[2] as f32 / 255.0,
            ];
            for v in &mut c {
                *v = *v * exposure_gain + brightness;
            }
            let lum = dot3(c, LUMA);
            let hi = smoothstep(0.52, 1.0, lum);
            let sh = 1.0 - smoothstep(0.0, 0.55, lum);
            let hi_gain = 1.0 + adj.highlights * 0.55 * hi;
            let sh_add = adj.shadows * 0.20 * sh;
            for v in &mut c {
                *v = *v * hi_gain + sh_add;
            }
            c[0] += adj.temperature * 0.075;
            c[2] -= adj.temperature * 0.075;
            c[1] += adj.tint * 0.06;
            c[0] -= adj.tint * 0.03;
            c[2] -= adj.tint * 0.03;
            for v in &mut c {
                *v = (*v - 0.5) * contrast + 0.5;
            }
            let lum = dot3(c, LUMA);
            let sat_gain = 1.0 + adj.saturation;
            for v in &mut c {
                *v = lum + (*v - lum) * sat_gain;
            }
            let mx = c[0].max(c[1]).max(c[2]);
            let mn = c[0].min(c[1]).min(c[2]);
            let sat = mx - mn;
            let vib_gain = 1.0 + adj.vibrance * 0.55 * (1.0 - sat);
            for v in &mut c {
                *v = lum + (*v - lum) * vib_gain;
            }
            px[0] = (c[0].clamp(0.0, 1.0) * 255.0).round() as u8;
            px[1] = (c[1].clamp(0.0, 1.0) * 255.0).round() as u8;
            px[2] = (c[2].clamp(0.0, 1.0) * 255.0).round() as u8;
        });
}

fn unsharp(img: &RgbaImage, sigma: f32, amount: f32) -> RgbaImage {
    if amount.abs() < 1e-4 {
        return img.clone();
    }
    let soft = blur(img, sigma);
    let mut out = img.clone();
    out.par_chunks_exact_mut(4)
        .zip(soft.as_raw().par_chunks_exact(4))
        .for_each(|(dst, blur_px)| {
            for ch in 0..3 {
                let base = dst[ch] as f32;
                let soft_v = blur_px[ch] as f32;
                dst[ch] = (base + (base - soft_v) * amount).clamp(0.0, 255.0).round() as u8;
            }
        });
    out
}

fn blur_blend(img: &RgbaImage, adj_blur: f32) -> RgbaImage {    if adj_blur <= 0.001 {
        return img.clone();
    }
    let sigma = 0.6 + adj_blur * 12.0;
    let soft = blur(img, sigma);
    let mix = (adj_blur * 1.15).clamp(0.0, 1.0);
    let mut out = img.clone();
    out.par_chunks_exact_mut(4)
        .zip(soft.as_raw().par_chunks_exact(4))
        .for_each(|(dst, soft_px)| {
            for ch in 0..3 {
                let base = dst[ch] as f32;
                let target = soft_px[ch] as f32;
                dst[ch] = (base + (target - base) * mix).clamp(0.0, 255.0).round() as u8;
            }
        });
    out
}

/// Rotates the image by a small angle and scales it just enough that the
/// original frame stays fully covered (no blank corners). Used by the editor's
/// straighten control.
fn straighten(image: &DynamicImage, degrees: f32) -> DynamicImage {
    let angle = degrees.clamp(-45.0, 45.0).to_radians();
    if angle.abs() < 1e-4 {
        return image.clone();
    }
    let src = image.to_rgba8();
    let (w, h) = src.dimensions();
    if w == 0 || h == 0 {
        return image.clone();
    }
    let cos = angle.cos();
    let sin = angle.sin();
    let abs_cos = cos.abs();
    let abs_sin = sin.abs();
    let cover_w = (w as f32 * abs_cos + h as f32 * abs_sin) / w as f32;
    let cover_h = (w as f32 * abs_sin + h as f32 * abs_cos) / h as f32;
    let scale = cover_w.max(cover_h).max(1.0);
    let cx = w as f32 / 2.0;
    let cy = h as f32 / 2.0;
    let row = w as usize;
    let mut out = RgbaImage::new(w, h);
    out.as_mut()
        .par_chunks_exact_mut(row * 4)
        .enumerate()
        .for_each(|(y, line)| {
            for x in 0..row {
                let dx = x as f32 + 0.5 - cx;
                let dy = y as f32 + 0.5 - cy;
                // Inverse mapping for a clockwise rotation in screen space.
                let sx = (dx * cos + dy * sin) / scale + cx - 0.5;
                let sy = (-dx * sin + dy * cos) / scale + cy - 0.5;
                let x0 = sx.floor().max(0.0) as u32;
                let y0 = sy.floor().max(0.0) as u32;
                let x1 = (x0 + 1).min(w - 1);
                let y1 = (y0 + 1).min(h - 1);
                let fx = (sx - sx.floor()).clamp(0.0, 1.0);
                let fy = (sy - sy.floor()).clamp(0.0, 1.0);
                let p00 = src.get_pixel(x0, y0);
                let p10 = src.get_pixel(x1, y0);
                let p01 = src.get_pixel(x0, y1);
                let p11 = src.get_pixel(x1, y1);
                let px = &mut line[x * 4..x * 4 + 4];
                for ch in 0..4 {
                    let top = p00[ch] as f32 * (1.0 - fx) + p10[ch] as f32 * fx;
                    let bottom = p01[ch] as f32 * (1.0 - fx) + p11[ch] as f32 * fx;
                    px[ch] = (top * (1.0 - fy) + bottom * fy).round() as u8;
                }
            }
        });
    DynamicImage::ImageRgba8(out)
}

fn finish_pass(img: &mut RgbaImage, adj: &Adjustments, matrix: &[f32]) {
    let width = img.width() as f32;
    let height = img.height() as f32;
    let has_matrix = matrix.len() == 20;
    let m: [f32; 20] = if has_matrix {
        let mut arr = [0.0f32; 20];
        arr.copy_from_slice(&matrix[..20]);
        arr
    } else {
        [0.0; 20]
    };
    let row = img.width() as usize;
    img.as_mut()
        .par_chunks_exact_mut(row * 4)
        .enumerate()
        .for_each(|(y, line)| {
            for x in 0..row {
                let px = &mut line[x * 4..x * 4 + 4];
                let u = (x as f32 + 0.5) / width;
                let v = (y as f32 + 0.5) / height;
                let mut c = [
                    px[0] as f32 / 255.0,
                    px[1] as f32 / 255.0,
                    px[2] as f32 / 255.0,
                ];
                // Fade
                if adj.fade > 0.001 {
                    for value in &mut c {
                        let faded = *value * 0.80 + 0.13;
                        *value += (faded - *value) * adj.fade;
                    }
                }
                // Vignette
                if adj.vignette > 0.001 {
                    let qx = u - 0.5;
                    let qy = (v - 0.5) * 0.92;
                    let len = (qx * qx + qy * qy).sqrt() * 1.35;
                    let vig = 1.0 - adj.vignette * smoothstep(0.22, 0.78, len);
                    for value in &mut c {
                        *value *= vig;
                    }
                }
                // Grain
                if adj.grain > 0.001 {
                    let lum = dot3(c, LUMA);
                    let n = hash12(
                        x as f32 + adj.grain_seed * 17.0,
                        y as f32 + adj.grain_seed * 17.0,
                    ) - 0.5;
                    let g = n * adj.grain * 0.11 * (1.0 - 0.35 * smoothstep(0.3, 1.0, lum));
                    for value in &mut c {
                        *value += g;
                    }
                }
                // Highlight roll-off, matching the shader.
                for value in &mut c {
                    let v = value.clamp(0.0, 2.0);
                    *value = v / (1.0 + (v - 1.0).max(0.0) * 0.6);
                }
                // Creative filter colour matrix (row-major 4x5, 0..1 space).
                if has_matrix {
                    let a = px[3] as f32 / 255.0;
                    let r = c[0];
                    let g = c[1];
                    let b = c[2];
                    let nr = m[0] * r + m[1] * g + m[2] * b + m[3] * a + m[4];
                    let ng = m[5] * r + m[6] * g + m[7] * b + m[8] * a + m[9];
                    let nb = m[10] * r + m[11] * g + m[12] * b + m[13] * a + m[14];
                    let na = m[15] * r + m[16] * g + m[17] * b + m[18] * a + m[19];
                    c = [nr.clamp(0.0, 1.0), ng.clamp(0.0, 1.0), nb.clamp(0.0, 1.0)];
                    px[3] = (na.clamp(0.0, 1.0) * 255.0).round() as u8;
                }
                px[0] = (c[0].clamp(0.0, 1.0) * 255.0).round() as u8;
                px[1] = (c[1].clamp(0.0, 1.0) * 255.0).round() as u8;
                px[2] = (c[2].clamp(0.0, 1.0) * 255.0).round() as u8;
            }
        });
}

/// Applies transforms and adjustments to an already upright image.
pub fn apply_edit(
    image: DynamicImage,
    adj: &Adjustments,
    color_matrix: &[f32],
) -> Result<DynamicImage, String> {
    let mut edited = image;

    // Rotate, then flip, matching the preview transform order.
    let rotation = ((adj.rotation_degrees % 360) + 360) % 360;
    edited = match rotation {
        90 => edited.rotate90(),
        180 => edited.rotate180(),
        270 => edited.rotate270(),
        _ => edited,
    };
    if adj.flip_horizontal {
        edited = edited.fliph();
    }
    if adj.flip_vertical {
        edited = edited.flipv();
    }
    if adj.straighten_degrees.abs() > 0.001 {
        edited = straighten(&edited, adj.straighten_degrees);
    }

    // Crop in normalised coordinates of the transformed image.
    let (w, h) = (edited.width(), edited.height());
    let left = adj.crop_left.clamp(0.0, 1.0);
    let top = adj.crop_top.clamp(0.0, 1.0);
    let right = adj.crop_right.clamp(0.0, 1.0);
    let bottom = adj.crop_bottom.clamp(0.0, 1.0);
    if left > 0.0001 || top > 0.0001 || right < 0.9999 || bottom < 0.9999 {
        if right - left < 0.01 || bottom - top < 0.01 {
            return Err("Crop area is too small".to_owned());
        }
        let x = (left * w as f32).floor() as u32;
        let y = (top * h as f32).floor() as u32;
        let cw = (((right - left) * w as f32).round() as u32).max(1).min(w - x);
        let ch = (((bottom - top) * h as f32).round() as u32).max(1).min(h - y);
        edited = crop_imm(&edited, x, y, cw, ch).to_image().into();
    }

    let mut rgba = edited.to_rgba8();
    tone_pass(&mut rgba, adj);

    if adj.sharpen.abs() > 0.001 {
        rgba = unsharp(&rgba, 1.2, adj.sharpen * 1.7);
    }
    if adj.clarity.abs() > 0.001 {
        rgba = unsharp(&rgba, 6.0, adj.clarity * 0.9);
    }
    rgba = blur_blend(&rgba, adj.blur);

    finish_pass(&mut rgba, adj, color_matrix);
    Ok(DynamicImage::ImageRgba8(rgba))
}

/// Small helpers kept here so transforms are consistent across modules.
pub fn transform_rotate(image: DynamicImage, degrees: i32) -> DynamicImage {
    match degrees.rem_euclid(360) {
        90 => image.rotate90(),
        180 => image.rotate180(),
        270 => image.rotate270(),
        _ => image,
    }
}

pub fn transform_flip(image: DynamicImage, horizontal: bool) -> DynamicImage {
    if horizontal {
        image.fliph()
    } else {
        image.flipv()
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use image::{Rgb, RgbImage};

    fn test_image() -> DynamicImage {
        let mut img = RgbImage::new(64, 40);
        for (x, y, p) in img.enumerate_pixels_mut() {
            *p = Rgb([(x * 4) as u8, (y * 6) as u8, 90 + ((x + y) % 60) as u8]);
        }
        DynamicImage::ImageRgb8(img)
    }

    #[test]
    fn identity_edit_preserves_pixels() {
        let adj = Adjustments::default();
        let out = apply_edit(test_image(), &adj, &[]).unwrap();
        assert_eq!((out.width(), out.height()), (64, 40));
        let a = test_image().to_rgb8();
        let b = out.to_rgb8();
        let mut diff = 0i32;
        for (pa, pb) in a.pixels().zip(b.pixels()) {
            for c in 0..3 {
                diff += (pa[c] as i32 - pb[c] as i32).abs();
            }
        }
        // Only rounding from the 0..1 conversion is allowed.
        assert!(diff <= 64 * 40 * 3 * 2, "identity drifted too much: {diff}");
    }

    #[test]
    fn rotation_swaps_dimensions() {
        let adj = Adjustments {
            rotation_degrees: 90,
            ..Default::default()
        };
        let out = apply_edit(test_image(), &adj, &[]).unwrap();
        assert_eq!((out.width(), out.height()), (40, 64));
    }

    #[test]
    fn crop_quadrant_and_warm_adjustment_change_output() {
        let adj = Adjustments {
            crop_left: 0.5,
            crop_right: 1.0,
            ..Default::default()
        };
        let cropped = apply_edit(test_image(), &adj, &[]).unwrap();
        assert_eq!((cropped.width(), cropped.height()), (32, 40));

        let warm = Adjustments {
            temperature: 1.0,
            ..Default::default()
        };
        let a = test_image().to_rgb8();
        let b = apply_edit(test_image(), &warm, &[]).unwrap().to_rgb8();
        let mut delta_r = 0i32;
        let mut delta_b = 0i32;
        for (pa, pb) in a.pixels().zip(b.pixels()) {
            delta_r += pb[0] as i32 - pa[0] as i32;
            delta_b += pb[2] as i32 - pa[2] as i32;
        }
        assert!(delta_r > 0, "warming should raise red");
        assert!(delta_b < 0, "warming should lower blue");
    }

    #[test]
    fn matrix_and_vignette_apply() {
        let adj = Adjustments {
            vignette: 1.0,
            ..Default::default()
        };
        let v = apply_edit(test_image(), &adj, &[]).unwrap().to_rgb8();
        let center = v.get_pixel(32, 20)[0];
        let corner = v.get_pixel(0, 0)[0];
        assert!(corner < center, "vignette should darken corners");

        // Swap red and blue via matrix.
        let mut matrix = vec![0.0f32; 20];
        matrix[0] = 0.0; matrix[1] = 0.0; matrix[2] = 1.0;
        matrix[6] = 0.0; matrix[7] = 1.0; matrix[8] = 0.0;
        matrix[10] = 1.0; matrix[11] = 0.0; matrix[12] = 0.0;
        matrix[18] = 1.0;
        let orig = test_image().to_rgb8();
        let swapped = apply_edit(test_image(), &Adjustments::default(), &matrix)
            .unwrap()
            .to_rgb8();
        let p0 = orig.get_pixel(10, 10);
        let s0 = swapped.get_pixel(10, 10);
        assert!((s0[0] as i32 - p0[2] as i32).abs() <= 2);
        assert!((s0[2] as i32 - p0[0] as i32).abs() <= 2);
    }
}
