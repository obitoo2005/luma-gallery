import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photo_manager/photo_manager.dart';

import '../../core/utils/formatters.dart';
import '../../data/db/app_database.dart';
import '../../design_system/components/glass_controls.dart';
import '../../design_system/glass/glass_shader.dart';
import '../../design_system/glass/liquid_glass.dart';
import '../../design_system/theme/luma_colors.dart';
import '../../services/library/library_providers.dart';
import '../../services/media/media_actions.dart';
import '../../services/media/media_actions_service.dart';
import '../../services/rust/rust_engine.dart';
import '../../services/trash/trash_service.dart';
import '../../services/vault/vault_service.dart';

/// Floating Liquid Glass selection toolbar shown when one or more items are
/// selected in any media grid.
class SelectionBar extends ConsumerWidget {
  const SelectionBar({
    super.key,
    required this.selectedCount,
    required this.totalCount,
    required this.onClear,
    required this.onSelectAll,
    required this.onShare,
    required this.onFavorite,
    required this.onTrash,
    required this.onMore,
  });

  final int selectedCount;
  final int totalCount;
  final VoidCallback onClear;
  final VoidCallback onSelectAll;
  final VoidCallback onShare;
  final VoidCallback onFavorite;
  final VoidCallback onTrash;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final double bottom = MediaQuery.viewPaddingOf(context).bottom;
    final LumaColors luma = context.lumaColors;
    return Padding(
      padding: EdgeInsets.fromLTRB(14, 0, 14, bottom > 0 ? bottom + 8 : 14),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: LiquidGlass(
          borderRadius: 30,
          blur: 24,
          thickness: 16,
          refraction: 0.6,
          interactive: true,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            children: <Widget>[
              IconButton(
                tooltip: 'Cancel selection',
                onPressed: onClear,
                icon: const Icon(Icons.close_rounded),
              ),
              Expanded(
                child: GestureDetector(
                  onTap: onSelectAll,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        '$selectedCount selected',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      Text(
                        selectedCount < totalCount
                            ? 'Tap to select all'
                            : 'All selected',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: luma.accent,
                            ),
                      ),
                    ],
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Share',
                onPressed: onShare,
                icon: const Icon(Icons.ios_share_rounded),
              ),
              IconButton(
                tooltip: 'Favorite',
                onPressed: onFavorite,
                icon: const Icon(Icons.favorite_border_rounded),
              ),
              IconButton(
                tooltip: 'Delete',
                onPressed: onTrash,
                icon: Icon(Icons.delete_outline_rounded, color: luma.danger),
              ),
              IconButton(
                tooltip: 'More batch actions',
                onPressed: onMore,
                icon: const Icon(Icons.more_horiz_rounded),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Runs a cancellable batch loop over [assets] with a live Liquid Glass progress
/// dialog and reports partial successes cleanly.
Future<void> runBatchProgress<T>({
  required BuildContext context,
  required String title,
  required List<T> items,
  required Future<String?> Function(T item) processItem,
  String Function(int succeeded, int failed)? summaryBuilder,
}) async {
  bool cancelled = false;
  int done = 0;
  int succeeded = 0;
  final List<String> errors = <String>[];
  final ValueNotifier<int> progress = ValueNotifier<int>(0);

  showLumaDialog<void>(
    context: context,
    dismissible: false,
    builder: (BuildContext dialogContext) {
      return ValueListenableBuilder<int>(
        valueListenable: progress,
        builder: (BuildContext context, int value, Widget? _) {
          final double frac = items.isEmpty ? 1 : value / items.length;
          return GlassDialog(
            title: title,
            icon: Icons.auto_awesome_motion_rounded,
            actions: <Widget>[
              TextButton(
                onPressed: () {
                  cancelled = true;
                  Navigator.of(dialogContext).pop();
                },
                child: const Text('Cancel'),
              ),
            ],
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                LinearProgressIndicator(value: frac.clamp(0.0, 1.0)),
                const SizedBox(height: 12),
                Text(
                  '$value of ${items.length} processed',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          );
        },
      );
    },
  );

  try {
    for (final T item in items) {
      if (cancelled) break;
      try {
        final String? err = await processItem(item);
        if (err == null) {
          succeeded++;
        } else {
          errors.add(err);
        }
      } catch (e) {
        errors.add('$e');
      }
      done++;
      progress.value = done;
    }
  } finally {
    progress.dispose();
    if (!cancelled && context.mounted) {
      Navigator.of(context, rootNavigator: true).maybePop();
    }
  }

  if (!context.mounted) return;
  final String summary = summaryBuilder?.call(succeeded, errors.length) ??
      (cancelled
          ? 'Cancelled after $succeeded completed.'
          : errors.isEmpty
              ? '$succeeded ${succeeded == 1 ? 'item' : 'items'} updated.'
              : '$succeeded succeeded, ${errors.length} failed.');
  showLumaSnack(
    context,
    errors.isNotEmpty ? '$summary (${errors.first})' : summary,
    error: errors.isNotEmpty && succeeded == 0,
  );
}

/// Opens the full batch operations sheet for [assets].
Future<void> showBatchOperationsSheet({
  required BuildContext context,
  required WidgetRef ref,
  required List<AssetEntity> assets,
  VoidCallback? onCompleted,
}) async {
  if (assets.isEmpty) return;
  await showLumaSheet<void>(
    context: context,
    builder: (BuildContext sheetContext) {
      final int imageCount =
          assets.where((AssetEntity a) => a.type == AssetType.image).length;
      return SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            SheetHeader(
              title: 'Batch operations',
              subtitle: '${assets.length} selected',
              icon: Icons.layers_outlined,
            ),
            LumaCard(
              margin: const EdgeInsets.symmetric(horizontal: 12),
              child: Column(
                children: <Widget>[
                  LumaListRow(
                    title: 'Share',
                    leading: const Icon(Icons.ios_share_rounded),
                    onTap: () async {
                      Navigator.pop(sheetContext);
                      await _shareBatch(context, ref, assets);
                    },
                  ),
                  LumaListRow(
                    title: 'Add to favorites',
                    leading: const Icon(Icons.favorite_outline_rounded),
                    onTap: () async {
                      Navigator.pop(sheetContext);
                      await _favoriteBatch(context, ref, assets, true);
                      onCompleted?.call();
                    },
                  ),
                  LumaListRow(
                    title: 'Add tags',
                    leading: const Icon(Icons.label_outline_rounded),
                    onTap: () async {
                      Navigator.pop(sheetContext);
                      await showBatchTagDialog(context, ref, assets);
                      onCompleted?.call();
                    },
                  ),
                  LumaListRow(
                    title: 'Add to collection',
                    leading: const Icon(Icons.collections_bookmark_outlined),
                    onTap: () async {
                      Navigator.pop(sheetContext);
                      await showAddToCollectionSheet(context, ref, assets);
                      onCompleted?.call();
                    },
                  ),
                  LumaListRow(
                    title: 'Move to album',
                    leading: const Icon(Icons.drive_file_move_outlined),
                    onTap: () async {
                      Navigator.pop(sheetContext);
                      await showAlbumTransferSheet(
                        context: context,
                        ref: ref,
                        assets: assets,
                        move: true,
                      );
                      onCompleted?.call();
                    },
                  ),
                  LumaListRow(
                    title: 'Copy to album',
                    leading: const Icon(Icons.copy_all_outlined),
                    onTap: () async {
                      Navigator.pop(sheetContext);
                      await showAlbumTransferSheet(
                        context: context,
                        ref: ref,
                        assets: assets,
                        move: false,
                      );
                      onCompleted?.call();
                    },
                  ),
                  if (assets.length == 1)
                    LumaListRow(
                      title: 'Rename copy',
                      subtitle: 'Saves a renamed copy in your gallery',
                      leading: const Icon(Icons.drive_file_rename_outline),
                      onTap: () async {
                        Navigator.pop(sheetContext);
                        await showRenameAssetDialog(context, ref, assets.first);
                        onCompleted?.call();
                      },
                    ),
                  if (imageCount > 0) ...<Widget>[
                    LumaListRow(
                      title: 'Compress, resize or convert',
                      subtitle: 'Batch process with the Rust engine',
                      leading: const Icon(Icons.compress_rounded),
                      onTap: () async {
                        Navigator.pop(sheetContext);
                        await showBatchProcessSheet(
                          context: context,
                          ref: ref,
                          assets: assets,
                        );
                        onCompleted?.call();
                      },
                    ),
                    LumaListRow(
                      title: 'Remove EXIF metadata',
                      subtitle: 'Creates privacy-clean copies without EXIF/GPS',
                      leading: const Icon(Icons.privacy_tip_outlined),
                      onTap: () async {
                        Navigator.pop(sheetContext);
                        await _stripMetadataBatch(context, ref, assets);
                        onCompleted?.call();
                      },
                    ),
                  ],
                  LumaListRow(
                    title: 'Move to Private Vault',
                    leading: const Icon(Icons.lock_outline_rounded),
                    onTap: () async {
                      Navigator.pop(sheetContext);
                      await importToVaultFlow(context, ref, assets);
                      onCompleted?.call();
                    },
                  ),
                  LumaListRow(
                    title: 'Move to Trash',
                    danger: true,
                    divider: false,
                    leading: Icon(
                      Icons.delete_outline_rounded,
                      color: context.lumaColors.danger,
                    ),
                    onTap: () async {
                      Navigator.pop(sheetContext);
                      await trashAssetsFlow(context, ref, assets);
                      onCompleted?.call();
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

Future<void> _shareBatch(
  BuildContext context,
  WidgetRef ref,
  List<AssetEntity> assets,
) async {
  try {
    await ref.read(mediaActionsProvider).share(assets);
  } catch (e) {
    if (context.mounted) showLumaSnack(context, '$e', error: true);
  }
}

Future<void> _favoriteBatch(
  BuildContext context,
  WidgetRef ref,
  List<AssetEntity> assets,
  bool value,
) async {
  final MediaActions actions = ref.read(mediaActionsProvider);
  await runBatchProgress<AssetEntity>(
    context: context,
    title: value ? 'Adding to favorites' : 'Updating favorites',
    items: assets,
    processItem: (AssetEntity asset) async {
      await actions.setFavorite(asset, value);
      return null;
    },
  );
}

Future<bool> trashAssetsFlow(
  BuildContext context,
  WidgetRef ref,
  List<AssetEntity> assets,
) async {
  final bool confirmed = await showLumaConfirm(
    context: context,
    title: assets.length == 1
        ? 'Move item to Trash?'
        : 'Move ${assets.length} items to Trash?',
    message:
        'Items are backed up to Recently Deleted before removal from MediaStore. '
        'Android may ask you to confirm removal.',
    confirmLabel: 'Move to Trash',
    destructive: true,
    icon: Icons.delete_outline_rounded,
  );
  if (!confirmed || !context.mounted) return false;
  final MediaActions actions = ref.read(mediaActionsProvider);
  final TrashMoveResult res = await actions.trashAssets(assets);
  if (!context.mounted) return res.entries.isNotEmpty;
  if (res.failures.isEmpty) {
    showLumaSnack(
      context,
      res.entries.length == 1
          ? 'Moved to Recently Deleted.'
          : '${res.entries.length} items moved to Recently Deleted.',
    );
  } else {
    showLumaSnack(
      context,
      '${res.entries.length} moved, ${res.failures.length} could not be removed.',
      error: res.entries.isEmpty,
    );
  }
  return res.entries.isNotEmpty;
}

Future<void> showBatchTagDialog(
  BuildContext context,
  WidgetRef ref,
  List<AssetEntity> assets,
) async {
  final TextEditingController ctrl = TextEditingController();
  final Set<String> existing = await ref.read(mediaActionsProvider).allTags();
  if (!context.mounted) return;
  final String? tag = await showLumaDialog<String>(
    context: context,
    builder: (BuildContext ctx) {
      return GlassDialog(
        title: 'Add tag',
        icon: Icons.label_outline_rounded,
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Apply'),
          ),
        ],
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            TextField(
              controller: ctrl,
              autofocus: true,
              decoration: const InputDecoration(
                hintText: 'e.g. Travel, Family, Receipts',
              ),
              onSubmitted: (String v) => Navigator.pop(ctx, v.trim()),
            ),
            if (existing.isNotEmpty) ...<Widget>[
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: existing.take(12).map((String t) {
                  return GlassPillButton(
                    label: t,
                    compact: true,
                    onPressed: () => Navigator.pop(ctx, t),
                  );
                }).toList(growable: false),
              ),
            ],
          ],
        ),
      );
    },
  );
  ctrl.dispose();
  if (tag == null || tag.isEmpty || !context.mounted) return;
  final MediaActions actions = ref.read(mediaActionsProvider);
  await runBatchProgress<AssetEntity>(
    context: context,
    title: 'Tagging items',
    items: assets,
    processItem: (AssetEntity asset) async {
      await actions.addTag(asset.id, tag);
      return null;
    },
  );
}

Future<void> showAddToCollectionSheet(
  BuildContext context,
  WidgetRef ref,
  List<AssetEntity> assets,
) async {
  final MediaActions actions = ref.read(mediaActionsProvider);
  final List<Collection> cols = await actions.collections();
  if (!context.mounted) return;
  await showLumaSheet<void>(
    context: context,
    builder: (BuildContext sheetContext) {
      return SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            SheetHeader(
              title: 'Add to collection',
              subtitle: '${assets.length} selected',
              icon: Icons.collections_bookmark_outlined,
              trailing: TextButton.icon(
                onPressed: () async {
                  Navigator.pop(sheetContext);
                  final String? name = await showPromptDialog(
                    context: context,
                    title: 'New collection',
                    hint: 'Collection name',
                    confirmLabel: 'Create',
                  );
                  if (name == null || name.trim().isEmpty) return;
                  try {
                    final Collection created = await actions.createCollection(
                      name,
                      assetIds: assets.map((AssetEntity a) => a.id),
                    );
                    if (context.mounted) {
                      showLumaSnack(context, 'Added to "${created.name}".');
                    }
                  } catch (e) {
                    if (context.mounted) {
                      showLumaSnack(context, '$e', error: true);
                    }
                  }
                },
                icon: const Icon(Icons.add_rounded),
                label: const Text('New'),
              ),
            ),
            if (cols.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text('No collections yet. Tap New to create one.'),
              )
            else
              LumaCard(
                margin: const EdgeInsets.symmetric(horizontal: 12),
                child: Column(
                  children: cols.map((Collection col) {
                    return LumaListRow(
                      title: col.name,
                      leading: const Icon(Icons.folder_special_outlined),
                      onTap: () async {
                        Navigator.pop(sheetContext);
                        await actions.addToCollection(
                          col.id,
                          assets.map((AssetEntity a) => a.id),
                        );
                        if (context.mounted) {
                          showLumaSnack(
                            context,
                            'Added ${assets.length} to "${col.name}".',
                          );
                        }
                      },
                    );
                  }).toList(growable: false),
                ),
              ),
          ],
        ),
      );
    },
  );
}

Future<void> showAlbumTransferSheet({
  required BuildContext context,
  required WidgetRef ref,
  required List<AssetEntity> assets,
  required bool move,
}) async {
  final List<AssetPathEntity> paths =
      await ref.read(mediaRepositoryProvider).albumPaths();
  if (!context.mounted) return;
  await showLumaSheet<void>(
    context: context,
    builder: (BuildContext sheetContext) {
      return SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            SheetHeader(
              title: move ? 'Move to album' : 'Copy to album',
              subtitle: '${assets.length} selected',
              icon: move
                  ? Icons.drive_file_move_outlined
                  : Icons.copy_all_outlined,
              trailing: TextButton.icon(
                onPressed: () async {
                  Navigator.pop(sheetContext);
                  final String? folderName = await showPromptDialog(
                    context: context,
                    title: 'New album folder',
                    hint: 'e.g. Trips',
                    confirmLabel: move ? 'Move here' : 'Copy here',
                  );
                  if (folderName == null ||
                      folderName.trim().isEmpty ||
                      !context.mounted) {
                    return;
                  }
                  final String clean = sanitizeFileName(folderName.trim());
                  await _transferToRelativePath(
                    context: context,
                    ref: ref,
                    assets: assets,
                    targetRelativePath: 'Pictures/$clean',
                    move: move,
                  );
                },
                icon: const Icon(Icons.create_new_folder_outlined),
                label: const Text('New'),
              ),
            ),
            if (paths.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text('No device albums found.'),
              )
            else
              LumaCard(
                margin: const EdgeInsets.symmetric(horizontal: 12),
                child: Column(
                  children: paths.map((AssetPathEntity path) {
                    return LumaListRow(
                      title: path.name,
                      leading: const Icon(Icons.photo_album_outlined),
                      onTap: () async {
                        Navigator.pop(sheetContext);
                        await _transferToPathEntity(
                          context: context,
                          ref: ref,
                          assets: assets,
                          target: path,
                          move: move,
                        );
                      },
                    );
                  }).toList(growable: false),
                ),
              ),
          ],
        ),
      );
    },
  );
}

Future<void> _transferToRelativePath({
  required BuildContext context,
  required WidgetRef ref,
  required List<AssetEntity> assets,
  required String targetRelativePath,
  required bool move,
}) async {
  if (move && DeviceProfile.current.sdkInt >= 30) {
    try {
      final bool ok = await PhotoManager.editor.android.moveAssetsToPath(
        entities: assets,
        targetPath: targetRelativePath,
      );
      ref.read(mediaRepositoryProvider).clearCache();
      ref.read(libraryRevisionProvider.notifier).state++;
      if (context.mounted) {
        showLumaSnack(
          context,
          ok ? 'Moved to $targetRelativePath.' : 'Move cancelled or failed.',
          error: !ok,
        );
      }
      return;
    } catch (e) {
      if (context.mounted) showLumaSnack(context, '$e', error: true);
      return;
    }
  }
  await runBatchProgress<AssetEntity>(
    context: context,
    title: move ? 'Moving media' : 'Copying media',
    items: assets,
    processItem: (AssetEntity asset) async {
      final File? file = await safeAssetFile(asset, origin: true);
      if (file == null) return 'File unavailable';
      final String name = assetDisplayName(asset);
      if (asset.type == AssetType.video) {
        await PhotoManager.editor.saveVideo(
          file,
          title: name,
          relativePath: targetRelativePath,
        );
      } else {
        await PhotoManager.editor.saveImageWithPath(
          file.path,
          title: name,
          relativePath: targetRelativePath,
        );
      }
      if (move) {
        await PhotoManager.editor.deleteWithIds(<String>[asset.id]);
      }
      return null;
    },
  );
  ref.read(mediaRepositoryProvider).clearCache();
  ref.read(libraryRevisionProvider.notifier).state++;
}

Future<void> _transferToPathEntity({
  required BuildContext context,
  required WidgetRef ref,
  required List<AssetEntity> assets,
  required AssetPathEntity target,
  required bool move,
}) async {
  await runBatchProgress<AssetEntity>(
    context: context,
    title: move ? 'Moving to ${target.name}' : 'Copying to ${target.name}',
    items: assets,
    processItem: (AssetEntity asset) async {
      if (move) {
        final bool ok = await PhotoManager.editor.android.moveAssetToAnother(
          entity: asset,
          target: target,
        );
        return ok ? null : 'Could not move ${assetDisplayName(asset)}';
      } else {
        final AssetEntity copied = await PhotoManager.editor.copyAssetToPath(
          asset: asset,
          pathEntity: target,
        );
        return copied.id.isNotEmpty
            ? null
            : 'Could not copy ${assetDisplayName(asset)}';
      }
    },
  );
  ref.read(mediaRepositoryProvider).clearCache();
  ref.read(libraryRevisionProvider.notifier).state++;
}

Future<void> showRenameAssetDialog(
  BuildContext context,
  WidgetRef ref,
  AssetEntity asset,
) async {
  final String current = assetDisplayName(asset);
  final String ext = fileExtension(current);
  final String initialStem = ext.isEmpty
      ? current
      : current.substring(0, current.length - ext.length - 1);
  final String? nextStem = await showPromptDialog(
    context: context,
    title: 'Save renamed copy',
    hint: 'File name',
    initialValue: initialStem,
    confirmLabel: 'Save copy',
  );
  if (nextStem == null || nextStem.trim().isEmpty || !context.mounted) return;
  final String safeStem = sanitizeFileName(nextStem.trim());
  final String targetName = ext.isEmpty ? safeStem : '$safeStem.$ext';
  final MediaActions actions = ref.read(mediaActionsProvider);
  try {
    final Uint8List? bytes = await safeAssetBytes(asset, origin: true);
    if (bytes == null || bytes.isEmpty) {
      throw StateError('Could not read original file bytes.');
    }
    final String mime = asset.mimeType ??
        (asset.type == AssetType.video ? 'video/mp4' : 'image/jpeg');
    final bool saved = await actions.saveBytes(
      bytes: bytes,
      name: targetName,
      mime: mime,
      isVideo: asset.type == AssetType.video,
    );
    if (context.mounted) {
      showLumaSnack(
        context,
        saved ? 'Saved "$targetName".' : 'Could not save "$targetName".',
        error: !saved,
      );
    }
  } catch (e) {
    if (context.mounted) showLumaSnack(context, '$e', error: true);
  }
}

Future<void> showBatchProcessSheet({
  required BuildContext context,
  required WidgetRef ref,
  required List<AssetEntity> assets,
}) async {
  final List<AssetEntity> images =
      assets.where((AssetEntity a) => a.type == AssetType.image).toList();
  if (images.isEmpty) {
    showLumaSnack(context, 'Select at least one photo to process.', error: true);
    return;
  }
  String format = 'jpeg';
  int quality = 82;
  int maxDim = 2048;
  bool preserveMeta = true;

  await showLumaSheet<void>(
    context: context,
    builder: (BuildContext sheetCtx) {
      return StatefulBuilder(
        builder: (BuildContext ctx, StateSetter setSheetState) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                SheetHeader(
                  title: 'Compress, resize & convert',
                  subtitle: '${images.length} photo(s) · Rust engine',
                  icon: Icons.compress_rounded,
                ),
                const SizedBox(height: 8),
                GlassSegmented<String>(
                  segments: const <String>['jpeg', 'webp', 'png'],
                  selected: format,
                  labelBuilder: (String f) => f.toUpperCase(),
                  onChanged: (String f) => setSheetState(() => format = f),
                ),
                const SizedBox(height: 14),
                if (format != 'png') ...<Widget>[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      const Text('Quality'),
                      Text('$quality%'),
                    ],
                  ),
                  Slider(
                    value: quality.toDouble(),
                    min: 40,
                    max: 100,
                    divisions: 12,
                    onChanged: (double v) =>
                        setSheetState(() => quality = v.round()),
                  ),
                ],
                const SizedBox(height: 6),
                const Text('Max resolution'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: <int>[0, 2048, 1600, 1080].map((int d) {
                    return GlassPillButton(
                      label: d == 0 ? 'Original' : '${d}px',
                      compact: true,
                      selected: maxDim == d,
                      onPressed: () => setSheetState(() => maxDim = d),
                    );
                  }).toList(growable: false),
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Preserve EXIF metadata'),
                  value: preserveMeta,
                  onChanged: (bool v) => setSheetState(() => preserveMeta = v),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () async {
                    Navigator.pop(sheetCtx);
                    final RustEngine engine = ref.read(rustEngineProvider);
                    final MediaActions actions = ref.read(mediaActionsProvider);
                    await runBatchProgress<AssetEntity>(
                      context: context,
                      title: 'Processing photos',
                      items: images,
                      processItem: (AssetEntity asset) async {
                        final File? file =
                            await safeAssetFile(asset, origin: true);
                        final Uint8List? bytes = file == null
                            ? await safeAssetBytes(asset, origin: true)
                            : null;
                        if (file == null && bytes == null) {
                          return 'Cannot read ${assetDisplayName(asset)}';
                        }
                        final ProcessedImage out = await engine.editImage(
                          inputPath: file?.path ?? '',
                          inputBytes: bytes,
                          format: format,
                          quality: quality,
                          maxDimension: maxDim,
                          preserveMetadata: preserveMeta,
                        );
                        final String name = ensureMediaName(
                          '${fileExtension(assetDisplayName(asset)).isEmpty ? assetDisplayName(asset) : assetDisplayName(asset).split('.').first}_luma',
                          out.mimeType,
                          preferredExtension: extensionForFormat(format),
                        );
                        final bool ok = await actions.saveBytes(
                          bytes: out.bytes,
                          name: name,
                          mime: out.mimeType,
                        );
                        return ok ? null : 'Could not save $name';
                      },
                    );
                  },
                  icon: const Icon(Icons.check_rounded),
                  label: Text('Export ${images.length} photo(s)'),
                ),
              ],
            ),
          );
        },
      );
    },
  );
}

