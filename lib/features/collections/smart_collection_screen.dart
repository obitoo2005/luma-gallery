import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photo_manager/photo_manager.dart';

import '../../app/route_args.dart';
import '../../core/utils/formatters.dart';
import '../../data/db/app_database.dart';
import '../../data/settings/app_settings.dart';
import '../../data/settings/settings_repository.dart';
import '../../design_system/components/glass_controls.dart';
import '../../design_system/components/media_grid.dart';
import '../../services/library/library_providers.dart';
import '../../services/media/media_actions.dart';
import '../../services/media/media_actions_service.dart';
import '../../services/media/media_filters.dart';
import '../../services/media/media_repository.dart';
import '../shared/batch_actions_sheet.dart';

class SmartCollectionScreen extends ConsumerStatefulWidget {
  const SmartCollectionScreen({super.key, required this.args});
  final SmartCollectionArgs args;

  @override
  ConsumerState<SmartCollectionScreen> createState() =>
      _SmartCollectionScreenState();
}

class _SmartCollectionScreenState extends ConsumerState<SmartCollectionScreen> {
  List<AssetEntity> _items = <AssetEntity>[];
  bool _loading = true;
  String? _error;
  final Set<String> _selectedIds = <String>{};
  int _lastRev = -1;

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final MediaRepository repo = ref.read(mediaRepositoryProvider);
      final FavoritesIndex favs = ref.read(favoritesIndexProvider);
      final MediaActions actions = ref.read(mediaActionsProvider);
      final dao = ref.read(daoProvider);

      if (widget.args.kind == SmartCollectionKind.duplicates ||
          widget.args.kind == SmartCollectionKind.similar ||
          widget.args.kind == SmartCollectionKind.blurry) {
        final List<MediaMetaData> meta = await dao.allMeta();
        final List<String> ids = <String>[];
        if (widget.args.kind == SmartCollectionKind.blurry) {
          for (final MediaMetaData m in meta) {
            if (m.blurScore != null && m.blurScore! < 42.0) {
              ids.add(m.assetId);
            }
          }
        } else if (widget.args.kind == SmartCollectionKind.duplicates) {
          final Map<String, List<String>> grouped = <String, List<String>>{};
          for (final MediaMetaData m in meta) {
            if (m.contentHash != null && m.contentHash!.isNotEmpty) {
              grouped
                  .putIfAbsent(m.contentHash!, () => <String>[])
                  .add(m.assetId);
            }
          }
          for (final List<String> g in grouped.values) {
            if (g.length > 1) ids.addAll(g);
          }
        } else {
          for (final MediaMetaData m in meta) {
            if (m.pHash != null && m.pHash!.isNotEmpty) ids.add(m.assetId);
          }
        }
        final List<AssetEntity> resolved = await actions.resolveAssets(ids);
        if (mounted) {
          setState(() {
            _items = resolved;
            _loading = false;
          });
        }
        return;
      }

      final DateTime now = DateTime.now();
      final DateTime recentCutoff = now.subtract(const Duration(days: 30));
      final MediaKind kind = switch (widget.args.kind) {
        SmartCollectionKind.videos ||
        SmartCollectionKind.screenRecordings =>
          MediaKind.videos,
        SmartCollectionKind.gifs => MediaKind.gifs,
        _ => MediaKind.all,
      };
      final MediaFilterQuery query = MediaFilterQuery(
        kind: kind,
        minDate:
            widget.args.kind == SmartCollectionKind.recent ? recentCutoff : null,
      );

      final List<AssetEntity> all = <AssetEntity>[];
      for (int page = 0; page < 8; page++) {
        final List<AssetEntity> chunk =
            await repo.fetchPage(page: page, pageSize: 150, query: query);
        if (chunk.isEmpty) break;
        all.addAll(chunk);
        if (chunk.length < 150) break;
      }

      final List<AssetEntity> filtered = <AssetEntity>[];
      for (final AssetEntity a in all) {
        final bool keep = switch (widget.args.kind) {
          SmartCollectionKind.favorites => favs.isFavorite(a),
          SmartCollectionKind.recent => a.createDateTime.isAfter(recentCutoff),
          SmartCollectionKind.screenshots => isScreenshotAsset(a),
          SmartCollectionKind.downloads => isDownloadAsset(a),
          SmartCollectionKind.videos => isVideoAsset(a),
          SmartCollectionKind.screenRecordings => isScreenRecordingAsset(a),
          SmartCollectionKind.gifs => isGifAsset(a),
          SmartCollectionKind.largeFiles =>
            (await actions.fileSizeOf(a)) >= kLargeFileThresholdBytes,
          SmartCollectionKind.portraits => isPortraitOrientationAsset(a),
          SmartCollectionKind.landscapes => isLandscapeOrientationAsset(a),
          SmartCollectionKind.onThisDay => isOnThisDay(a, now: now),
          SmartCollectionKind.memories => true,
          SmartCollectionKind.duplicates => false,
          SmartCollectionKind.similar => false,
          SmartCollectionKind.blurry => false,
        };
        if (keep) filtered.add(a);
      }

