import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:photo_manager/photo_manager.dart';

import '../../core/platform/platform_bridge.dart';
import '../../core/utils/formatters.dart';
import '../../data/db/app_database.dart';
import '../../data/db/luma_dao.dart';
import '../library/library_providers.dart';
import '../media/media_actions.dart';
import '../media/media_repository.dart';
import '../media/thumbnail_cache.dart';
import '../rust/rust_engine.dart';
import '../trash/trash_service.dart';

class CollectionException implements Exception {
  CollectionException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// User-facing media operations. Every mutation funnels through here so the
/// library revision (and therefore every open grid) refreshes consistently.
class MediaActions {
  MediaActions({
    required this.dao,
    required this.bridge,
    required this.favorites,
    required this.trash,
    required this.repo,
    required this.engine,
    required this.thumbnails,
    required this.onChanged,
  });

  final LumaDao dao;
  final PlatformBridge bridge;
  final FavoritesIndex favorites;
  final TrashService trash;
  final MediaRepository repo;
  final RustEngine engine;
  final ThumbnailCache thumbnails;
  final VoidCallback onChanged;

  // -------------------------------------------------------------------
  // Favorites
  // -------------------------------------------------------------------

  bool isFavorite(AssetEntity asset) => favorites.isFavorite(asset);

  Future<bool> setFavorite(AssetEntity asset, bool value) async {
    final bool ok = await favorites.setFavorite(asset, value);
    onChanged();
    return ok;
  }

  Future<bool> toggleFavorite(AssetEntity asset) async {
    final bool next = !favorites.isFavorite(asset);
    await setFavorite(asset, next);
    return next;
  }

  // -------------------------------------------------------------------
  // Tags
  // -------------------------------------------------------------------

  Future<List<String>> tagsFor(String assetId) => dao.tagsFor(assetId);

  static List<String> normalizeTags(Iterable<String> tags) {
    final List<String> out = <String>[];
    final Set<String> seen = <String>{};
    for (final String raw in tags) {
      final String tag = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
      if (tag.isEmpty) continue;
      final String key = tag.toLowerCase();
      if (seen.add(key)) out.add(tag.length > 32 ? tag.substring(0, 32) : tag);
    }
    return out;
  }

  Future<List<String>> setTags(String assetId, Iterable<String> tags) async {
    final List<String> normalized = normalizeTags(tags);
    await dao.setTags(assetId, normalized);
    onChanged();
    return normalized;
  }

  Future<List<String>> addTag(String assetId, String tag) async {
    final List<String> current = await dao.tagsFor(assetId);
    return setTags(assetId, <String>[...current, tag]);
  }

  Future<List<String>> removeTag(String assetId, String tag) async {
    final List<String> current = await dao.tagsFor(assetId);
    return setTags(
      assetId,
      current.where((String t) => t.toLowerCase() != tag.toLowerCase()),
    );
  }

  Future<Set<String>> allTags() => dao.allTags();

  // -------------------------------------------------------------------
  // Trash
  // -------------------------------------------------------------------

  Future<TrashMoveResult> trashAssets(List<AssetEntity> assets) async {
    final TrashMoveResult result = await trash.moveMany(assets);
    for (final TrashEntryData entry in result.entries) {
      final String? original = entry.originalAssetId;
      if (original != null) thumbnails.evict(original);
    }
    if (result.entries.isNotEmpty) onChanged();
    return result;
  }

  Future<AssetEntity> restoreFromTrash(TrashEntryData entry) async {
    final AssetEntity restored = await trash.restore(entry);
    onChanged();
    return restored;
  }

  Future<void> deleteForever(TrashEntryData entry) async {
    await trash.deleteForever(entry);
    onChanged();
  }

  Future<int> emptyTrash() async {
    final int count = await trash.emptyTrash();
    onChanged();
    return count;
  }

  // -------------------------------------------------------------------
  // Sharing, saving, opening, wallpaper
  // -------------------------------------------------------------------

  Future<void> share(List<AssetEntity> assets) => shareAssets(assets);

  Future<bool> saveBytes({
    required Uint8List bytes,
    required String name,
    required String mime,
    bool isVideo = false,
  }) async {
    final bool ok = await saveBytesToGallery(
      bytes: bytes,
      name: name,
      mime: mime,
      bridge: bridge,
      isVideo: isVideo,
    );
    if (ok) onChanged();
    return ok;
  }

  Future<File> requireFile(AssetEntity asset, {bool origin = true}) async {
    final File? file = await safeAssetFile(asset, origin: origin);
    if (file == null) {
      throw StateError('The file for "${assetDisplayName(asset)}" is not accessible.');
    }
    return file;
  }

