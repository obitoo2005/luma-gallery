import 'dart:io' show File;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:photo_manager/photo_manager.dart';

import '../../core/utils/formatters.dart';
import '../media/media_actions.dart';
import '../media/media_actions_service.dart';
import '../rust/rust_engine.dart';
import 'editor_painting.dart';
import 'editor_state.dart';

class UnsupportedReplaceFormat implements Exception {
  UnsupportedReplaceFormat(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Applies the editor state with the Rust engine and composites markup
/// (drawing, text overlays, watermark) on top. Markup is flattened in Dart
/// because the native pipeline is purely pixel-based; when markup exists the
/// final encode runs through Rust a second time so the requested format and
/// quality are preserved.
class EditorExportService {
  EditorExportService({required this.engine, required this.actions});

  final RustEngine engine;
  final MediaActions actions;

  /// Whether the original MediaStore item can be overwritten with [format]
  /// without changing its MIME type/extension.
  static bool canReplaceInPlace(AssetEntity asset, String format) {
    if (asset.type == AssetType.video) return false;
    final String? mime = asset.mimeType?.toLowerCase();
    final String ext = fileExtension(asset.title ?? '');
    switch (format) {
      case 'jpeg':
        return mime == 'image/jpeg' ||
            mime == 'image/jpg' ||
            ((mime == null || mime.isEmpty) &&
                (ext == 'jpg' || ext == 'jpeg'));
      case 'png':
        return mime == 'image/png' || ((mime == null || mime.isEmpty) && ext == 'png');
      case 'webp':
        return mime == 'image/webp' || ((mime == null || mime.isEmpty) && ext == 'webp');
      default:
        return false;
    }
  }

  /// The format that an in-place replace has to use for [asset], or null when
  /// the source format cannot be replaced safely (e.g. HEIC).
  static String? replaceFormatFor(AssetEntity asset) {
    for (final String format in const <String>['jpeg', 'png', 'webp']) {
      if (canReplaceInPlace(asset, format)) return format;
    }
    return null;
  }

  static String editedFileName(AssetEntity asset, String format) {
    final String ext = extensionForFormat(format);
    final String original =
        (asset.title ?? '').trim().isEmpty ? 'Luma' : asset.title!.trim();
    final String currentExt = fileExtension(original);
    final String stem = currentExt.isEmpty
        ? original
        : original.substring(0, original.length - currentExt.length - 1);
    final String safeStem = sanitizeFileName(stem);
    return '${safeStem.isEmpty ? 'Luma' : safeStem}_luma.$ext';
  }

  Future<ProcessedImage> processAsset({
    required AssetEntity asset,
    required EditorState state,
    required String format,
    required int quality,
    required int maxDimension,
    required bool preserveMetadata,
  }) async {
    await engine.ensureInitialized();
    if (!engine.isReady) {
      throw StateError(
        'The Rust processing engine is unavailable on this device. '
        'Editing needs the native library bundled with the app.',
      );
    }
    final String targetFormat = format.toLowerCase();
    final int q = quality.clamp(1, 100);
    final int maxDim = maxDimension < 0 ? 0 : maxDimension;

    Future<ProcessedImage> attempt({String path = '', Uint8List? bytes}) async {
      if (!state.hasMarkup) {
        return engine.editImage(
          inputPath: path,
          inputBytes: bytes ?? Uint8List(0),
          format: targetFormat,
          quality: q,
          maxDimension: maxDim,
          preserveMetadata: preserveMetadata,
          adjustments: state.toRust(),
        );
      }
      // First pass: everything through transforms/crop/adjustments, rendered to
      // a lossless PNG at the final resolution.
      final ProcessedImage base = await engine.editImage(
        inputPath: path,
        inputBytes: bytes ?? Uint8List(0),
        format: 'png',
        quality: 100,
        maxDimension: maxDim,
        preserveMetadata: false,
        adjustments: state.toRust(),
      );
      final Uint8List flattened = await flattenMarkup(base.bytes, state);
      if (targetFormat == 'png') {
        return ProcessedImage(
          bytes: flattened,
          width: base.width,
          height: base.height,
          mimeType: 'image/png',
        );
      }
      // Second pass: neutral adjustments, only encode to the requested format.
      final Adjustments identity = RustEngine.defaultAdjustments();
      return engine.editImage(
        inputBytes: flattened,
        format: targetFormat,
        quality: q,
        maxDimension: 0,
        preserveMetadata: false,
        adjustments: identity,
      );
    }

    Object? firstError;
    // 1. Original file path.
    try {
      final File? origin = await safeAssetFile(asset, origin: true);
      if (origin != null) return await attempt(path: origin.path);
    } catch (error) {
      firstError = error;
    }
    // 2. Original encoded bytes.
    try {
      final Uint8List? bytes = await safeAssetBytes(asset, origin: true);
      if (bytes != null && bytes.isNotEmpty) return await attempt(bytes: bytes);
    } catch (error) {
      firstError ??= error;
    }
    // 3. Transcode/cached file that photo_manager may provide for formats the
    //    native decoder does not understand (e.g. HEIC).
    try {
      final File? copy = await safeAssetFile(asset, origin: false);
      if (copy != null) return await attempt(path: copy.path);
    } catch (error) {
      firstError ??= error;
    }
    // 4. Cached bytes.
    try {
      final Uint8List? bytes = await safeAssetBytes(asset, origin: false);
      if (bytes != null && bytes.isNotEmpty) return await attempt(bytes: bytes);
    } catch (error) {
      firstError ??= error;
    }
    throw StateError(
      'Could not process "${assetDisplayName(asset)}": '
      '${firstError ?? 'the image could not be decoded'}',
    );
  }

  /// Draws the overlay markup onto [baseBytes] and returns PNG bytes.
  Future<Uint8List> flattenMarkup(Uint8List baseBytes, EditorState state) async {
    ui.Codec? codec;
    ui.Image? source;
    ui.Picture? picture;
    ui.Image? output;
    try {
      codec = await ui.instantiateImageCodec(baseBytes);
      final ui.FrameInfo frame = await codec.getNextFrame();
      source = frame.image;
      final int width = source.width;
      final int height = source.height;
      if (width <= 0 || height <= 0) {
        throw StateError('Decoded image has no pixels.');
      }
      final ui.PictureRecorder recorder = ui.PictureRecorder();
      final Canvas canvas = Canvas(recorder);
      canvas.drawImage(
        source,
        Offset.zero,
        Paint()..filterQuality = FilterQuality.high,
      );
      paintMarkup(canvas, Size(width.toDouble(), height.toDouble()), state);
      picture = recorder.endRecording();
      output = await picture.toImage(width, height);
      final ByteData? data =
          await output.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) throw StateError('PNG encoding of markup failed.');
      return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    } finally {
      output?.dispose();
      picture?.dispose();
      source?.dispose();
      codec?.dispose();
    }
  }

  /// Saves the processed bytes as a new MediaStore item. Throws on failure.
  Future<String> saveCopy({
    required AssetEntity asset,
    required String format,
    required ProcessedImage image,
  }) async {
    final String name = editedFileName(asset, format);
    final String mime =
        image.mimeType.isEmpty ? mimeForFormat(format) : image.mimeType;
    final bool ok = await actions.saveBytes(
      bytes: image.bytes,
      name: name,
      mime: mime,
    );
    if (!ok) {
      throw StateError('The gallery did not accept the edited copy.');
    }
    return name;
  }

  /// Overwrites the original MediaStore item. Returns false if the system
  /// denied or failed the write; throws [UnsupportedReplaceFormat] when the
  /// format would change the item's MIME type.
  Future<bool> replaceOriginal({
    required AssetEntity asset,
    required String format,
    required ProcessedImage image,
  }) async {
    if (!canReplaceInPlace(asset, format)) {
      throw UnsupportedReplaceFormat(
        'Saving as ${format.toUpperCase()} cannot replace the original in place.',
      );
    }
    final String mime =
        image.mimeType.isEmpty ? mimeForFormat(format) : image.mimeType;
    return actions.replaceAsset(asset, bytes: image.bytes, mime: mime);
  }
}

final Provider<EditorExportService> editorExportServiceProvider =
    Provider<EditorExportService>((Ref ref) {
  return EditorExportService(
    engine: ref.watch(rustEngineProvider),
    actions: ref.watch(mediaActionsProvider),
  );
});