Future<void> _stripMetadataBatch(
  BuildContext context,
  WidgetRef ref,
  List<AssetEntity> assets,
) async {
  final List<AssetEntity> images =
      assets.where((AssetEntity a) => a.type == AssetType.image).toList();
  final RustEngine engine = ref.read(rustEngineProvider);
  final MediaActions actions = ref.read(mediaActionsProvider);
  await runBatchProgress<AssetEntity>(
    context: context,
    title: 'Removing EXIF metadata',
    items: images,
    processItem: (AssetEntity asset) async {
      final File? file = await safeAssetFile(asset, origin: true);
      final Uint8List? bytes =
          file == null ? await safeAssetBytes(asset, origin: true) : null;
      if (file == null && bytes == null) {
        return 'Cannot read ${assetDisplayName(asset)}';
      }
      final String ext = fileExtension(assetDisplayName(asset));
      final String fmt = ext == 'png'
          ? 'png'
          : ext == 'webp'
              ? 'webp'
              : 'jpeg';
      final ProcessedImage out = await engine.editImage(
        inputPath: file?.path ?? '',
        inputBytes: bytes,
        format: fmt,
        quality: 96,
        preserveMetadata: false,
      );
      final String name = ensureMediaName(
        '${assetDisplayName(asset).split('.').first}_clean',
        out.mimeType,
        preferredExtension: extensionForFormat(fmt),
      );
      final bool ok = await actions.saveBytes(
        bytes: out.bytes,
        name: name,
        mime: out.mimeType,
      );
      return ok ? null : 'Could not save $name';
    },
  );
}

