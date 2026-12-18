import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:photo_manager/photo_manager.dart';

import '../../rust_bridge/api/engine.dart'
    show
        Adjustments,
        DecryptOutcome,
        DuplicateGroup,
        EditRequest,
        EncryptOutcome,
        ExifData,
        ImageAnalysis,
        ProcessedImage,
        ScanItem;
import '../../rust_bridge/api/engine.dart' as rust;
import '../../rust_bridge/frb_generated.dart';

export '../../rust_bridge/api/engine.dart'
    show
        Adjustments,
        DecryptOutcome,
        DuplicateGroup,
        EditRequest,
        EncryptOutcome,
        ExifData,
        ImageAnalysis,
        ProcessedImage,
        ScanItem;

/// Dart facade over the Rust engine loaded through flutter_rust_bridge.
///
/// Initialization is explicit and failure-tolerant: if the native library
/// cannot be loaded, [isReady] stays false and callers surface a clear error
/// instead of crashing the UI.
class RustEngine {
  RustEngine();

  bool _ready = false;
  bool _initializing = false;
  Future<void>? _initFuture;
  Object? _initError;

  bool get isReady => _ready;
  Object? get initError => _initError;

  Future<void> ensureInitialized() {
    if (_ready) return Future<void>.value();
    _initFuture ??= _init();
    return _initFuture!;
  }

  Future<void> _init() async {
    if (_initializing) return;
    _initializing = true;
    try {
      if (kIsWeb) {
        throw UnsupportedError('The Rust engine is only bundled for Android.');
      }
      await RustLib.init();
      _ready = true;
    } catch (error, stack) {
      _initError = error;
      debugPrint('Luma: Rust engine failed to initialize: $error\n$stack');
    } finally {
      _initializing = false;
    }
  }

  Future<void> _requireReady() async {
    await ensureInitialized();
    if (!_ready) {
      throw StateError(
        'The Rust processing engine is unavailable on this build: '
        '${_initError ?? 'unknown initialization error'}',
      );
    }
  }

  static Adjustments defaultAdjustments({
    double exposure = 0,
    double contrast = 0,
    double brightness = 0,
    double highlights = 0,
    double shadows = 0,
    double saturation = 0,
    double vibrance = 0,
    double temperature = 0,
    double tint = 0,
    double fade = 0,
    double vignette = 0,
    double grain = 0,
    double blur = 0,
    double sharpen = 0,
    double clarity = 0,
    int rotationDegrees = 0,
    double straightenDegrees = 0,
    bool flipHorizontal = false,
    bool flipVertical = false,
    double cropLeft = 0,
    double cropTop = 0,
    double cropRight = 1,
    double cropBottom = 1,
    double grainSeed = 0,
  }) {
    return Adjustments(
      exposure: exposure,
      contrast: contrast,
      brightness: brightness,
      highlights: highlights,
      shadows: shadows,
      saturation: saturation,
      vibrance: vibrance,
      temperature: temperature,
      tint: tint,
      fade: fade,
      vignette: vignette,
      grain: grain,
      blur: blur,
      sharpen: sharpen,
      clarity: clarity,
      rotationDegrees: rotationDegrees,
      straightenDegrees: straightenDegrees,
      flipHorizontal: flipHorizontal,
      flipVertical: flipVertical,
      cropLeft: cropLeft,
      cropTop: cropTop,
      cropRight: cropRight,
      cropBottom: cropBottom,
      grainSeed: grainSeed,
    );
  }

  Future<ImageAnalysis> analyzeImage({
    String path = '',
    List<int> bytes = const <int>[],
  }) async {
    await _requireReady();
    return rust.analyzeImage(
      path: path,
      bytes: bytes is Uint8List ? bytes : Uint8List.fromList(bytes),
    );
  }

  /// Analyzes a MediaStore asset, preferring its file path and falling back to
  /// origin bytes when no directly accessible path exists.
  Future<ImageAnalysis> analyzeAsset(AssetEntity asset) async {
    await _requireReady();
    final File? path = await _safeFile(asset);
    if (path != null) {
      try {
        return await rust.analyzeImage(path: path.path, bytes: Uint8List(0));
      } catch (error) {
        debugPrint('Luma: path analysis failed, retrying bytes: $error');
      }
    }
    final Uint8List? bytes = await asset.originBytes;
    if (bytes == null || bytes.isEmpty) {
      throw StateError('Cannot read image data for "${asset.title ?? asset.id}"');
    }
    return rust.analyzeImage(path: '', bytes: bytes);
  }

