import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photo_manager/photo_manager.dart';

import '../../app/route_args.dart';
import '../../core/utils/formatters.dart';
import '../../data/db/app_database.dart';
import '../../data/db/luma_dao.dart';
import '../../data/settings/app_settings.dart';
import '../../data/settings/settings_repository.dart';
import '../../design_system/components/glass_controls.dart';
import '../../design_system/components/media_grid.dart';
import '../../design_system/glass/liquid_glass.dart';
import '../../design_system/theme/luma_colors.dart';
import '../../services/library/library_providers.dart';
import '../../services/media/media_actions.dart';
import '../../services/media/media_actions_service.dart';
import '../../services/media/media_filters.dart';
import '../../services/media/media_repository.dart';
import '../shared/batch_actions_sheet.dart';
import '../shared/permission_gate.dart';

enum _SearchFilter {
  all('All'),
  photos('Photos'),
  videos('Videos'),
  screenshots('Screenshots'),
  portraits('Portraits'),
  landscape('Landscape'),
  gifs('GIFs'),
  large('Large files'),
  recent('Recently added'),
  favorites('Favorites'),
  duplicates('Duplicates'),
  similar('Similar');

  const _SearchFilter(this.label);
  final String label;
}

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final TextEditingController _queryCtrl = TextEditingController();
  _SearchFilter _filter = _SearchFilter.all;
  List<AssetEntity> _results = <AssetEntity>[];
  bool _searching = false;
  Timer? _debounce;
  final Set<String> _selectedIds = <String>{};
  int _searchGen = 0;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_runSearch);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _queryCtrl.dispose();
    super.dispose();
  }

  void _onQueryChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 220), _runSearch);
  }

  Future<void> _runSearch() async {
    final MediaAccess access = ref.read(mediaAccessProvider);
    if (access != MediaAccess.authorized && access != MediaAccess.limited) return;
    final int gen = ++_searchGen;
    setState(() => _searching = true);

    try {
      final String q = _queryCtrl.text.trim().toLowerCase();
      final MediaRepository repo = ref.read(mediaRepositoryProvider);
      final LumaDao dao = ref.read(daoProvider);
      final FavoritesIndex favs = ref.read(favoritesIndexProvider);
      final MediaActions actions = ref.read(mediaActionsProvider);

      // Load local metadata index for tag/duplicate/similar/dimension matching.
      final List<MediaMetaData> allMeta = await dao.allMeta();
      final Map<String, MediaMetaData> metaById = <String, MediaMetaData>{
        for (final MediaMetaData m in allMeta) m.assetId: m,
      };

      // Special local duplicate/similar filters use pre-scanned Rust hashes.
      if (_filter == _SearchFilter.duplicates ||
          _filter == _SearchFilter.similar) {
        final Map<String, List<MediaMetaData>> byContent =
            <String, List<MediaMetaData>>{};
        for (final MediaMetaData m in allMeta) {
          final String? h = m.contentHash;
          if (h != null && h.isNotEmpty) {
            byContent.putIfAbsent(h, () => <MediaMetaData>[]).add(m);
          }
        }
        final List<String> ids = <String>[];
        if (_filter == _SearchFilter.duplicates) {
          for (final List<MediaMetaData> grp in byContent.values) {
            if (grp.length > 1) {
              ids.addAll(grp.map((MediaMetaData m) => m.assetId));
            }
          }
        } else {
          for (final MediaMetaData m in allMeta) {
            if (m.pHash != null && m.pHash!.isNotEmpty) {
              ids.add(m.assetId);
            }
          }
        }
        final List<AssetEntity> resolved = await actions.resolveAssets(ids);
        if (!mounted || gen != _searchGen) return;
        setState(() {
          _results = resolved.where((AssetEntity a) {
            if (q.isEmpty) return true;
            return _matchesText(a, q, metaById[a.id]);
          }).toList(growable: false);
          _searching = false;
        });
        return;
      }

      // Scan up to 1,200 recent MediaStore items in bounded pages for instant offline search.
      final List<AssetEntity> pool = <AssetEntity>[];
      final DateTime now = DateTime.now();
      final DateTime recentCutoff = now.subtract(const Duration(days: 30));

      final MediaKind kind = switch (_filter) {
        _SearchFilter.photos => MediaKind.photos,
        _SearchFilter.videos => MediaKind.videos,
        _SearchFilter.gifs => MediaKind.gifs,
        _ => MediaKind.all,
      };
      final MediaFilterQuery baseQuery = MediaFilterQuery(
        kind: kind,
        minDate: _filter == _SearchFilter.recent ? recentCutoff : null,
      );

      for (int page = 0; page < 8; page++) {
        final List<AssetEntity> chunk = await repo.fetchPage(
          page: page,
          pageSize: 150,
          query: baseQuery,
        );
        if (gen != _searchGen || !mounted) return;
        if (chunk.isEmpty) break;
        pool.addAll(chunk);
        if (chunk.length < 150) break;
      }

      final List<AssetEntity> matched = <AssetEntity>[];
      for (final AssetEntity asset in pool) {
        final bool filterOk = switch (_filter) {
          _SearchFilter.all => true,
          _SearchFilter.photos => isImageAsset(asset),
          _SearchFilter.videos => isVideoAsset(asset),
          _SearchFilter.screenshots => isScreenshotAsset(asset),
          _SearchFilter.portraits => isPortraitOrientationAsset(asset),
          _SearchFilter.landscape => isLandscapeOrientationAsset(asset),
          _SearchFilter.gifs => isGifAsset(asset),
          _SearchFilter.large =>
            (await actions.fileSizeOf(asset)) >= kLargeFileThresholdBytes,
          _SearchFilter.recent => asset.createDateTime.isAfter(recentCutoff),
          _SearchFilter.favorites => favs.isFavorite(asset),
          _SearchFilter.duplicates => true,
          _SearchFilter.similar => true,
        };
        if (!filterOk) continue;
        if (q.isEmpty || _matchesText(asset, q, metaById[asset.id])) {
          matched.add(asset);
        }
      }

      if (!mounted || gen != _searchGen) return;
      setState(() {
        _results = matched;
        _searching = false;
      });
    } catch (_) {
      if (mounted && gen == _searchGen) {
        setState(() => _searching = false);
      }
    }
  }

  bool _matchesText(AssetEntity asset, String q, MediaMetaData? meta) {
    final String title = (asset.title ?? '').toLowerCase();
    final String path = (asset.relativePath ?? '').toLowerCase();
    final String mime = (asset.mimeType ?? '').toLowerCase();
    final String ext = fileExtension(title);
    final DateTime dt = asset.createDateTime;
    final String monthName = DateFormat('MMMM').format(dt).toLowerCase();
    final String yearStr = '${dt.year}';
    final String isoDate = DateFormat('yyyy-MM-dd').format(dt);
    final String dims = '${asset.width}x${asset.height}';
    final String tags = (meta?.tags ?? '').toLowerCase();
    final String typeWord =
        asset.type == AssetType.video ? 'video' : 'photo image';

    if (title.contains(q) ||
        path.contains(q) ||
        mime.contains(q) ||
        ext == q.replaceAll('.', '') ||
        monthName.contains(q) ||
        yearStr == q ||
        isoDate.contains(q) ||
        dims.contains(q) ||
        tags.contains(q) ||
        typeWord.contains(q)) {
      return true;
    }
    if (q == '4k' && (asset.width >= 3840 || asset.height >= 3840)) {
      return true;
    }
    if (q == 'hd' && (asset.width >= 1280 || asset.height >= 1280)) {
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final LumaColors luma = context.lumaColors;
    final AppSettings settings = ref.watch(settingsProvider);
    final FavoritesIndex favs = ref.watch(favoritesIndexProvider);
    final List<AssetEntity> selected = _results
        .where((AssetEntity a) => _selectedIds.contains(a.id))
        .toList(growable: false);

    return PermissionGate(
      child: Stack(
        children: <Widget>[
          SafeArea(
            bottom: false,
            child: Column(
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
                  child: LiquidGlass(
                    borderRadius: 26,
                    blur: 20,
                    thickness: 14,
                    interactive: true,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 4,
                    ),
                    child: Row(
                      children: <Widget>[
                        Icon(
                          Icons.search_rounded,
                          color: luma.textSecondary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _queryCtrl,
                            onChanged: _onQueryChanged,
                            onSubmitted: (_) => _runSearch(),
                            decoration: const InputDecoration(
                              hintText:
                                  'Search name, album, month, tag, ext, 4K…',
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              filled: false,
                              contentPadding: EdgeInsets.symmetric(vertical: 12),
                            ),
                          ),
                        ),
                        if (_queryCtrl.text.isNotEmpty)
                          IconButton(
                            tooltip: 'Clear search',
                            onPressed: () {
                              _queryCtrl.clear();
                              _runSearch();
                            },
                            icon: const Icon(Icons.close_rounded, size: 20),
                          ),
                      ],
                    ),
                  ),
                ),
                SizedBox(
                  height: 44,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    scrollDirection: Axis.horizontal,
                    itemCount: _SearchFilter.values.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (BuildContext context, int i) {
                      final _SearchFilter f = _SearchFilter.values[i];
                      return GlassPillButton(
                        label: f.label,
                        compact: true,
                        selected: _filter == f,
                        onPressed: () {
                          setState(() => _filter = f);
                          _runSearch();
                        },
                      );
                    },
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: _searching
                      ? const Center(child: CircularProgressIndicator())
                      : _results.isEmpty
                          ? LumaEmptyState(
                              icon: Icons.search_off_rounded,
                              title: 'No matches found',
                              message: (_filter == _SearchFilter.duplicates ||
                                      _filter == _SearchFilter.similar)
                                  ? 'Run a Storage Cleaner scan first to index exact duplicates and similar photos.'
                                  : 'Try another filename, month, tag, or filter chip.',
                              action: (_filter == _SearchFilter.duplicates ||
                                      _filter == _SearchFilter.similar)
                                  ? FilledButton.icon(
                                      onPressed: () => context.push('/cleaner'),
                                      icon: const Icon(Icons.cleaning_services_outlined),
                                      label: const Text('Open Storage Cleaner'),
                                    )
                                  : null,
                            )
                          : AnimatedBuilder(
                              animation: favs,
                              builder: (BuildContext context, Widget? _) {
                                return GridView.builder(
                                  padding: const EdgeInsets.fromLTRB(
                                    3,
                                    0,
                                    3,
                                    108,
                                  ),
                                  gridDelegate:
                                      SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: settings.gridColumns,
                                    mainAxisSpacing: 3,
                                    crossAxisSpacing: 3,
                                  ),
                                  itemCount: _results.length,
                                  itemBuilder: (BuildContext context, int i) {
                                    final AssetEntity asset = _results[i];
                                    final bool isSel =
                                        _selectedIds.contains(asset.id);
                                    return MediaThumbnailTile(
                                      asset: asset,
                                      thumbSize: 280,
                                      isFavorite: favs.isFavorite(asset),
                                      selected: isSel,
                                      selectionMode: _selectedIds.isNotEmpty,
                                      heroPrefix: 'luma-search',
                                      onTap: () {
                                        if (_selectedIds.isNotEmpty) {
                                          setState(() {
                                            if (!_selectedIds.remove(asset.id)) {
                                              _selectedIds.add(asset.id);
                                            }
                                          });
                                        } else if (asset.type ==
                                            AssetType.video) {
                                          context.push(
                                            '/video',
                                            extra: VideoRouteArgs(asset: asset),
                                          );
                                        } else {
                                          context.push(
                                            '/viewer',
                                            extra: ViewerRouteArgs(
                                              assets: _results,
                                              initialIndex: i,
                                              heroPrefix: 'luma-search',
                                            ),
                                          );
                                        }
                                      },
                                      onLongPress: () => setState(() {
                                        _selectedIds.add(asset.id);
                                      }),
                                    );
                                  },
                                );
                              },
                            ),
                ),
              ],
            ),
          ),
          if (_selectedIds.isNotEmpty)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Center(
                child: SelectionBar(
                  selectedCount: _selectedIds.length,
                  totalCount: _results.length,
                  onClear: () => setState(_selectedIds.clear),
                  onSelectAll: () => setState(() {
                    if (_selectedIds.length == _results.length) {
                      _selectedIds.clear();
                    } else {
                      _selectedIds
                        ..clear()
                        ..addAll(_results.map((AssetEntity a) => a.id));
                    }
                  }),
                  onShare: () =>
                      ref.read(mediaActionsProvider).share(selected),
                  onFavorite: () async {
                    for (final AssetEntity a in selected) {
                      await ref
                          .read(mediaActionsProvider)
                          .setFavorite(a, true);
                    }
                    setState(_selectedIds.clear);
                  },
                  onTrash: () async {
                    final bool ok =
                        await trashAssetsFlow(context, ref, selected);
                    if (ok && mounted) {
                      setState(_selectedIds.clear);
                      _runSearch();
                    }
                  },
                  onMore: () => showBatchOperationsSheet(
                    context: context,
                    ref: ref,
                    assets: selected,
                    onCompleted: () {
                      setState(_selectedIds.clear);
                      _runSearch();
                    },
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
