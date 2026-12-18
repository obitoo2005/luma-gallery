import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photo_manager/photo_manager.dart';

import '../../app/route_args.dart';
import '../../data/settings/app_settings.dart';
import '../../data/settings/settings_repository.dart';
import '../../design_system/components/glass_controls.dart';
import '../../design_system/components/luma_haptics.dart';
import '../../design_system/components/media_grid.dart';
import '../../design_system/theme/luma_colors.dart';
import '../../services/library/library_providers.dart';
import '../../services/media/media_actions_service.dart';
import '../../services/media/media_repository.dart';
import '../shared/batch_actions_sheet.dart';
import '../shared/permission_gate.dart';

class PhotosScreen extends ConsumerStatefulWidget {
  const PhotosScreen({
    super.key,
    this.onNavVisibilityChanged,
    this.onSelectionModeChanged,
  });

  final ValueChanged<bool>? onNavVisibilityChanged;
  final ValueChanged<bool>? onSelectionModeChanged;

  @override
  ConsumerState<PhotosScreen> createState() => _PhotosScreenState();
}

class _PhotosScreenState extends ConsumerState<PhotosScreen> {
  MediaPager? _pager;
  final ScrollController _scroll = ScrollController();
  final Set<String> _selectedIds = <String>{};
  int _lastRevision = -1;
  SortField? _lastSort;
  bool? _lastAsc;
  bool? _lastHideHeaders;
  bool _navVisible = true;
  double _lastScrollOffset = 0;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_trackScroll);
  }

  @override
  void dispose() {
    _scroll.removeListener(_trackScroll);
    _scroll.dispose();
    _pager?.dispose();
    super.dispose();
  }

  void _trackScroll() {
    if (!_scroll.hasClients) return;
    final double offset = _scroll.offset;
    final ScrollDirection dir = _scroll.position.userScrollDirection;
    bool nextVisible = _navVisible;
    if (offset <= 24) {
      nextVisible = true;
    } else if (dir == ScrollDirection.reverse && offset - _lastScrollOffset > 12) {
      nextVisible = false;
    } else if (dir == ScrollDirection.forward && _lastScrollOffset - offset > 8) {
      nextVisible = true;
    }
    _lastScrollOffset = offset;
    if (nextVisible != _navVisible) {
      _navVisible = nextVisible;
      widget.onNavVisibilityChanged?.call(nextVisible);
    }
  }

  void _ensurePager(AppSettings settings, int revision, MediaAccess access) {
    if (access != MediaAccess.authorized && access != MediaAccess.limited) {
      return;
    }
    final MediaFilterQuery query = MediaFilterQuery(
      sort: settings.sortField,
      ascending: settings.sortAscending,
    );
    if (_pager == null) {
      _lastRevision = revision;
      _lastSort = settings.sortField;
      _lastAsc = settings.sortAscending;
      _lastHideHeaders = settings.hideDateHeaders;
      _pager = MediaPager(
        repo: ref.read(mediaRepositoryProvider),
        query: query,
        showHeaders: !settings.hideDateHeaders,
      )..loadInitial();
      return;
    }
    final bool queryChanged = _lastSort != settings.sortField ||
        _lastAsc != settings.sortAscending ||
        _lastHideHeaders != settings.hideDateHeaders;
    if (queryChanged) {
      _lastSort = settings.sortField;
      _lastAsc = settings.sortAscending;
      _lastHideHeaders = settings.hideDateHeaders;
      _lastRevision = revision;
      _pager!.dispose();
      _pager = MediaPager(
        repo: ref.read(mediaRepositoryProvider),
        query: query,
        showHeaders: !settings.hideDateHeaders,
      )..loadInitial();
    } else if (_lastRevision != revision) {
      _lastRevision = revision;
      _pager!.refresh();
    }
  }

  void _updateSelection(VoidCallback mutate) {
    final bool wasEmpty = _selectedIds.isEmpty;
    setState(mutate);
    final bool isEmpty = _selectedIds.isEmpty;
    if (wasEmpty != isEmpty) {
      widget.onSelectionModeChanged?.call(!isEmpty);
    }
  }

  void _clearSelection() => _updateSelection(_selectedIds.clear);

  List<AssetEntity> _selectedAssets() {
    final MediaPager? pager = _pager;
    if (pager == null || _selectedIds.isEmpty) return const <AssetEntity>[];
    return pager.items
        .where((AssetEntity a) => _selectedIds.contains(a.id))
        .toList(growable: false);
  }

  void _openViewOptionsSheet() {
    showLumaSheet<void>(
      context: context,
      builder: (BuildContext ctx) {
        return Consumer(
          builder: (BuildContext context, WidgetRef ref, Widget? _) {
            final AppSettings s = ref.watch(settingsProvider);
            final SettingsController ctrl = ref.read(settingsProvider.notifier);
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  const SheetHeader(
                    title: 'View & sort',
                    icon: Icons.tune_rounded,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Grid columns: ${s.gridColumns}',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  Slider(
                    value: s.gridColumns.toDouble(),
                    min: 2,
                    max: 6,
                    divisions: 4,
                    label: '${s.gridColumns} columns',
                    onChanged: (double v) {
                      LumaHaptics.selection();
                      ctrl.setGridColumns(v.round());
                    },
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Sort by',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  const SizedBox(height: 8),
                  GlassSegmented<SortField>(
                    segments: SortField.values,
                    selected: s.sortField,
                    labelBuilder: (SortField f) => switch (f) {
                      SortField.date => 'Date',
                      SortField.name => 'Name',
                      SortField.size => 'Size',
                      SortField.type => 'Type',
                    },
                    onChanged: (SortField f) => ctrl.setSort(f, s.sortAscending),
                  ),
                  const SizedBox(height: 12),
                  GlassSegmented<bool>(
                    segments: const <bool>[false, true],
                    selected: s.sortAscending,
                    labelBuilder: (bool asc) =>
                        asc ? 'Oldest / A–Z' : 'Newest / Z–A',
                    onChanged: (bool asc) => ctrl.setSort(s.sortField, asc),
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Hide date headers'),
                    subtitle: const Text(
                      'Show a continuous grid without day dividers',
                    ),
                    value: s.hideDateHeaders,
                    onChanged: ctrl.setHideDateHeaders,
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppSettings settings = ref.watch(settingsProvider);
    final int revision = ref.watch(libraryRevisionProvider);
    final MediaAccess access = ref.watch(mediaAccessProvider);
    final LumaColors luma = context.lumaColors;

    _ensurePager(settings, revision, access);

    return PermissionGate(
      child: Builder(
        builder: (BuildContext context) {
          final MediaPager? pager = _pager;
          if (pager == null) {
            return const Center(child: CircularProgressIndicator());
          }
          return AnimatedBuilder(
            animation: pager,
            builder: (BuildContext context, Widget? _) {
              if (pager.loading && pager.items.isEmpty) {
                return const Center(child: CircularProgressIndicator());
              }
              if (pager.error != null && pager.items.isEmpty) {
                return LumaErrorState(
                  message: '${pager.error}',
                  onRetry: pager.refresh,
                );
              }
              if (pager.initialized && pager.items.isEmpty) {
                return LumaEmptyState(
                  icon: Icons.photo_outlined,
                  title: 'No photos or videos yet',
                  message:
                      'Photos and videos stored on this device will appear here.',
                  action: FilledButton.icon(
                    onPressed: pager.refresh,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Refresh'),
                  ),
                );
              }

              final bool selectionMode = _selectedIds.isNotEmpty;

              return Stack(
                children: <Widget>[
                  RefreshIndicator(
                    onRefresh: () async {
                      ref.read(mediaRepositoryProvider).clearCache();
                      await pager.refresh();
                    },
                    child: LumaMediaGridView(
                      pager: pager,
                      columns: settings.gridColumns,
                      selectedIds: _selectedIds,
                      scrollController: _scroll,
                      onColumnsChanged: (int cols) => ref
                          .read(settingsProvider.notifier)
                          .setGridColumns(cols),
                      onStartSelect: (AssetEntity asset) =>
                          _updateSelection(() => _selectedIds.add(asset.id)),
                      onToggleSelect: (AssetEntity asset) => _updateSelection(() {
                        if (!_selectedIds.remove(asset.id)) {
                          _selectedIds.add(asset.id);
                        }
                      }),
                      onSetSelected: (AssetEntity asset, bool value) =>
                          _updateSelection(() {
                        if (value) {
                          _selectedIds.add(asset.id);
                        } else {
                          _selectedIds.remove(asset.id);
                        }
                      }),
                      onOpenAsset: (AssetEntity asset, int index) {
                        if (asset.type == AssetType.video) {
                          context.push(
                            '/video',
                            extra: VideoRouteArgs(asset: asset),
                          );
                        } else {
                          context.push(
                            '/viewer',
                            extra: ViewerRouteArgs(
                              assets: pager.items,
                              initialIndex: index,
                              heroPrefix: 'luma-media',
                            ),
                          );
                        }
                      },
                      topSlivers: <Widget>[
                        SliverAppBar(
                          floating: true,
                          snap: true,
                          backgroundColor:
                              luma.background.withValues(alpha: 0.86),
                          surfaceTintColor: Colors.transparent,
                          title: Row(
                            children: <Widget>[
                              Text(
                                'Luma',
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineMedium
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              if (pager.totalCount > 0) ...<Widget>[
                                const SizedBox(width: 8),
                                LumaBadge(label: '${pager.totalCount}'),
                              ],
                            ],
                          ),
                          actions: <Widget>[
                            IconButton(
                              tooltip: 'View & sort',
                              onPressed: _openViewOptionsSheet,
                              icon: const Icon(Icons.tune_rounded),
                            ),
                            IconButton(
                              tooltip: 'Settings',
                              onPressed: () => context.push('/settings'),
                              icon: const Icon(Icons.settings_outlined),
                            ),
                            PopupMenuButton<String>(
                              tooltip: 'More tools',
                              onSelected: (String value) {
                                switch (value) {
                                  case 'recent':
                                    context.push(
                                      '/smart',
                                      extra: const SmartCollectionArgs(
                                        kind: SmartCollectionKind.recent,
                                        title: 'Recently added',
                                      ),
                                    );
                                  case 'cleaner':
                                    context.push('/cleaner');
                                  case 'vault':
                                    context.push('/vault');
                                  case 'trash':
                                    context.push('/trash');
                                }
                              },
                              itemBuilder: (BuildContext context) =>
                                  const <PopupMenuEntry<String>>[
                                PopupMenuItem<String>(
                                  value: 'recent',
                                  child: Text('Recently added'),
                                ),
                                PopupMenuItem<String>(
                                  value: 'cleaner',
                                  child: Text('Storage cleaner'),
                                ),
                                PopupMenuItem<String>(
                                  value: 'vault',
                                  child: Text('Private vault'),
                                ),
                                PopupMenuItem<String>(
                                  value: 'trash',
                                  child: Text('Recently deleted'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (selectionMode)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: Center(
                        child: SelectionBar(
                          selectedCount: _selectedIds.length,
                          totalCount: pager.items.length,
                          onClear: _clearSelection,
                          onSelectAll: () => _updateSelection(() {
                            if (_selectedIds.length == pager.items.length) {
                              _selectedIds.clear();
                            } else {
                              _selectedIds
                                ..clear()
                                ..addAll(
                                  pager.items.map((AssetEntity a) => a.id),
                                );
                            }
                          }),
                          onShare: () async {
                            final List<AssetEntity> list = _selectedAssets();
                            try {
                              await ref.read(mediaActionsProvider).share(list);
                            } catch (e) {
                              if (context.mounted) {
                                showLumaSnack(context, '$e', error: true);
                              }
                            }
                          },
                          onFavorite: () async {
                            final List<AssetEntity> list = _selectedAssets();
                            final mediaActions =
                                ref.read(mediaActionsProvider);
                            for (final AssetEntity a in list) {
                              await mediaActions.setFavorite(a, true);
                            }
                            if (context.mounted) {
                              showLumaSnack(
                                context,
                                'Added ${list.length} to Favorites.',
                              );
                            }
                            _clearSelection();
                          },
                          onTrash: () async {
                            final bool moved = await trashAssetsFlow(
                              context,
                              ref,
                              _selectedAssets(),
                            );
                            if (moved) _clearSelection();
                          },
                          onMore: () {
                            showBatchOperationsSheet(
                              context: context,
                              ref: ref,
                              assets: _selectedAssets(),
                              onCompleted: _clearSelection,
                            );
                          },
                        ),
                      ),
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
