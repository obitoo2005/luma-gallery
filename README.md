# Luma Gallery

A private, offline-first Android photo and video gallery built with **Flutter**, **Dart**, **Rust** (`flutter_rust_bridge`), **Impeller GPU fragment shaders**, and native **Android MediaStore / Keystore / Kotlin** integration.

> **100% Offline & Private:** Zero ads, zero accounts, zero analytics, zero telemetry, zero cloud uploads.

---

## Key Features

- **Shader-Based Liquid Glass UI:** Custom Impeller GLSL fragment shader (`shaders/liquid_glass.frag`) providing optical refraction, thickness-based edge distortion, chromatic dispersion, dynamic specular highlights, Fresnel rim reflections, interactive pointer deformation, and automatic fallback to translucent blur or flat surfaces on unsupported devices.
- **Appearance & Themes:** System, Light, Dark, and pure-black AMOLED modes, optional Material You dynamic colors, custom accent swatches, configurable Liquid Glass quality (`Auto`, `High`, `Balanced`, `Low`, `Disabled`), motion intensity / reduced-motion support, and haptic feedback.
- **Photos Grid:** Chronological date-grouped grid (`Today`, `Yesterday`, date), 2–6 columns with pinch-to-resize, fast-scroll timeline scrubber, sticky/toggleable date headers, video duration & favorite overlays, drag-to-select, and sorting by date, name, size, or type.
- **Albums:** Physical MediaStore folders with photographic covers, custom cover picker, pin/hide albums, grid/list toggle, media counts, approximate storage usage, and safe virtual collections.
- **Full-Screen Photo Viewer:** Edge-to-edge swipe navigation, Hero transitions, pinch-to-zoom, double-tap zoom, swipe-down dismiss, slideshow mode, floating Liquid Glass toolbar, full EXIF & GPS info sheet with tap-to-copy, wallpaper setting, and open-with integration.
- **Hardware-Accelerated Video Player:** Play/pause, seekable timeline, 0.25x–3x playback speed, double-tap ±10s seek, vertical drag brightness & volume gestures, aspect-ratio modes (fit/fill/16:9), frame capture to gallery, Picture-in-Picture, sidecar `.srt`/`.vtt` subtitles, and playback position resume.
- **Non-Destructive Photo Editor:** Dark workspace with real-time GPU shader preview (`shaders/editor_preview.frag`), 15 image adjustments, curated filter presets with intensity control, freeform & preset crop/rotate/flip/straighten, freehand drawing, text overlays, watermark, undo/redo, press-and-hold before/after compare, and Rust-powered export (JPEG/PNG/WebP, quality, resolution cap, EXIF preservation/removal, save as copy or replace original with consent).
- **Offline Search & Smart Collections:** Search by filename, album, date/month/year, extension, media type, tags, dimensions, or resolution; smart collections for Favorites, Recently Added, Memories, On This Day, Screenshots, Downloads, Videos, Screen Recordings, GIFs, Large Files, Portraits, Landscapes, Duplicates, Similar, and Blurry photos.
- **Storage Cleaner (Rust-Powered):** Device storage breakdown, exact duplicate detection (`blake3`), perceptual similarity (`dHash`), blurry photo detection, large file cleanup, side-by-side duplicate comparison, and batch compression/conversion.
- **Private Vault:** AES-256-GCM encrypted media storage with Android Keystore key wrapping (with PBKDF2 PIN fallback), biometric unlock, auto-lock timeout, `FLAG_SECURE` screenshot blocking, verified encrypted import, and clean recovery/reset warnings.
- **Recently Deleted (Trash):** App-managed backup & restore flow with multi-select, permanent deletion confirmation, and retention tracking.

---

## Technology Stack

- **UI:** Flutter (3.50.1) + Dart + Impeller + `material_ui`
- **State & Routing:** `flutter_riverpod` + `go_router`
- **Database:** SQLite via `drift` (`drift` + `sqlite3_flutter_libs`)
- **Native Processing Engine:** Rust via `flutter_rust_bridge` 2.11.1 (`image`, `fast_image_resize`, `kamadak-exif`, `rayon`, `blake3`, `aes-gcm`, `zeroize`, `img-parts`)
- **Android Integration:** Kotlin (`MainActivity.kt`), `photo_manager`, `video_player` (Media3/ExoPlayer), `local_auth`, `share_plus`, `dynamic_color`
- **Minimum Android SDK:** Android 10 (API 29)
- **ABIs:** `arm64-v8a`, `armeabi-v7a`, `x86_64`

---

## Project Structure

See [ARCHITECTURE.md](ARCHITECTURE.md) for a detailed breakdown of modules, data flow, FFI boundary, and security design.

---

## Local Development & Build Instructions

### Prerequisites
- Flutter SDK `3.50.1` (stable)
- JDK 17
- Android SDK (API 29+) & Android NDK (`27.1.12297006` or newer)
- Rust toolchain (`rustup`) with targets:
  - `aarch64-linux-android`
  - `armv7-linux-androideabi`
  - `x86_64-linux-android`
- `flutter_rust_bridge_codegen` (`2.11.1`)

### Commands

```bash
# 1. Install Dart/Flutter dependencies
flutter pub get

# 2. (Optional) Regenerate Drift & FRB bindings if schemas or Rust API change
dart run build_runner build --delete-conflicting-outputs
flutter_rust_bridge_codegen generate

# 3. Analyze & run Flutter tests
flutter analyze
flutter test

# 4. Run Rust tests
cd rust && cargo test && cd ..

# 5. Build Android APK (universal or split-per-abi)
flutter build apk --release
flutter build apk --release --split-per-abi
```

### GitHub Actions CI/CD

The workflow at `.github/workflows/android-build.yml` runs automatically on pushes, pull requests, tags (`v*`), and `workflow_dispatch`.

Configure these optional repository secrets for signed release builds & AAB generation:
- `ANDROID_KEYSTORE_BASE64`
- `ANDROID_KEYSTORE_PASSWORD`
- `ANDROID_KEY_ALIAS`
- `ANDROID_KEY_PASSWORD`

When signing secrets are absent, CI builds explicitly labeled debug-signed test APKs (`luma-gallery-test-debugsigned-*.apk`) and generates `SHA256SUMS.txt`.

---

## Known Limitations & Hardware Notes

- Physical device verification is required to evaluate hardware Impeller shader refraction, MediaStore Android 11+ write consent dialogs, Picture-in-Picture, and BiometricPrompt on specific OEMs; CI validates static analysis, Dart/Rust unit tests, and full APK compilation.
- On devices or renderers where `ui.ImageFilter.isShaderFilterSupported` is false, Liquid Glass automatically degrades to `BackdropFilter` blur or a clean neutral surface without crashing.
- On-device ML object classification / OCR is intentionally omitted by default to keep APK size lean and avoid bundling multi-megabyte model weights; all smart collections operate deterministically offline via MediaStore metadata and Rust image analysis.