Future<void> importToVaultFlow(
  BuildContext context,
  WidgetRef ref,
  List<AssetEntity> assets,
) async {
  final VaultService vault = ref.read(vaultServiceProvider);
  if (!vault.configured) {
    showLumaSnack(
      context,
      'Set up your Private Vault PIN first under Collections or Settings.',
      error: true,
    );
    return;
  }
  if (!vault.unlocked) {
    final bool ok = await promptUnlockVaultDialog(context, vault);
    if (!ok || !context.mounted) return;
  }
  bool removeOriginals = true;
  final bool proceed = await showLumaDialog<bool>(
        context: context,
        builder: (BuildContext ctx) {
          return StatefulBuilder(
            builder: (BuildContext ctx, StateSetter setState) {
              return GlassDialog(
                title: 'Move to Private Vault?',
                icon: Icons.lock_outline_rounded,
                actions: <Widget>[
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: const Text('Cancel'),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: const Text('Encrypt & import'),
                  ),
                ],
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Files are encrypted with AES-256-GCM and verified before originals are touched.',
                      style: Theme.of(ctx).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 10),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Delete originals from gallery'),
                      value: removeOriginals,
                      onChanged: (bool? v) =>
                          setState(() => removeOriginals = v ?? true),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ) ??
      false;
  if (!proceed || !context.mounted) return;
  final VaultImportResult res = await vault.importAssets(
    assets,
    deleteOriginals: removeOriginals,
  );
  ref.read(libraryRevisionProvider.notifier).state++;
  if (!context.mounted) return;
  showLumaSnack(
    context,
    res.failures.isEmpty
        ? 'Encrypted ${res.imported} item(s) into Private Vault.'
        : 'Encrypted ${res.imported}; ${res.failures.first}',
    error: res.imported == 0 && res.failures.isNotEmpty,
  );
}

Future<bool> promptUnlockVaultDialog(
  BuildContext context,
  VaultService vault,
) async {
  final TextEditingController pinCtrl = TextEditingController();
  String? err;
  final bool? ok = await showLumaDialog<bool>(
    context: context,
    builder: (BuildContext ctx) {
      return StatefulBuilder(
        builder: (BuildContext ctx, StateSetter setState) {
          return GlassDialog(
            title: 'Unlock Private Vault',
            icon: Icons.lock_outline_rounded,
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () async {
                  try {
                    final bool valid = await vault.unlockWithPin(pinCtrl.text);
                    if (!ctx.mounted) return;
                    if (valid) {
                      Navigator.pop(ctx, true);
                    } else {
                      setState(() => err = 'Incorrect PIN.');
                    }
                  } catch (e) {
                    if (ctx.mounted) setState(() => err = '$e');
                  }
                },
                child: const Text('Unlock'),
              ),
            ],
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                TextField(
                  controller: pinCtrl,
                  autofocus: true,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  maxLength: 8,
                  decoration: InputDecoration(
                    labelText: 'Vault PIN',
                    errorText: err,
                  ),
                ),
              ],
            ),
          );
        },
      );
    },
  );
  pinCtrl.dispose();
  return ok == true;
}

Future<String?> showPromptDialog({
  required BuildContext context,
  required String title,
  required String hint,
  String initialValue = '',
  String confirmLabel = 'Save',
}) async {
  final TextEditingController ctrl = TextEditingController(text: initialValue);
  final String? value = await showLumaDialog<String>(
    context: context,
    builder: (BuildContext ctx) {
      return GlassDialog(
        title: title,
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text),
            child: Text(confirmLabel),
          ),
        ],
        child: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: InputDecoration(hintText: hint),
          onSubmitted: (String v) => Navigator.pop(ctx, v),
        ),
      );
    },
  );
  ctrl.dispose();
  return value;
}
