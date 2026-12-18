import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:photo_manager/photo_manager.dart';

import '../../core/platform/platform_bridge.dart';
import '../../data/db/app_database.dart';
import '../../data/db/luma_dao.dart';
import '../../data/settings/app_settings.dart';
import '../media/media_repository.dart';

/// Database handle. Opened lazily on first use.
final Provider<AppDatabase> databaseProvider = Provider<AppDatabase>((Ref ref) {
  final AppDatabase db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final Provider<LumaDao> daoProvider = Provider<LumaDao>((Ref ref) {
  return LumaDao(ref.watch(databaseProvider));
});

final Provider<MediaRepository> mediaRepositoryProvider =
    Provider<MediaRepository>((Ref ref) => MediaRepository());

final Provider<PlatformBridge> platformBridgeProvider =
    Provider<PlatformBridge>((Ref ref) => PlatformBridge.instance);

/// Permission state as presented to the UI.
enum MediaAccess { checking, authorized, limited, denied }

MediaAccess accessFromPermission(PermissionState state) {
  switch (state) {
    case PermissionState.authorized:
      return MediaAccess.authorized;
    case PermissionState.limited:
      return MediaAccess.limited;
    case PermissionState.denied:
    case PermissionState.restricted:
    case PermissionState.notDetermined:
      return MediaAccess.denied;
  }
}

/// Monotonic revision bumped whenever the library or local metadata changes.
/// Screens watch this to refresh visible content.
final StateProvider<int> libraryRevisionProvider = StateProvider<int>((Ref ref) => 0);

void bumpLibraryRevision(Ref ref) {
  ref.read(libraryRevisionProvider.notifier).state++;
}

/// Controls the Android media permission flow. Requests once on startup and
/// exposes clear actions for the denied / limited states.
class MediaAccessController extends Notifier<MediaAccess> {
  bool _started = false;

  @override
  MediaAccess build() {
    if (!_started) {
      _started = true;
      Future<void>.microtask(requestPermission);
    }
    return MediaAccess.checking;
  }

  MediaRepository get _repo => ref.read(mediaRepositoryProvider);

  Future<void> requestPermission() async {
    if (!_repo.isSupported) {
      state = MediaAccess.denied;
      return;
    }
    final PermissionState permission = await _repo.requestPermission();
    state = accessFromPermission(permission);
    if (state == MediaAccess.authorized || state == MediaAccess.limited) {
      _repo.clearCache();
      bumpLibraryRevision(ref);
    }
  }

  Future<void> openSettings() async {
    await _repo.openSettings();
  }

  Future<void> presentLimitedPicker() async {
    try {
      await PhotoManager.presentLimited(type: RequestType.common);
      await refreshQuietly();
    } catch (error) {
      debugPrint('Luma: presentLimited failed: $error');
    }
  }

  /// Re-checks permission after returning from system settings / picker.
  Future<void> refreshQuietly() async {
    if (!_repo.isSupported) return;
    try {
      final PermissionState permission = await PhotoManager.getPermissionState(
        requestOption: const PermissionRequestOption(),
      );
      final MediaAccess next = accessFromPermission(permission);
      if (next != state) {
        state = next;
        _repo.clearCache();
        bumpLibraryRevision(ref);
      }
    } catch (error) {
      debugPrint('Luma: permission re-check failed: $error');
    }
  }
}

final NotifierProvider<MediaAccessController, MediaAccess> mediaAccessProvider =
    NotifierProvider<MediaAccessController, MediaAccess>(
  MediaAccessController.new,
);

/// A paginated, lazily-loaded view over the media library. Holds at most the
/// pages the user has scrolled through, so libraries with tens of thousands
/// of items never load into memory at once.
class MediaPager extends ChangeNotifier {
  MediaPager({
    required this.repo,
    required this.query,
    this.albumId,
    this.pageSize = 120,
    this.assetIds,
    this.sort,
    this.filter,
    this.showHeaders = true,
  });

  final MediaRepository repo;
  MediaFilterQuery query;
  final String? albumId;
  final int pageSize;

  /// Optional explicit list of asset IDs (collections, vault-excluded, etc.).
  /// Paging is done locally over IDs, resolving entities in batches.
  final List<String>? assetIds;

  /// Optional client-side comparator applied after fetch (e.g. favorites).
  final Comparator<AssetEntity>? sort;

  /// Optional client-side predicate applied to every fetched page (used for
  /// smart collections like screenshots, blurry or portraits).
  final bool Function(AssetEntity asset)? filter;

  /// Whether date headers should be interleaved when ordering by date.
  final bool showHeaders;

  final List<AssetEntity> items = <AssetEntity>[];
  final List<GridEntry> _entries = <GridEntry>[];

  /// Flattened list of assets and optional sticky headers used by grids.
  List<GridEntry> get entries => _entries;

  bool loading = false;
  bool loadingMore = false;
  bool initialized = false;
  bool hasMore = true;
  Object? error;
  int totalCount = 0;
  int _generation = 0;
  int _nextPage = 0;
  int _localOffset = 0;
  bool _disposed = false;

  Future<void> loadInitial() async {
    if (loading) return;
    final int gen = ++_generation;
    loading = true;
    error = null;
    initialized = false;
    items.clear();
    _entries.clear();
    _nextPage = 0;
    _localOffset = 0;
    hasMore = true;
    _safeNotify();
    try {
      if (assetIds != null) {
        await _loadLocal(gen, initial: true);
      } else {
        totalCount = await repo.count(albumId: albumId, query: query);
        if (gen != _generation) return;
        await _loadRemotePage(gen);
      }
    } catch (e) {
      if (gen == _generation) error = e;
    } finally {
      if (gen == _generation) {
        loading = false;
        initialized = true;
        _safeNotify();
      }
    }
  }

  Future<void> loadMore() async {
    if (loading || loadingMore || !hasMore || !initialized) return;
    final int gen = _generation;
    loadingMore = true;
    _safeNotify();
    try {
      if (assetIds != null) {
        await _loadLocal(gen, initial: false);
      } else {
        await _loadRemotePage(gen);
      }
    } catch (e) {
      if (gen == _generation) error = e;
    } finally {
      if (gen == _generation) {
        loadingMore = false;
        _safeNotify();
      }
    }
  }

  Future<void> _loadRemotePage(int gen) async {
    final bool Function(AssetEntity)? accept = filter;
    int scannedPages = 0;
    while (true) {
      final List<AssetEntity> chunk = await repo.fetchPage(
        albumId: albumId,
        page: _nextPage,
        pageSize: pageSize,
        query: query,
      );
      if (gen != _generation || _disposed) return;
      _nextPage++;
      if (chunk.isEmpty) {
        hasMore = false;
        return;
      }
      final List<AssetEntity> accepted = accept == null
          ? chunk
          : chunk.where(accept).toList(growable: false);
      if (accepted.isNotEmpty) _append(accepted);
      if (chunk.length < pageSize) hasMore = false;
      if (accept == null && totalCount > 0 && items.length >= totalCount) {
        hasMore = false;
      }
      // If a filtered page had no matches keep scanning a bounded number of
      // pages so sparse smart collections do not appear empty on first open.
      if (accepted.isNotEmpty || !hasMore || accept == null) return;
      scannedPages++;
      if (scannedPages >= 25) return;
    }
  }

  Future<void> _loadLocal(int gen, {required bool initial}) async {
    final List<String> ids = assetIds!;
    if (sort != null &&
        (query.sort != SortField.date || query.ascending)) {
      // Client-side ordering requested: resolve all IDs once (bounded by the
      // collection size) and sort locally.
      if (initial && ids.isNotEmpty) {
        final List<AssetEntity> resolved = await _resolveIds(ids);
        resolved.sort(sort);
        if (gen != _generation || _disposed) return;
        if (resolved.length > pageSize) {
          _append(resolved.take(pageSize).toList(growable: false));
          _localResolvedRemainder = resolved.skip(pageSize).toList();
        } else {
          _append(resolved);
        }
        if (_localResolvedRemainder.isEmpty) hasMore = false;
        totalCount = resolved.length;
      } else if (!initial && _localResolvedRemainder.isNotEmpty) {
        final List<AssetEntity> next = _localResolvedRemainder
            .take(pageSize)
            .toList(growable: false);
        _localResolvedRemainder =
            _localResolvedRemainder.skip(pageSize).toList();
        _append(next);
        hasMore = _localResolvedRemainder.isNotEmpty;
      } else if (!initial) {
        hasMore = false;
      }
      return;
    }
    final int end = (_localOffset + pageSize).clamp(0, ids.length);
    final List<String> slice = ids.sublist(_localOffset, end);
    _localOffset = end;
    totalCount = ids.length;
    if (slice.isEmpty) {
      hasMore = false;
      return;
    }
    final List<AssetEntity> resolved = await _resolveIds(slice);
    if (gen != _generation || _disposed) return;
    _append(resolved);
    hasMore = _localOffset < ids.length;
  }

  List<AssetEntity> _localResolvedRemainder = <AssetEntity>[];

  Future<List<AssetEntity>> _resolveIds(List<String> ids) async {
    final List<AssetEntity> resolved = <AssetEntity>[];
    // AssetEntity.fromId is cheap but hits the platform channel; run in
    // bounded batches to keep the isolate responsive.
    for (int i = 0; i < ids.length; i += 40) {
      final List<String> batch = ids.sublist(
        i,
        i + 40 > ids.length ? ids.length : i + 40,
      );
      final List<AssetEntity?> found = await Future.wait(
        batch.map((String id) => AssetEntity.fromId(id)),
      );
      for (final AssetEntity? asset in found) {
        if (asset != null) resolved.add(asset);
      }
    }
    return resolved;
  }

  void _append(List<AssetEntity> chunk) {
    items.addAll(chunk);
    final bool hideHeaders = !showHeaders ||
        query.sort == SortField.name ||
        query.sort == SortField.size ||
        query.sort == SortField.type;
    if (hideHeaders) {
      _entries.addAll(chunk.map((AssetEntity a) => MediaItem(a)));
    } else {
      DateTime? lastDay;
      for (final AssetEntity asset in chunk) {
        final DateTime date = asset.createDateTime;
        final DateTime day = DateTime(date.year, date.month, date.day);
        if (lastDay == null || day != lastDay) {
          lastDay = day;
          _entries.add(DateHeader(day));
        }
        _entries.add(MediaItem(asset));
      }
    }
  }

  Future<void> refresh() => loadInitial();

  void updateQuery(MediaFilterQuery next) {
    query = next;
    loadInitial();
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// Flattened grid entry: either a date header or a media item.
sealed class GridEntry {
  const GridEntry();
}

class DateHeader extends GridEntry {
  const DateHeader(this.day);
  final DateTime day;
}

class MediaItem extends GridEntry {
  const MediaItem(this.asset);
  final AssetEntity asset;
}

/// All user favorites (MediaStore flag OR local flag). Cached in memory for
/// quick grid badges and refreshed when the library revision changes.
class FavoritesIndex extends ChangeNotifier {
  FavoritesIndex(this.dao);

  final LumaDao dao;
  final Set<String> _ids = <String>{};
  final Set<String> _hidden = <String>{};
  bool _loaded = false;

  /// True when the asset is a MediaStore favorite or locally favorited, and
  /// has not been un-favorited in this session.
  bool isFavorite(AssetEntity asset) =>
      !_hidden.contains(asset.id) &&
      (asset.isFavorite || _ids.contains(asset.id));

  Set<String> get ids => Set<String>.unmodifiable(_ids);

  Future<void> load() async {
    try {
      final List<MediaMetaData> rows = await dao.allMeta();
      _ids
        ..clear()
        ..addAll(rows
            .where((MediaMetaData m) => m.isFavorite)
            .map((MediaMetaData m) => m.assetId));
      _loaded = true;
      notifyListeners();
    } catch (error) {
      debugPrint('Luma: favorites load failed: $error');
    }
  }

  Future<bool> setFavorite(AssetEntity asset, bool favorite) async {
    bool mediaStoreOk = false;
    try {
      if (!kIsWeb && Platform.isAndroid) {
        await PhotoManager.editor.android.favoriteAsset(
          entity: asset,
          favorite: favorite,
        );
        mediaStoreOk = true;
      }
    } catch (error) {
      debugPrint('Luma: MediaStore favorite failed, using local flag: $error');
    }
    await dao.setFavorite(asset.id, favorite);
    if (favorite) {
      _ids.add(asset.id);
      _hidden.remove(asset.id);
    } else {
      _ids.remove(asset.id);
      _hidden.add(asset.id);
    }
    notifyListeners();
    return mediaStoreOk || _loaded;
  }

  Future<void> refresh() => load();
}

final Provider<FavoritesIndex> favoritesIndexProvider =
    Provider<FavoritesIndex>((Ref ref) {
  final FavoritesIndex index = FavoritesIndex(ref.watch(daoProvider));
  index.load();
  return index;
});

/// Lightweight holder for app-wide tags cached from the local database.
final FutureProvider<Set<String>> allTagsProvider =
    FutureProvider<Set<String>>((Ref ref) async {
  ref.watch(libraryRevisionProvider);
  return ref.watch(daoProvider).allTags();
});
