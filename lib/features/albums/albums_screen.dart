import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photo_manager/photo_manager.dart';

import '../../app/route_args.dart';
import '../../core/utils/formatters.dart';
import '../../data/db/app_database.dart';
import '../../data/db/luma_dao.dart';
import '../../data/settings/app_settings.dart';
import '../../data/settings/settings_repository.dart';
import '../../design_system/components/glass_controls.dart';
import '../../design_system/theme/luma_colors.dart';
import '../../services/library/library_providers.dart';
import '../../services/media/media_actions_service.dart';
import '../../services/media/thumbnail_cache.dart';
import '../shared/batch_actions_sheet.dart';
import '../shared/permission_gate.dart';

enum _AlbumSort { recent, name, count }

class _AlbumSummary {
  _AlbumSummary({
    required this.path,
    required this.displayName,
    required this.count,
    required this.coverAsset,
    required this.pinned,
    required this.hidden,
    required this.sizeBytes,
  });

  final AssetPathEntity path;
  final String displayName;
  final int count;
  final AssetEntity? coverAsset;
  final bool pinned;
  final bool hidden;
  final int sizeBytes;
}

class AlbumsScreen extends ConsumerStatefulWidget {
  const AlbumsScreen({super.key});

  @override
  ConsumerState<AlbumsScreen> createState() => _AlbumsScreenState();
}

class _AlbumsScreenState extends ConsumerState<AlbumsScreen> {
  List<_AlbumSummary> _albums = <_AlbumSummary>[];
  bool _loading = true;
  Object? _error;
  bool _gridMode = true;
  bool _showHidden = false;
  _AlbumSort _sort = _AlbumSort.recent;
  int _lastRev = -1;
  MediaAccess? _lastAccess;

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final repo = ref.read(mediaRepositoryProvider);
      final LumaDao dao = ref.read(daoProvider);
      final AppSettings settings = ref.read(settingsProvider);
      final List<AssetPathEntity> paths = await repo.albumPaths();
      final List<AlbumMetaData> metaList = await dao.allAlbumMeta();
      final Map<String, AlbumMetaData> metaMap = <String, AlbumMetaData>{
        for (final AlbumMetaData m in metaList) m.albumId: m,
      };

