import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/platform/platform_bridge.dart';
import '../../core/utils/formatters.dart';

/// Maps common media MIME types to a file extension (without the dot).
String extensionForMime(String mime) {
  switch (mime.toLowerCase()) {
    case 'image/jpeg':
    case 'image/jpg':
      return 'jpg';
    case 'image/png':
      return 'png';
    case 'image/webp':
      return 'webp';
    case 'image/gif':
      return 'gif';
    case 'image/heic':
    case 'image/heif':
      return 'heic';
    case 'video/mp4':
      return 'mp4';
    case 'video/quicktime':
      return 'mov';
    case 'video/webm':
      return 'webm';
    case 'video/x-matroska':
      return 'mkv';
    default:
      return 'bin';
  }
}

String mimeForFormat(String format) {
  switch (format) {
    case 'png':
      return 'image/png';
    case 'webp':
      return 'image/webp';
    default:
      return 'image/jpeg';
  }
}

String extensionForFormat(String format) {
  switch (format) {
    case 'png':
      return 'png';
    case 'webp':
      return 'webp';
    default:
      return 'jpg';
  }
}

/// Ensures a display name carries a sensible extension for MediaStore.
String ensureMediaName(
  String? title,
  String mime, {
  String? fallbackId,
  String? preferredExtension,
}) {
  final String ext = preferredExtension ?? extensionForMime(mime);
  String name = (title ?? '').trim();
  if (name.isEmpty) {
    name = 'Luma_${fallbackId ?? DateTime.now().millisecondsSinceEpoch}';
  }
  name = sanitizeFileName(name);
  if (fileExtension(name).isEmpty && ext.isNotEmpty) {
    name = '$name.$ext';
  }
  return name;
}

/// A display name for a MediaStore asset.
String assetDisplayName(AssetEntity asset) {
  final String? title = asset.title;
  if (title != null && title.trim().isNotEmpty) return title.trim();
  final String mime = asset.mimeType ?? (asset.type == AssetType.video ? 'video/mp4' : 'image/jpeg');
  return 'Luma_${asset.id}.${extensionForMime(mime)}';
}

bool isGifAsset(AssetEntity asset) {
  final String? mime = asset.mimeType?.toLowerCase();
  if (mime == 'image/gif') return true;
  final String title = asset.title?.toLowerCase() ?? '';
  return title.endsWith('.gif');
}

Future<File?> safeAssetFile(AssetEntity asset, {bool origin = true}) async {
  try {
    if (origin) {
      final File? original = await asset.originFile;
      if (original != null && await original.exists()) return original;
    }
  } catch (_) {
    // Fall through to the cached/transcoded file.
  }
  try {
    final File? file = await asset.file;
    if (file != null && await file.exists()) return file;
  } catch (_) {}
  return null;
}

Future<Uint8List?> safeAssetBytes(AssetEntity asset, {bool origin = true}) async {
  final File? file = await safeAssetFile(asset, origin: origin);
  if (file != null) {
    try {
      return await file.readAsBytes();
    } catch (_) {}
  }
  try {
    if (origin) {
      final Uint8List? bytes = await asset.originBytes;
      if (bytes != null && bytes.isNotEmpty) return bytes;
    }
  } catch (_) {}
  return null;
}

/// Saves encoded bytes to MediaStore through the native bridge, falling back
/// to photo_manager for images if the channel is unavailable.
Future<bool> saveBytesToGallery({
  required Uint8List bytes,
  required String name,
  required String mime,
  PlatformBridge? bridge,
  bool isVideo = false,
}) async {
  try {
    final String? uri = await (bridge ?? PlatformBridge.instance).saveToMedia(
      bytes: bytes,
      name: name,
      mime: mime,
      isVideo: isVideo,
    );
    if (uri != null && uri.isNotEmpty) return true;
  } catch (error) {
    debugPrint('Luma: bridge saveToMedia failed: $error');
  }
  if (isVideo) return false;
  try {
    final AssetEntity saved = await PhotoManager.editor.saveImage(
      bytes,
      filename: name,
      title: name,
    );
    return saved.id.isNotEmpty;
  } catch (error) {
    debugPrint('Luma: photo_manager saveImage failed: $error');
    return false;
  }
}

/// Shares one or more MediaStore assets using the system share sheet.
Future<void> shareAssets(List<AssetEntity> assets) async {
  final List<XFile> files = <XFile>[];
  for (final AssetEntity asset in assets) {
    final File? file = await safeAssetFile(asset);
    if (file == null) continue;
    files.add(
      XFile(
        file.path,
        mimeType: asset.mimeType,
        name: assetDisplayName(asset),
      ),
    );
  }
  if (files.isEmpty) {
    throw StateError('The selected files could not be accessed for sharing.');
  }
  await Share.shareXFiles(
    files,
    text: files.length > 1 ? 'Shared from Luma Gallery' : null,
  );
}
