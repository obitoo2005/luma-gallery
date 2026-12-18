import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:photo_manager/photo_manager.dart';

import '../../../data/settings/app_settings.dart';
import '../../../data/settings/settings_repository.dart';

/// Byte-bounded LRU cache for MediaStore thumbnails so scrolling never
/// re-decodes the same tile twice. Encrypted vault thumbnails live in the
/// vault service's own cache.
class ThumbnailCache {
  ThumbnailCache({int maxBytes = 384 * 1024 * 1024, int quality = 80})
      : _maxBytes = maxBytes,
        _quality = quality;

  final LinkedHashMap<String, Uint8List> _entries =
      LinkedHashMap<String, Uint8List>();
  final Map<String, Future<Uint8List?>> _inFlight =
      <String, Future<Uint8List?>>{};
  int _bytes = 0;
  int _maxBytes;
  int _quality;

  int get bytes => _bytes;
  int get maxBytes => _maxBytes;
  int get quality => _quality;
  int get length => _entries.length;

  void configure({int? quality, int? maxBytes}) {
    if (quality != null) _quality = quality.clamp(40, 100);
    if (maxBytes != null) {
      _maxBytes = maxBytes.clamp(16 * 1024 * 1024, 4096 * 1024 * 1024);
      _trim();
    }
  }

  String _key(String id, int size, int quality) => '$id@${size}x$size:q$quality';

  /// Loads (and caches) a thumbnail. [size] is bucketed to keep hit-rate high.
  Future<Uint8List?> load(
    AssetEntity asset, {
    int size = 320,
    int? quality,
  }) async {
    final int q = (quality ?? _quality).clamp(40, 100);
    final int bucket = size <= 160
        ? 160
        : size <= 320
            ? 320
            : size <= 480
                ? 480
                : 640;
    final String key = _key(asset.id, bucket, q);
    final Uint8List? hit = _entries.remove(key);
    if (hit != null) {
      _entries[key] = hit;
      return hit;
    }
    final Future<Uint8List?>? pending = _inFlight[key];
    final Future<Uint8List?> future = pending ?? _fetch(asset, bucket, q);
    if (pending == null) {
      _inFlight[key] = future;
      future.whenComplete(() => _inFlight.remove(key));
    }
    return future;
  }

  Future<Uint8List?> _fetch(AssetEntity asset, int size, int quality) async {
    try {
      final Uint8List? data = await asset.thumbnailDataWithSize(
        ThumbnailSize.square(size),
        quality: quality,
      );
      if (data == null || data.isEmpty) return null;
      _put(_key(asset.id, size, quality), data);
      return data;
    } catch (error) {
      debugPrint('Luma: thumbnail failed for ${asset.id}: $error');
      return null;
    }
  }

  Uint8List? peek(AssetEntity asset, {int size = 320}) {
    final String key = _key(asset.id, size, _quality);
    final Uint8List? hit = _entries[key];
    if (hit != null) {
      _entries.remove(key);
      _entries[key] = hit;
    }
    return hit;
  }

  void putDirect(String key, Uint8List data) => _put(key, data);

  void _put(String key, Uint8List data) {
    final Uint8List? old = _entries.remove(key);
    if (old != null) _bytes -= old.length;
    _entries[key] = data;
    _bytes += data.length;
    _trim();
  }

  void _trim() {
    while (_bytes > _maxBytes && _entries.isNotEmpty) {
      final String oldest = _entries.keys.first;
      final Uint8List? removed = _entries.remove(oldest);
      if (removed != null) _bytes -= removed.length;
    }
  }

  void evict(String assetId) {
    _entries.removeWhere((String key, Uint8List _) {
      if (key.startsWith('$assetId@')) {
        _bytes -= _entries[key]?.length ?? 0;
        return true;
      }
      return false;
    });
  }

  void clear() {
    _entries.clear();
    _inFlight.clear();
    _bytes = 0;
  }
}

final Provider<ThumbnailCache> thumbnailCacheProvider =
    Provider<ThumbnailCache>((Ref ref) {
  final AppSettings settings = ref.read(settingsProvider);
  final ThumbnailCache cache = ThumbnailCache(
    maxBytes: settings.cacheLimitMb * 1024 * 1024,
    quality: settings.thumbnailQuality,
  );
  ref.listen<AppSettings>(settingsProvider, (AppSettings? prev, AppSettings next) {
    cache.configure(
      quality: next.thumbnailQuality,
      maxBytes: next.cacheLimitMb * 1024 * 1024,
    );
  });
  ref.onDispose(cache.clear);
  return cache;
});