  Future<int> fileSizeOf(AssetEntity asset) async {
    try {
      final int size = await asset.fileSize;
      if (size > 0) return size;
    } catch (_) {}
    try {
      final File? file = await safeAssetFile(asset);
      if (file != null) return await file.length();
    } catch (_) {}
    return 0;
  }

  Future<bool> openWith(AssetEntity asset) async {
    final File file = await requireFile(asset);
    final String mime =
        asset.mimeType ?? (asset.type == AssetType.video ? 'video/mp4' : 'image/jpeg');
    return bridge.openWith(file.path, mime);
  }

  Future<bool> setAsWallpaper(AssetEntity asset) async {
    if (asset.type == AssetType.video) {
      throw StateError('Videos cannot be set as wallpaper.');
    }
    final File file = await requireFile(asset);
    return bridge.setWallpaperFromPath(file.path);
  }

  /// Replaces the bytes behind an existing MediaStore item. Only images are
  /// supported; the file format must stay the same. May require system consent.
  Future<bool> replaceAsset(
    AssetEntity asset, {
    required Uint8List bytes,
    required String mime,
  }) async {
    if (asset.type == AssetType.video) {
      throw StateError('Replacing videos is not supported.');
    }
    final bool ok = await bridge.replaceMedia(
      uri: asset.id,
      bytes: bytes,
      mime: mime,
      isVideo: false,
    );
    if (ok) {
      thumbnails.evict(asset.id);
      try {
        await PhotoManager.clearFileCache();
      } catch (_) {}
      onChanged();
    }
    return ok;
  }

  // -------------------------------------------------------------------
  // Video frames
  // -------------------------------------------------------------------

  /// Captures a frame from a local video file into app cache and returns it.
  Future<Uint8List> captureVideoFrame(AssetEntity asset, Duration position) async {
    if (asset.type != AssetType.video) {
      throw StateError('Only videos have frames to capture.');
    }
    final File file = await requireFile(asset, origin: false);
    final int ms = position.inMilliseconds.clamp(0, 24 * 3600 * 1000);
    final String? framePath = await bridge.captureVideoFrame(file.path, ms);
    if (framePath == null || framePath.isEmpty) {
      throw StateError('Frame capture is unavailable on this device.');
    }
    final File frame = File(framePath);
    if (!await frame.exists()) {
      throw StateError('The captured frame could not be read.');
    }
    return frame.readAsBytes();
  }

  /// Captures the current video frame and saves it to the gallery as a JPEG.
  Future<bool> captureAndSaveFrame(AssetEntity asset, Duration position) async {
    final Uint8List bytes = await captureVideoFrame(asset, position);
    final String title = asset.title ?? 'video';
    final String ext = fileExtension(title);
    final String stem = ext.isEmpty ? title : title.substring(0, title.length - ext.length - 1);
    final String safeStem = sanitizeFileName(stem);
    final String seconds = (position.inMilliseconds / 1000).toStringAsFixed(1).replaceAll('.', '_');
    final String name = '${safeStem}_frame_${seconds}s.jpg';
    return saveBytes(bytes: bytes, name: name, mime: 'image/jpeg');
  }

  // -------------------------------------------------------------------
  // EXIF
  // -------------------------------------------------------------------

  Future<ExifData?> exifFor(AssetEntity asset) => engine.readExifAsset(asset);

  // -------------------------------------------------------------------
  // Collections
  // -------------------------------------------------------------------

  Future<List<Collection>> collections() => dao.allCollections();

  Future<Collection?> collection(String id) => dao.collectionById(id);

  static String _validateName(String name) {
    final String trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw CollectionException('Give the collection a name.');
    }
    return trimmed.length > 60 ? trimmed.substring(0, 60) : trimmed;
  }

  Future<Collection> createCollection(
    String name, {
    Iterable<String> assetIds = const <String>[],
  }) async {
    final String clean = _validateName(name);
    final List<Collection> existing = await dao.allCollections();
    int nextIndex = 0;
    for (final Collection c in existing) {
      if (c.sortIndex >= nextIndex) nextIndex = c.sortIndex + 1;
    }
    final String id = 'c_${DateTime.now().microsecondsSinceEpoch}';
    final List<String> ids = assetIds.toSet().toList(growable: false);
    await dao.upsertCollection(
      CollectionsCompanion.insert(
        id: id,
        name: clean,
        createdAt: DateTime.now().millisecondsSinceEpoch,
        coverAssetId: Value<String?>(ids.isEmpty ? null : ids.first),
        sortIndex: Value<int>(nextIndex),
      ),
    );
    if (ids.isNotEmpty) await dao.addToCollection(id, ids);
    onChanged();
    final Collection? created = await dao.collectionById(id);
    if (created == null) throw CollectionException('Could not create the collection.');
    return created;
  }