      if (mounted) {
        setState(() {
          _items = filtered;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = '$e';
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final int rev = ref.watch(libraryRevisionProvider);
    if (_lastRev != rev) {
      _lastRev = rev;
      Future<void>.microtask(_load);
    }
    final AppSettings settings = ref.watch(settingsProvider);
    final FavoritesIndex favs = ref.watch(favoritesIndexProvider);
    final List<AssetEntity> selected = _items
        .where((AssetEntity a) => _selectedIds.contains(a.id))
        .toList(growable: false);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.args.title),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? LumaErrorState(message: _error!, onRetry: _load)
              : _items.isEmpty
                  ? LumaEmptyState(
                      icon: Icons.auto_awesome_outlined,
                      title: 'Nothing here yet',
                      message: (widget.args.kind ==
                                  SmartCollectionKind.duplicates ||
                              widget.args.kind == SmartCollectionKind.similar ||
                              widget.args.kind == SmartCollectionKind.blurry)
                          ? 'Run a scan in Storage Cleaner to populate this collection.'
                          : 'Matching photos or videos on your device will appear here.',
                      action: (widget.args.kind ==
                                  SmartCollectionKind.duplicates ||
                              widget.args.kind == SmartCollectionKind.similar ||
                              widget.args.kind == SmartCollectionKind.blurry)
                          ? FilledButton(
                              onPressed: () => context.push('/cleaner'),
                              child: const Text('Open Storage Cleaner'),
                            )
                          : null,
                    )
                  : widget.args.kind == SmartCollectionKind.memories
                      ? _buildMemories(context, settings, favs)
                      : Stack(
                          children: <Widget>[
                            AnimatedBuilder(
                              animation: favs,
                              builder: (BuildContext context, Widget? _) {
                                return GridView.builder(
                                  padding: const EdgeInsets.fromLTRB(
                                    3,
                                    4,
                                    3,
                                    104,
                                  ),
                                  gridDelegate:
                                      SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: settings.gridColumns,
                                    mainAxisSpacing: 3,
                                    crossAxisSpacing: 3,
                                  ),
                                  itemCount: _items.length,
                                  itemBuilder: (BuildContext context, int i) {
                                    final AssetEntity a = _items[i];
                                    return MediaThumbnailTile(
                                      asset: a,
                                      thumbSize: 280,
                                      isFavorite: favs.isFavorite(a),
                                      selected: _selectedIds.contains(a.id),
                                      selectionMode: _selectedIds.isNotEmpty,
                                      heroPrefix:
                                          'luma-smart-${widget.args.kind.name}',
                                      onTap: () {
                                        if (_selectedIds.isNotEmpty) {
                                          setState(() {
                                            if (!_selectedIds.remove(a.id)) {
                                              _selectedIds.add(a.id);
                                            }
                                          });
                                        } else if (a.type == AssetType.video) {
                                          context.push(
                                            '/video',
                                            extra: VideoRouteArgs(asset: a),
                                          );
                                        } else {
                                          context.push(
                                            '/viewer',
                                            extra: ViewerRouteArgs(
                                              assets: _items,
                                              initialIndex: i,
                                              heroPrefix:
                                                  'luma-smart-${widget.args.kind.name}',
                                            ),
                                          );
                                        }
                                      },
                                      onLongPress: () => setState(() {
                                        _selectedIds.add(a.id);
                                      }),
                                    );
                                  },
                                );
                              },
                            ),
                            if (_selectedIds.isNotEmpty)
                              Positioned(
                                left: 0,
                                right: 0,
                                bottom: 0,
                                child: Center(
                                  child: SelectionBar(
                                    selectedCount: _selectedIds.length,
                                    totalCount: _items.length,
                                    onClear: () =>
                                        setState(_selectedIds.clear),
                                    onSelectAll: () => setState(() {
                                      if (_selectedIds.length ==
                                          _items.length) {
                                        _selectedIds.clear();
                                      } else {
                                        _selectedIds
                                          ..clear()
                                          ..addAll(_items.map((a) => a.id));
                                      }
                                    }),
                                    onShare: () => ref
                                        .read(mediaActionsProvider)
                                        .share(selected),
                                    onFavorite: () async {
                                      for (final AssetEntity a in selected) {
                                        await ref
                                            .read(mediaActionsProvider)
                                            .setFavorite(a, true);
                                      }
                                      setState(_selectedIds.clear);
                                    },
                                    onTrash: () async {
                                      final bool ok = await trashAssetsFlow(
                                        context,
                                        ref,
                                        selected,
                                      );
                                      if (ok && mounted) {
                                        setState(_selectedIds.clear);
                                        _load();
                                      }
                                    },
                                    onMore: () => showBatchOperationsSheet(
                                      context: context,
                                      ref: ref,
                                      assets: selected,
                                      onCompleted: () {
                                        setState(_selectedIds.clear);
                                        _load();
                                      },
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
    );
  }

  Widget _buildMemories(
    BuildContext context,
    AppSettings settings,
    FavoritesIndex favs,
  ) {
    final Map<String, List<AssetEntity>> byMonth = <String, List<AssetEntity>>{};
    for (final AssetEntity a in _items) {
      final String label = formatMonth(a.createDateTime);
      byMonth.putIfAbsent(label, () => <AssetEntity>[]).add(a);
    }
    final List<MapEntry<String, List<AssetEntity>>> groups =
        byMonth.entries.toList(growable: false);

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 32),
      itemCount: groups.length,
      itemBuilder: (BuildContext context, int i) {
        final MapEntry<String, List<AssetEntity>> group = groups[i];
        return Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Text(
                      group.key,
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      '${group.value.length} moments',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 150,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: group.value.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 6),
                  itemBuilder: (BuildContext context, int j) {
                    final AssetEntity a = group.value[j];
                    return SizedBox(
                      width: 132,
                      child: MediaThumbnailTile(
                        asset: a,
                        thumbSize: 280,
                        isFavorite: favs.isFavorite(a),
                        heroPrefix: 'luma-mem-${group.key}',
                        onTap: () => a.type == AssetType.video
                            ? context.push(
                                '/video',
                                extra: VideoRouteArgs(asset: a),
                              )
                            : context.push(
                                '/viewer',
                                extra: ViewerRouteArgs(
                                  assets: group.value,
                                  initialIndex: j,
                                  heroPrefix: 'luma-mem-${group.key}',
                                ),
                              ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
