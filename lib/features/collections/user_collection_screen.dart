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
import '../shared/batch_actions_sheet.dart';

class UserCollectionScreen extends ConsumerStatefulWidget {
  const UserCollectionScreen({super.key, required this.args});
  final UserCollectionArgs args;

  @override
  ConsumerState<UserCollectionScreen> createState() =>
      _UserCollectionScreenState();
}

class _UserCollectionScreenState extends ConsumerState<UserCollectionScreen> {
  List<AssetEntity> _items = <AssetEntity>[];
  bool _loading = true;
  final Set<String> _selectedIds = <String>{};
  int _lastRev = -1;
  late String _title = widget.args.title;

  Future<void> _load() async {
    setState(() => _loading = true);
    final MediaActions actions = ref.read(mediaActionsProvider);
    final List<String> ids;
    if (widget.args.collectionId != null) {
      ids = await actions.collectionAssetIds(widget.args.collectionId!);
    } else if (widget.args.tag != null) {
      ids = await actions.assetIdsWithTag(widget.args.tag!);
    } else {
      ids = const <String>[];
    }
    final List<AssetEntity> resolved = await actions.resolveAssets(ids);
    if (mounted) {
      setState(() {
        _items = resolved;
        _loading = false;
      });
    }
  }

  Future<void> _renameCollection() async {
    final String? id = widget.args.collectionId;
    if (id == null) return;
    final String? next = await showPromptDialog(
      context: context,
      title: 'Rename collection',
      hint: 'Collection name',
      initialValue: _title,
    );
    if (next == null || next.trim().isEmpty) return;
    await ref.read(mediaActionsProvider).renameCollection(id, next);
    if (mounted) setState(() => _title = next.trim());
  }

  Future<void> _deleteCollection() async {
    final String? id = widget.args.collectionId;
    if (id == null) return;
    final bool ok = await showLumaConfirm(
      context: context,
      title: 'Delete "$_title"?',
      message:
          'Deleting this virtual collection does NOT delete any photos or videos from your device.',
      confirmLabel: 'Delete collection',
      destructive: true,
    );
    if (!ok || !mounted) return;
    await ref.read(mediaActionsProvider).deleteCollection(id);
    if (mounted) Navigator.of(context).pop();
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
        title: Text(_title),
        actions: <Widget>[
          if (widget.args.collectionId != null)
            PopupMenuButton<String>(
              onSelected: (String v) {
                if (v == 'rename') _renameCollection();
                if (v == 'delete') _deleteCollection();
              },
              itemBuilder: (_) => const <PopupMenuEntry<String>>[
                PopupMenuItem<String>(value: 'rename', child: Text('Rename')),
                PopupMenuItem<String>(
                  value: 'delete',
                  child: Text('Delete collection'),
                ),
              ],
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _items.isEmpty
              ? LumaEmptyState(
                  icon: Icons.collections_bookmark_outlined,
                  title: 'No items yet',
                  message: widget.args.collectionId != null
                      ? 'Select photos in your library and choose "Add to collection".'
                      : 'No items carry this tag yet.',
                )
              : Stack(
                  children: <Widget>[
                    AnimatedBuilder(
                      animation: favs,
                      builder: (BuildContext context, Widget? _) {
                        return GridView.builder(
                          padding: const EdgeInsets.fromLTRB(3, 4, 3, 104),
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
                              heroPrefix: 'luma-col-${widget.args.title}',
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
                                          'luma-col-${widget.args.title}',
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
                            onClear: () => setState(_selectedIds.clear),
                            onSelectAll: () => setState(() {
                              if (_selectedIds.length == _items.length) {
                                _selectedIds.clear();
                              } else {
                                _selectedIds
                                  ..clear()
                                  ..addAll(_items.map((a) => a.id));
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
                              if (widget.args.collectionId != null) {
                                await ref
                                    .read(mediaActionsProvider)
                                    .removeFromCollection(
                                      widget.args.collectionId!,
                                      selected.map((a) => a.id),
                                    );
                                setState(_selectedIds.clear);
                                _load();
                              } else {
                                final bool ok = await trashAssetsFlow(
                                  context,
                                  ref,
                                  selected,
                                );
                                if (ok && mounted) {
                                  setState(_selectedIds.clear);
                                  _load();
                                }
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
}