      final List<_AlbumSummary> summaries = <_AlbumSummary>[];
      for (final AssetPathEntity path in paths) {
        final int count = await path.assetCountAsync;
        if (count == 0) continue;
        final AlbumMetaData? meta = metaMap[path.id];
        AssetEntity? cover;
        if (meta?.coverAssetId != null) {
          cover = await AssetEntity.fromId(meta!.coverAssetId!);
        }
        if (cover == null) {
          final List<AssetEntity> first =
              await path.getAssetListPaged(page: 0, size: 1);
          if (first.isNotEmpty) cover = first.first;
        }
        int approxSize = 0;
        if (count <= 80) {
          final List<AssetEntity> sample =
              await path.getAssetListPaged(page: 0, size: count);
          for (final AssetEntity a in sample) {
            approxSize += await ref.read(mediaActionsProvider).fileSizeOf(a);
          }
        } else {
          final List<AssetEntity> sample =
              await path.getAssetListPaged(page: 0, size: 10);
          int sampleBytes = 0;
          for (final AssetEntity a in sample) {
            sampleBytes += await ref.read(mediaActionsProvider).fileSizeOf(a);
          }
          if (sample.isNotEmpty) {
            approxSize = (sampleBytes / sample.length * count).round();
          }
        }
        final bool hidden =
            (meta?.hidden ?? false) || settings.hideAlbums.contains(path.id);
        summaries.add(
          _AlbumSummary(
            path: path,
            displayName: (meta?.name.isNotEmpty ?? false)
                ? meta!.name
                : path.name,
            count: count,
            coverAsset: cover,
            pinned: meta?.pinned ?? false,
            hidden: hidden,
            sizeBytes: approxSize,
          ),
        );
      }
      _applySort(summaries);
      if (mounted) {
        setState(() {
          _albums = summaries;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e;
          _loading = false;
        });
      }
    }
  }

  void _applySort(List<_AlbumSummary> list) {
    list.sort((_AlbumSummary a, _AlbumSummary b) {
      if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
      switch (_sort) {
        case _AlbumSort.name:
          return a.displayName
              .toLowerCase()
              .compareTo(b.displayName.toLowerCase());
        case _AlbumSort.count:
          return b.count.compareTo(a.count);
        case _AlbumSort.recent:
          final int bt = b.coverAsset?.createDateTime.millisecondsSinceEpoch ?? 0;
          final int at = a.coverAsset?.createDateTime.millisecondsSinceEpoch ?? 0;
          return bt.compareTo(at);
      }
    });
  }

  Future<void> _showAlbumActions(_AlbumSummary album) async {
    final LumaDao dao = ref.read(daoProvider);
    final SettingsController settingsCtrl = ref.read(settingsProvider.notifier);
    final List<AlbumMetaData> metaList = await dao.allAlbumMeta();
    final AlbumMetaData? current = metaList
        .where((AlbumMetaData m) => m.albumId == album.path.id)
        .firstOrNull;
    if (!mounted) return;

    await showLumaSheet<void>(
      context: context,
      builder: (BuildContext sheetCtx) {
        return SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              SheetHeader(
                title: album.displayName,
                subtitle:
                    'Device folder (MediaStore) · ${album.count} items · ${formatBytes(album.sizeBytes)}',
                icon: Icons.photo_album_outlined,
              ),
              LumaCard(
                margin: const EdgeInsets.symmetric(horizontal: 12),
                child: Column(
                  children: <Widget>[
                    LumaListRow(
                      title: album.pinned ? 'Unpin album' : 'Pin album to top',
                      leading: Icon(
                        album.pinned
                            ? Icons.push_pin_rounded
                            : Icons.push_pin_outlined,
                      ),
                      onTap: () async {
                        Navigator.pop(sheetCtx);
                        await dao.upsertAlbumMeta(
                          AlbumMetaCompanion(
                            albumId: Value<String>(album.path.id),
                            name: Value<String>(current?.name ?? ''),
                            coverAssetId: Value<String?>(current?.coverAssetId),
                            pinned: Value<bool>(!album.pinned),
                            hidden: Value<bool>(current?.hidden ?? false),
                          ),
                        );
                        _load();
                      },
                    ),
                    LumaListRow(
                      title: 'Rename display label',
                      subtitle:
                          'Renames how this folder appears in Luma without altering disk paths',
                      leading: const Icon(Icons.drive_file_rename_outline),
                      onTap: () async {
                        Navigator.pop(sheetCtx);
                        final String? next = await showPromptDialog(
                          context: context,
                          title: 'Album display name',
                          hint: 'Album name',
                          initialValue: album.displayName,
                        );
                        if (next == null || next.trim().isEmpty) return;
                        await dao.upsertAlbumMeta(
                          AlbumMetaCompanion(
                            albumId: Value<String>(album.path.id),
                            name: Value<String>(next.trim()),
                            coverAssetId: Value<String?>(current?.coverAssetId),
                            pinned: Value<bool>(current?.pinned ?? false),
                            hidden: Value<bool>(current?.hidden ?? false),
                          ),
                        );
                        _load();
                      },
                    ),
                    LumaListRow(
                      title: 'Choose cover photo',
                      leading: const Icon(Icons.image_outlined),
                      onTap: () async {
                        Navigator.pop(sheetCtx);
                        await _pickAlbumCover(album, current);
                      },
                    ),
                    LumaListRow(
                      title: album.hidden
                          ? 'Show album in gallery'
                          : 'Hide album from gallery',
                      leading: Icon(
                        album.hidden
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                      onTap: () async {
                        Navigator.pop(sheetCtx);
                        if (album.hidden) {
                          settingsCtrl.unhideAlbum(album.path.id);
                        } else {
                          settingsCtrl.hideAlbum(album.path.id);
                        }
                        await dao.upsertAlbumMeta(
                          AlbumMetaCompanion(
                            albumId: Value<String>(album.path.id),
                            name: Value<String>(current?.name ?? ''),
                            coverAssetId: Value<String?>(current?.coverAssetId),
                            pinned: Value<bool>(current?.pinned ?? false),
                            hidden: Value<bool>(!album.hidden),
                          ),
                        );
                        _load();
                      },
                    ),
                    LumaListRow(
                      title: 'Delete folder contents',
                      subtitle:
                          'Moves all media inside this physical folder to Recently Deleted',
                      danger: true,
                      divider: false,
                      leading: Icon(
                        Icons.delete_outline_rounded,
                        color: context.lumaColors.danger,
                      ),
                      onTap: () async {
                        Navigator.pop(sheetCtx);
                        final bool ok = await showLumaConfirm(
                          context: context,
                          title: 'Delete "${album.displayName}"?',
                          message:
                              'This is a physical device folder on MediaStore. '
                              'Deleting it moves all ${album.count} item(s) inside it to Recently Deleted. '
                              'Android will prompt for confirmation.',
                          confirmLabel: 'Move to Trash',
                          destructive: true,
                        );
                        if (!ok || !mounted) return;
                        final List<AssetEntity> items = await album.path
                            .getAssetListPaged(page: 0, size: album.count);
                        await ref.read(mediaActionsProvider).trashAssets(items);
                        ref.read(mediaRepositoryProvider).clearCache();
                        _load();
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _pickAlbumCover(
    _AlbumSummary album,
    AlbumMetaData? current,
  ) async {
    final List<AssetEntity> candidates =
        await album.path.getAssetListPaged(page: 0, size: 30);
    if (!mounted || candidates.isEmpty) return;
    await showLumaSheet<void>(
      context: context,
      builder: (BuildContext ctx) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const SheetHeader(
              title: 'Select album cover',
              icon: Icons.photo_library_outlined,
            ),
            SizedBox(
              height: 320,
              child: GridView.builder(
                padding: const EdgeInsets.all(12),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 6,
                  crossAxisSpacing: 6,
                ),
                itemCount: candidates.length,
                itemBuilder: (BuildContext context, int i) {
                  final AssetEntity asset = candidates[i];
                  return GestureDetector(
                    onTap: () async {
                      Navigator.pop(ctx);
                      await ref.read(daoProvider).upsertAlbumMeta(
                            AlbumMetaCompanion(
                              albumId: Value<String>(album.path.id),
                              name: Value<String>(current?.name ?? ''),
                              coverAssetId: Value<String?>(asset.id),
                              pinned: Value<bool>(current?.pinned ?? false),
                              hidden: Value<bool>(current?.hidden ?? false),
                            ),
                          );
                      _load();
                    },
                    child: _CoverThumb(asset: asset, radius: 12),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _createAlbumFlow() async {
    final String? name = await showPromptDialog(
      context: context,
      title: 'Create virtual collection',
      hint: 'Collection name (e.g. Summer 2026)',
      confirmLabel: 'Create',
    );
    if (name == null || name.trim().isEmpty || !mounted) return;
    try {
      final Collection col =
          await ref.read(mediaActionsProvider).createCollection(name);
      if (!mounted) return;
      context.push(
        '/collection',
        extra: UserCollectionArgs(collectionId: col.id, title: col.name),
      );
    } catch (e) {
      if (mounted) showLumaSnack(context, '$e', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final MediaAccess access = ref.watch(mediaAccessProvider);
    final int rev = ref.watch(libraryRevisionProvider);
    final List<Collection> virtualCols =
        ref.watch(collectionsProvider).valueOrNull ?? const <Collection>[];
    final Map<String, int> colCounts =
        ref.watch(collectionCountsProvider).valueOrNull ?? const <String, int>{};

    if ((access == MediaAccess.authorized || access == MediaAccess.limited) &&
        (_lastRev != rev || _lastAccess != access)) {
      _lastRev = rev;
      _lastAccess = access;
      Future<void>.microtask(_load);
    }

    final List<_AlbumSummary> visible = _albums
        .where((_AlbumSummary a) => _showHidden || !a.hidden)
        .toList(growable: false);
    final LumaColors luma = context.lumaColors;

    return PermissionGate(
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        slivers: <Widget>[
          SliverAppBar(
            floating: true,
            snap: true,
            backgroundColor: luma.background.withValues(alpha: 0.88),
            title: Text(
              'Albums',
              style: Theme.of(context)
                  .textTheme
                  .headlineMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            actions: <Widget>[
              IconButton(
                tooltip: 'New virtual collection',
                onPressed: _createAlbumFlow,
                icon: const Icon(Icons.add_rounded),
              ),
              IconButton(
                tooltip: _gridMode ? 'List view' : 'Grid view',
                onPressed: () => setState(() => _gridMode = !_gridMode),
                icon: Icon(
                  _gridMode
                      ? Icons.view_list_rounded
                      : Icons.grid_view_rounded,
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (String value) {
                  setState(() {
                    switch (value) {
                      case 'sort_recent':
                        _sort = _AlbumSort.recent;
                        _applySort(_albums);
                      case 'sort_name':
                        _sort = _AlbumSort.name;
                        _applySort(_albums);
                      case 'sort_count':
                        _sort = _AlbumSort.count;
                        _applySort(_albums);
                      case 'hidden':
                        _showHidden = !_showHidden;
                    }
                  });
                },
                itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                  const PopupMenuItem<String>(
                    value: 'sort_recent',
                    child: Text('Sort by recent'),
                  ),
                  const PopupMenuItem<String>(
                    value: 'sort_name',
                    child: Text('Sort by name'),
                  ),
                  const PopupMenuItem<String>(
                    value: 'sort_count',
                    child: Text('Sort by item count'),
                  ),
                  PopupMenuItem<String>(
                    value: 'hidden',
                    child: Text(
                      _showHidden ? 'Hide hidden albums' : 'Show hidden albums',
                    ),
                  ),
                ],
              ),
            ],
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  GlassPillButton(
                    label: 'Favorites',
                    icon: Icons.favorite_rounded,
                    compact: true,
                    onPressed: () => context.push(
                      '/smart',
                      extra: const SmartCollectionArgs(
                        kind: SmartCollectionKind.favorites,
                        title: 'Favorites',
                      ),
                    ),
                  ),
                  GlassPillButton(
                    label: 'Recently deleted',
                    icon: Icons.delete_outline_rounded,
                    compact: true,
                    onPressed: () => context.push('/trash'),
                  ),
                ],
              ),
            ),
          ),
          if (virtualCols.isNotEmpty) ...<Widget>[
            const SliverToBoxAdapter(
              child: LumaSectionTitle('Virtual collections'),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 82,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  itemCount: virtualCols.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (BuildContext context, int i) {
                    final Collection col = virtualCols[i];
                    final int count = colCounts[col.id] ?? 0;
                    return GestureDetector(
                      onTap: () => context.push(
                        '/collection',
                        extra: UserCollectionArgs(
                          collectionId: col.id,
                          title: col.name,
                        ),
                      ),
                      child: LumaCard(
                        radius: 18,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            Text(
                              col.name,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Virtual · $count items',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
          const SliverToBoxAdapter(
            child: LumaSectionTitle('Device folders (MediaStore)'),
          ),
          if (_loading)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null)
            SliverFillRemaining(
              hasScrollBody: false,
              child: LumaErrorState(
                message: '$_error',
                onRetry: _load,
              ),
            )
          else if (visible.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: LumaEmptyState(
                icon: Icons.photo_album_outlined,
                title: 'No device albums found',
                message:
                    'Folders with photos or videos on your device will appear here.',
              ),
            )
          else if (_gridMode)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 108),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 14,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.80,
                ),
                delegate: SliverChildBuilderDelegate(
                  (BuildContext context, int i) {
                    final _AlbumSummary album = visible[i];
                    return GestureDetector(
                      onTap: () => context.push(
                        '/album',
                        extra: AlbumDetailArgs(
                          albumId: album.path.id,
                          title: album.displayName,
                        ),
                      ),
                      onLongPress: () => _showAlbumActions(album),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Expanded(
                            child: Stack(
                              fit: StackFit.expand,
                              children: <Widget>[
                                _CoverThumb(
                                  asset: album.coverAsset,
                                  radius: 20,
                                ),
                                if (album.pinned)
                                  Positioned(
                                    top: 8,
                                    left: 8,
                                    child: Container(
                                      padding: const EdgeInsets.all(5),
                                      decoration: BoxDecoration(
                                        color: Colors.black
                                            .withValues(alpha: 0.55),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.push_pin_rounded,
                                        color: Colors.white,
                                        size: 13,
                                      ),
                                    ),
                                  ),
                                if (album.hidden)
                                  Positioned(
                                    top: 8,
                                    right: 8,
                                    child: Container(
                                      padding: const EdgeInsets.all(5),
                                      decoration: BoxDecoration(
                                        color: Colors.black
                                            .withValues(alpha: 0.55),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.visibility_off_rounded,
                                        color: Colors.white,
                                        size: 13,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: Text(
                                  album.displayName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w600),
                                ),
                              ),
                              IconButton(
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(
                                  minWidth: 28,
                                  minHeight: 28,
                                ),
                                iconSize: 18,
                                onPressed: () => _showAlbumActions(album),
                                icon: const Icon(Icons.more_vert_rounded),
                              ),
                            ],
                          ),
                          Text(
                            '${album.count} · ${formatBytes(album.sizeBytes)}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    );
                  },
                  childCount: visible.length,
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 108),
              sliver: SliverList.builder(
                itemCount: visible.length,
                itemBuilder: (BuildContext context, int i) {
                  final _AlbumSummary album = visible[i];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: LumaCard(
                      radius: 18,
                      child: ListTile(
                        leading: SizedBox(
                          width: 54,
                          height: 54,
                          child: _CoverThumb(
                            asset: album.coverAsset,
                            radius: 12,
                          ),
                        ),
                        title: Text(album.displayName),
                        subtitle: Text(
                          'Device folder · ${album.count} items · ${formatBytes(album.sizeBytes)}',
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.more_vert_rounded),
                          onPressed: () => _showAlbumActions(album),
                        ),
                        onTap: () => context.push(
                          '/album',
                          extra: AlbumDetailArgs(
                            albumId: album.path.id,
                            title: album.displayName,
                          ),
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
  }
}

class _CoverThumb extends ConsumerStatefulWidget {
  const _CoverThumb({required this.asset, required this.radius});
  final AssetEntity? asset;
  final double radius;

  @override
  ConsumerState<_CoverThumb> createState() => _CoverThumbState();
}

class _CoverThumbState extends ConsumerState<_CoverThumb> {
  Uint8List? _bytes;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(_CoverThumb oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.asset?.id != widget.asset?.id) _load();
  }

  Future<void> _load() async {
    final AssetEntity? a = widget.asset;
    if (a == null) {
      if (mounted) setState(() => _bytes = null);
      return;
    }
    final Uint8List? data =
        await ref.read(thumbnailCacheProvider).load(a, size: 320);
    if (mounted) setState(() => _bytes = data);
  }

  @override
  Widget build(BuildContext context) {
    final LumaColors luma = context.lumaColors;
    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.radius),
      child: _bytes != null
          ? Image.memory(_bytes!, fit: BoxFit.cover, gaplessPlayback: true)
          : ColoredBox(
              color: luma.surfaceElevated,
              child: Center(
                child: Icon(
                  Icons.photo_library_outlined,
                  color: luma.textSecondary,
                ),
              ),
            ),
    );
  }
}
