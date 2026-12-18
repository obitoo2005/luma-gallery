import 'package:photo_manager/photo_manager.dart';

/// Pure classification helpers used by smart collections, the cleaner and
/// search. They only look at metadata that is already available on-device and
/// are deliberately conservative: nothing here is machine learning.

String _lowerPath(AssetEntity asset) => (asset.relativePath ?? '').toLowerCase();

String _lowerTitle(AssetEntity asset) => (asset.title ?? '').toLowerCase();

bool isImageAsset(AssetEntity asset) => asset.type == AssetType.image;

bool isVideoAsset(AssetEntity asset) => asset.type == AssetType.video;

/// Screenshots live in a folder or carry a title that names them. Only images.
bool isScreenshotAsset(AssetEntity asset) {
  if (!isImageAsset(asset)) return false;
  final String path = _lowerPath(asset);
  final String title = _lowerTitle(asset);
  if (path.contains('screenshot') || path.contains('screenshots')) return true;
  return title.startsWith('screenshot') ||
      title.startsWith('screen_shot') ||
      title.startsWith('screen-shot') ||
      title.startsWith('screencapture') ||
      title.startsWith('screen_capture');
}

/// Files under a Downloads folder.
bool isDownloadAsset(AssetEntity asset) {
  final String path = _lowerPath(asset);
  return path.contains('/download/') ||
      path.contains('/downloads/') ||
      path.startsWith('download/') ||
      path.startsWith('downloads/');
}

/// Screen recordings are videos recorded by the system recorder or a screen
/// recorder app; titles/paths are matched conservatively.
bool isScreenRecordingAsset(AssetEntity asset) {
  if (!isVideoAsset(asset)) return false;
  final String path = _lowerPath(asset);
  final String title = _lowerTitle(asset);
  if (path.contains('screenrecord') ||
      path.contains('screen_record') ||
      path.contains('screen recorder') ||
      path.contains('screencast')) {
    return true;
  }
  return title.startsWith('screenrecord') ||
      title.startsWith('screen_record') ||
      title.startsWith('screen-recorder') ||
      title.startsWith('screenrecorder') ||
      title.startsWith('screen recording');
}

/// Portrait-orientation images (taller than wide). This is an orientation
/// filter, not face detection.
bool isPortraitOrientationAsset(AssetEntity asset) {
  if (!isImageAsset(asset)) return false;
  final bool flipped = asset.orientation == 90 || asset.orientation == 270;
  final int w = flipped ? asset.height : asset.width;
  final int h = flipped ? asset.width : asset.height;
  return h > 0 && w > 0 && h > w;
}

/// Landscape-orientation images (wider than tall, including squares' wider
/// siblings); purely an orientation filter.
bool isLandscapeOrientationAsset(AssetEntity asset) {
  if (!isImageAsset(asset)) return false;
  final bool flipped = asset.orientation == 90 || asset.orientation == 270;
  final int w = flipped ? asset.height : asset.width;
  final int h = flipped ? asset.width : asset.height;
  return w > 0 && h > 0 && w > h;
}

/// A media file larger than [thresholdBytes] (default 25 MB).
const int kLargeFileThresholdBytes = 25 * 1024 * 1024;

bool isLargeAsset(AssetEntity asset, int sizeBytes) =>
    sizeBytes >= kLargeFileThresholdBytes;

/// "On this day": created on the same month/day as [now] in an earlier year.
bool isOnThisDay(AssetEntity asset, {DateTime? now}) {
  final DateTime today = now ?? DateTime.now();
  final DateTime created = asset.createDateTime;
  return created.year < today.year &&
      created.month == today.month &&
      created.day == today.day;
}

/// Resolves a small, testable asset size without forcing a full copy when the
/// MediaStore size column is already available.
Future<int> assetSizeOf(AssetEntity asset, Future<int> Function() platformSize) async {
  try {
    final int size = await platformSize();
    if (size > 0) return size;
  } catch (_) {}
  return 0;
}
