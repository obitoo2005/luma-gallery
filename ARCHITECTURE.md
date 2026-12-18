# Luma Gallery Architecture

Luma Gallery follows a modular, feature-first architecture that separates UI, state management, services, persistence, native Android platform channels, GPU shaders, and the Rust processing engine.

```
lib/
  app/                # App root, GoRouter navigation shell, lifecycle & MediaStore observer
  core/               # MethodChannel platform bridge & pure formatting utilities
  data/               # Drift SQLite schema/DAO & SharedPreferences settings repository
  design_system/      # Color tokens, themes, Liquid Glass shader/renderer & glass controls
  features/           # Feature screens: photos, albums, viewer, video, editor, search,
                      # collections, cleaner, vault, trash, settings, shared
  rust_bridge/        # Generated flutter_rust_bridge Dart bindings
  services/           # MediaRepository, MediaPager, ThumbnailCache, MediaActions,
                      # TrashService, VaultService, EditorState/Export, RustEngine
rust/
  src/
    api/              # Public FFI functions exposed through flutter_rust_bridge
    compression/      # Upright decoding, resizing, JPEG/PNG/WebP encoding
    duplicates/       # Exact hash + perceptual dHash Hamming-distance clustering
    encryption/       # AES-256-GCM chunked file & byte encryption, PBKDF2 PIN hashing
    hashing/          # BLAKE3 file/byte hashing, dHash, Laplacian blur score, dominant color
    image_processing/ # Non-destructive tone, color, sharpen/clarity/blur, crop & transforms
    metadata/         # EXIF parsing (kamadak-exif) & APP1 segment preservation (img-parts)
shaders/
  liquid_glass.frag   # Impeller BackdropFilter optical refraction & dispersion shader
  editor_preview.frag # Real-time GPU photo editor adjustment shader
android/
  app/src/main/kotlin/com/luma/gallery/MainActivity.kt
```

---

## 1. Liquid Glass Rendering Pipeline

1. `ShaderLibrary.load()` compiles `shaders/liquid_glass.frag` once during startup and checks `ui.ImageFilter.isShaderFilterSupported`.
2. `GlassQualityResolver` combines user preference (`Auto`, `High`, `Balanced`, `Low`, `Disabled`), Android SDK level, shader support, and Battery Saver state.
3. `LiquidGlass` wraps meaningful interface surfaces (floating bottom navigation bar, selection bar, viewer/video controls, dialogs, bottom sheets, segmented controls, search bar).
4. When active, `LiquidGlass` drives `ui.ImageFilter.shader(shader)` inside `BackdropFilter` with live surface dimensions, corner radius, thickness, refraction, chromatic dispersion, Fresnel rim, and interactive pointer coordinates (`Listener` + `AnimationController`).
5. On unsupported GPUs/emulators or when disabled, `LiquidGlass` falls back cleanly to `ImageFilter.blur` or a crisp translucent/neutral `DecoratedBox` with `GlassRimPainter`.

---

## 2. Media Access, Caching & Performance

- **Scoped Storage:** All device media queries run through `MediaRepository` (`photo_manager`) using Android MediaStore columns and SQL `CustomFilter` filters. `MANAGE_EXTERNAL_STORAGE` is never requested.
- **Pagination:** `MediaPager` loads items in pages (default 120 items) and builds flattened `DateHeader` / `MediaItem` entries so libraries with tens of thousands of items never decode into memory at once.
- **Bounded Thumbnail Cache:** `ThumbnailCache` maintains a byte-bounded `LinkedHashMap` LRU cache (configurable 64 MB–4096 MB) with in-flight request deduplication and size bucketing (`160`, `320`, `480`, `640`).
- **Media Observation:** `LumaApp` registers `PhotoManager.addChangeCallback` and `WidgetsBindingObserver` to refresh accessible media when the user edits files externally or changes Android 14+ limited photo permissions.

---

## 3. Dart ↔ Rust Processing Boundary

- `flutter_rust_bridge` 2.11.1 exposes synchronous Rust functions on a worker thread pool so the Flutter UI isolate is never blocked.
- File paths are passed directly to Rust (`inputPath` / `srcPath` / `dstPath`) whenever MediaStore exposes a readable path, avoiding extra byte copies across FFI; `inputBytes` is used only as a scoped-storage fallback.
- **Photo Editor Parity:** `shaders/editor_preview.frag` (live GPU preview) and `rust/src/image_processing/mod.rs` (CPU final export) share the exact same normalized `EditorAdjustValues` / `Adjustments` parameterization.

---

## 4. Private Vault Security Model

1. **Key Generation:** A random 256-bit AES key is generated in Rust (`vaultGenerateKey`).
2. **Key Wrapping:**
   - On Android devices with Keystore support, `MainActivity.kt` generates a non-exportable AES-256-GCM key (`luma_vault_master_v1`) in `AndroidKeyStore` and wraps the vault key.
   - If Keystore wrapping is unavailable, the vault key is encrypted using a key derived from a PBKDF2-HMAC-SHA256 (`120,000` iterations) hash of the user's 4–8 digit PIN.
3. **Zero Plaintext Persistence:** Images and thumbnails are encrypted with AES-256-GCM (`aes-gcm`) and decrypted strictly in memory (`_thumbCache`, cleared on lock). Videos are decrypted on demand to an app-private `vault_tmp` directory that is wiped on lock/dispose.
4. **Import Verification:** `vaultVerifyFile` decrypts and hashes the encrypted vault file and compares its BLAKE3 digest against the original plaintext hash before offering to delete the original MediaStore asset.
5. **Screen Security:** `MainActivity.kt` toggles `WindowManager.LayoutParams.FLAG_SECURE` while the Private Vault screen is open to block screenshots and recent-app thumbnails.

---

## 5. Local Database (SQLite / Drift)

`AppDatabase` (`luma_gallery.sqlite`) stores:
- `MediaMeta`: local favorites fallback, user tags, cached perceptual dHash, BLAKE3 content hash, blur score, dominant color, scan version.
- `AlbumMeta`: custom display labels, pinned/hidden flags, custom album cover overrides.
- `TrashEntry`: app-managed Recently Deleted metadata and private backup file paths.
- `VaultEntry`: encrypted vault item index, encrypted thumbnail path, and integrity hash.
- `Collections` & `CollectionItems`: user-created virtual collections.
