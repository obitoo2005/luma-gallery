import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photo_manager/photo_manager.dart';

import '../../app/route_args.dart';
import '../../data/settings/app_settings.dart';
import '../../data/settings/settings_repository.dart';
import '../../design_system/components/glass_controls.dart';
import '../../design_system/components/media_grid.dart';
import '../../services/library/library_providers.dart';
import '../../services/media/media_actions_service.dart';
import '../../services/media/media_repository.dart';
import '../shared/batch_actions_sheet.dart';

class AlbumDetailScreen extends ConsumerStatefulWidget {
  const AlbumDetailScreen({super.key, required this.args});
  final AlbumDetailArgs args;

  @override
  ConsumerState<AlbumDetailScreen> createState() => _AlbumDetailScreenState();
}

class _AlbumDetailScreenState extends ConsumerState<AlbumDetailScreen> {
  MediaPager? _pager;
  final Set<String> _selectedIds = <String>{};
  int _lastRev = -1;

  void _ensurePager(AppSettings settings, int rev) {
    if (_pager == null) {
      _lastRev = rev;
      _pager = MediaPager(
        repo: ref.read(mediaRepositoryProvider),
        albumId: widget.args.albumId,
        query: MediaFilterQuery(
          sort: settings.sortField,
          ascending: settings.sortAscending,
        ),
        showHeaders: !settings.hideDateHeaders,
      )..loadInitial();
    } else if (_lastRev != rev) {
      _lastRev = rev;
      _pager!.refresh();
    }
  }

  @override
  void dispose() {
    _pager?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppSettings settings = ref.watch(settingsProvider);
    final int rev = ref.watch(libraryRevisionProvider);
    _ensurePager(settings, rev);
    final MediaPager pager = _pager!;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.args.title),
      ),
      body: AnimatedBuilder(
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
            return const LumaEmptyState(
              icon: Icons.photo_album_outlined,
              title: 'Empty album',
              message: 'No items remain in this folder.',
            );
          }
          final List<AssetEntity> selected = pager.items
              .where((AssetEntity a) => _selectedIds.contains(a.id))
              .toList(growable: false);

          return Stack(
            children: <Widget>[
              LumaMediaGridView(
                pager: pager,
                columns: settings.gridColumns,
                selectedIds: _selectedIds,
                heroPrefix: 'luma-album-${widget.args.albumId}',
                onColumnsChanged: (int cols) =>
                    ref.read(settingsProvider.notifier).setGridColumns(cols),
                onStartSelect: (AssetEntity a) =>
                    setState(() => _selectedIds.add(a.id)),
                onToggleSelect: (AssetEntity a) => setState(() {
                  if (!_selectedIds.remove(a.id)) _selectedIds.add(a.id);
                }),
                onSetSelected: (AssetEntity a, bool v) => setState(() {
                  if (v) {
                    _selectedIds.add(a.id);
                  } else {
                    _selectedIds.remove(a.id);
                  }
                }),
                onOpenAsset: (AssetEntity a, int i) {
                  if (a.type == AssetType.video) {
                    context.push('/video', extra: VideoRouteArgs(asset: a));
                  } else {
                    context.push(
                      '/viewer',
                      extra: ViewerRouteArgs(
                        assets: pager.items,
                        initialIndex: i,
                        heroPrefix: 'luma-album-${widget.args.albumId}',
                      ),
                    );
                  }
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
                      totalCount: pager.items.length,
                      onClear: () => setState(_selectedIds.clear),
                      onSelectAll: () => setState(() {
                        if (_selectedIds.length == pager.items.length) {
                          _selectedIds.clear();
                        } else {
                          _selectedIds
                            ..clear()
                            ..addAll(pager.items.map((AssetEntity a) => a.id));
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
                        if (ok && mounted) setState(_selectedIds.clear);
                      },
                      onMore: () => showBatchOperationsSheet(
                        context: context,
                        ref: ref,
                        assets: selected,
                        onCompleted: () => setState(_selectedIds.clear),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