  Future<void> renameCollection(String id, String name) async {
    final String clean = _validateName(name);
    final Collection? existing = await dao.collectionById(id);
    if (existing == null) throw CollectionException('Collection not found.');
    await dao.upsertCollection(
      CollectionsCompanion(
        id: Value<String>(existing.id),
        name: Value<String>(clean),
        createdAt: Value<int>(existing.createdAt),
        coverAssetId: Value<String?>(existing.coverAssetId),
        sortIndex: Value<int>(existing.sortIndex),
      ),
    );
    onChanged();
  }

  Future<void> deleteCollection(String id) async {
    await dao.deleteCollection(id);
    onChanged();
  }

  Future<int> addToCollection(String collectionId, Iterable<String> assetIds) async {
    final List<String> ids = assetIds.toSet().toList(growable: false);
    if (ids.isEmpty) return 0;
    final Collection? existing = await dao.collectionById(collectionId);
    if (existing == null) throw CollectionException('Collection not found.');
    final Set<String> before = (await dao.collectionAssetIds(collectionId)).toSet();
    await dao.addToCollection(collectionId, ids);
    if (existing.coverAssetId == null || before.isEmpty) {
      await dao.setCollectionCover(collectionId, ids.first);
    }
    onChanged();
    return ids.length;
  }

  Future<void> removeFromCollection(String collectionId, Iterable<String> assetIds) async {
    final List<String> ids = assetIds.toList(growable: false);
    if (ids.isEmpty) return;
    await dao.removeFromCollection(collectionId, ids);
    final Collection? existing = await dao.collectionById(collectionId);
    if (existing != null) {
      final List<String> remaining = await dao.collectionAssetIds(collectionId);
      final String? cover = existing.coverAssetId;
      if (cover == null || ids.contains(cover) || !remaining.contains(cover)) {
        await dao.setCollectionCover(
          collectionId,
          remaining.isEmpty ? null : remaining.first,
        );
      }
    }
    onChanged();
  }

  Future<void> setCollectionCover(String collectionId, String assetId) async {
    await dao.setCollectionCover(collectionId, assetId);
    onChanged();
  }

  Future<List<String>> collectionAssetIds(String collectionId) =>
      dao.collectionAssetIds(collectionId);

  /// Resolves stored IDs to live MediaStore assets, silently dropping items
  /// that were deleted outside the app. Batched to keep the channel calm.
  Future<List<AssetEntity>> resolveAssets(
    Iterable<String> assetIds, {
    int max = 20000,
  }) async {
    final List<String> ids = assetIds.toList(growable: false);
    final List<AssetEntity> resolved = <AssetEntity>[];
    for (int i = 0; i < ids.length && resolved.length < max; i += 40) {
      final int end = i + 40 > ids.length ? ids.length : i + 40;
      final List<String> batch = ids.sublist(i, end);
      try {
        final List<AssetEntity?> found = await Future.wait(
          batch.map((String id) => AssetEntity.fromId(id)),
        );
        for (final AssetEntity? asset in found) {
          if (asset != null) resolved.add(asset);
        }
      } catch (error) {
        debugPrint('Luma: resolving assets failed for batch: $error');
      }
    }
    return resolved;
  }

  /// IDs of every asset carrying [tag].
  Future<List<String>> assetIdsWithTag(String tag) async {
    final String needle = tag.toLowerCase();
    final List<MediaMetaData> rows = await dao.allMeta();
    final List<String> ids = <String>[];
    for (final MediaMetaData row in rows) {
      if (LumaDao.parseTags(row.tags)
          .any((String t) => t.toLowerCase() == needle)) {
        ids.add(row.assetId);
      }
    }
    return ids;
  }
}

final Provider<MediaActions> mediaActionsProvider = Provider<MediaActions>((Ref ref) {
  return MediaActions(
    dao: ref.watch(daoProvider),
    bridge: ref.watch(platformBridgeProvider),
    favorites: ref.watch(favoritesIndexProvider),
    trash: ref.watch(trashServiceProvider),
    repo: ref.watch(mediaRepositoryProvider),
    engine: ref.watch(rustEngineProvider),
    thumbnails: ref.watch(thumbnailCacheProvider),
    onChanged: () {
      ref.read(libraryRevisionProvider.notifier).state++;
    },
  );
});

/// User collections, ordered by their stored sort index.
final FutureProvider<List<Collection>> collectionsProvider =
    FutureProvider<List<Collection>>((Ref ref) async {
  ref.watch(libraryRevisionProvider);
  return ref.watch(daoProvider).allCollections();
});

/// Item counts keyed by collection id.
final FutureProvider<Map<String, int>> collectionCountsProvider =
    FutureProvider<Map<String, int>>((Ref ref) async {
  ref.watch(libraryRevisionProvider);
  return ref.watch(daoProvider).collectionCounts();
});