  Future<ExifData?> readExifAsset(AssetEntity asset) async {
    try {
      await _requireReady();
      final File? path = await _safeFile(asset);
      if (path != null) {
        try {
          return await rust.readExif(path: path.path, bytes: Uint8List(0));
        } catch (_) {
          // Fall through to bytes.
        }
      }
      final Uint8List? bytes = await asset.originBytes;
      if (bytes == null || bytes.isEmpty) return null;
      return await rust.readExif(path: '', bytes: bytes);
    } catch (error) {
      debugPrint('Luma: EXIF read failed: $error');
      return null;
    }
  }

  Future<ProcessedImage> editImage({
    String inputPath = '',
    Uint8List? inputBytes,
    String format = 'jpeg',
    int quality = 92,
    int maxDimension = 0,
    bool preserveMetadata = false,
    Float32List? colorMatrix,
    Adjustments? adjustments,
  }) async {
    await _requireReady();
    return rust.editImage(
      request: EditRequest(
        inputPath: inputPath,
        inputBytes: inputBytes ?? Uint8List(0),
        format: format,
        quality: quality.clamp(1, 100),
        maxDimension: maxDimension,
        preserveMetadata: preserveMetadata,
        colorMatrix: colorMatrix ?? Float32List(0),
        adjustments: adjustments ?? defaultAdjustments(),
      ),
    );
  }

  Future<Uint8List> generateThumbnail({
    String path = '',
    List<int> bytes = const <int>[],
    int maxSize = 320,
    int quality = 80,
  }) async {
    await _requireReady();
    return rust.generateThumbnail(
      path: path,
      bytes: bytes is Uint8List ? bytes : Uint8List.fromList(bytes),
      maxSize: maxSize,
      quality: quality,
    );
  }

  Future<String> hashFile(String path) async {
    await _requireReady();
    return rust.hashFile(path: path);
  }

  Future<List<DuplicateGroup>> findDuplicateGroups(
    List<ScanItem> items, {
    int similarThreshold = 10,
  }) async {
    await _requireReady();
    return rust.findDuplicateGroups(
      items: items,
      similarThreshold: similarThreshold.clamp(0, 64),
    );
  }

  // --- Vault crypto -----------------------------------------------------

  Future<Uint8List> vaultGenerateKey() async {
    await _requireReady();
    return rust.vaultGenerateKey();
  }

  Future<Uint8List> vaultEncryptBytes(List<int> plain, List<int> key) async {
    await _requireReady();
    return rust.vaultEncryptBytes(plain: plain, key: key);
  }

  Future<Uint8List> vaultDecryptBytes(List<int> encrypted, List<int> key) async {
    await _requireReady();
    return rust.vaultDecryptBytes(encrypted: encrypted, key: key);
  }

  Future<EncryptOutcome> vaultEncryptFile({
    required String srcPath,
    required String dstPath,
    required List<int> key,
  }) async {
    await _requireReady();
    return rust.vaultEncryptFile(srcPath: srcPath, dstPath: dstPath, key: key);
  }

  Future<DecryptOutcome> vaultDecryptFile({
    required String srcPath,
    required String dstPath,
    required List<int> key,
  }) async {
    await _requireReady();
    return rust.vaultDecryptFile(srcPath: srcPath, dstPath: dstPath, key: key);
  }

  Future<String> vaultVerifyFile({
    required String encryptedPath,
    required List<int> key,
  }) async {
    await _requireReady();
    return rust.vaultVerifyFile(encryptedPath: encryptedPath, key: key);
  }

  Future<String> pinHash({
    required String pin,
    required String saltHex,
    int iterations = 120000,
  }) async {
    await _requireReady();
    return rust.pinHash(pin: pin, saltHex: saltHex, iterations: iterations);
  }

  Future<String> randomSaltHex() async {
    await _requireReady();
    return rust.randomSaltHex();
  }

  Future<File?> _safeFile(AssetEntity asset) async {
    try {
      return await asset.originFile ?? await asset.file;
    } catch (error) {
      debugPrint('Luma: asset file access failed: $error');
      return null;
    }
  }
}

/// Shared engine instance.
final Provider<RustEngine> rustEngineProvider =
    Provider<RustEngine>((Ref ref) => RustEngine());
