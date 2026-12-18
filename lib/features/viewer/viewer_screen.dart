import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photo_manager/photo_manager.dart';

import '../../app/route_args.dart';
import '../../core/utils/formatters.dart';
import '../../data/settings/settings_repository.dart';
import '../../design_system/components/glass_controls.dart';
import '../../design_system/components/luma_haptics.dart';
import '../../design_system/glass/liquid_glass.dart';
import '../../design_system/theme/luma_colors.dart';
import '../../services/library/library_providers.dart';
import '../../services/media/media_actions.dart';
import '../../services/media/media_actions_service.dart';
import '../../services/media/thumbnail_cache.dart';
import '../../services/rust/rust_engine.dart';
import '../shared/batch_actions_sheet.dart';

class ViewerScreen extends ConsumerStatefulWidget {
  const ViewerScreen({super.key, required this.args});
  final ViewerRouteArgs args;

  @override
  ConsumerState<ViewerScreen> createState() => _ViewerScreenState();
}

class _ViewerScreenState extends ConsumerState<ViewerScreen> {
  late final PageController _pageController;
  late List<AssetEntity> _assets;
  late int _index;
  bool _controlsVisible = true;
  bool _isZoomed = false;
  bool _slideshowActive = false;
  Timer? _slideshowTimer;
  double _dismissDy = 0;

  @override
  void initState() {
    super.initState();
    _assets = List<AssetEntity>.from(widget.args.assets);
    _index = widget.args.initialIndex.clamp(0, (_assets.length - 1).clamp(0, 999999));
    _pageController = PageController(initialPage: _index);
  }

  @override
  void dispose() {
    _slideshowTimer?.cancel();
    _pageController.dispose();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  AssetEntity get _current => _assets[_index];

  void _toggleControls() {
    setState(() => _controlsVisible = !_controlsVisible);
    if (_controlsVisible) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    } else {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    }
  }

  void _toggleSlideshow() {
    if (_slideshowActive) {
      _slideshowTimer?.cancel();
      setState(() => _slideshowActive = false);
      return;
    }
    final int seconds = ref.read(settingsProvider).slideshowSeconds;
    setState(() {
      _slideshowActive = true;
      _controlsVisible = false;
    });
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _slideshowTimer = Timer.periodic(Duration(seconds: seconds), (_) {
      if (!mounted || _assets.isEmpty) return;
      final int next = (_index + 1) % _assets.length;
      _pageController.animateToPage(
        next,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
      );
    });
  }

  Future<void> _showInfoSheet(AssetEntity asset) async {
    final MediaActions actions = ref.read(mediaActionsProvider);
    final Future<ExifData?> exifFuture = actions.exifFor(asset);
    final Future<int> sizeFuture = actions.fileSizeOf(asset);
    final Future<File?> fileFuture = safeAssetFile(asset, origin: true);
    final Future<List<String>> tagsFuture = actions.tagsFor(asset.id);
    final LatLng? latLng = await asset.latlngAsync();

    if (!mounted) return;
    await showLumaSheet<void>(
      context: context,
      builder: (BuildContext sheetCtx) {
        return FutureBuilder<List<Object?>>(
          future: Future.wait<Object?>(<Future<Object?>>[
            exifFuture,
            sizeFuture,
            fileFuture,
            tagsFuture,
          ]),
          builder: (BuildContext context, AsyncSnapshot<List<Object?>> snap) {
            final ExifData? exif = snap.data?[0] as ExifData?;
            final int size = (snap.data?[1] as int?) ?? 0;
            final File? file = snap.data?[2] as File?;
            final List<String> tags =
                (snap.data?[3] as List<String>?) ?? const <String>[];

            final String name = assetDisplayName(asset);
            final String resolution =
                '${asset.width} × ${asset.height}';
            final String format =
                (asset.mimeType ?? fileExtension(name).toUpperCase());
            final String gps = (latLng != null &&
                    (latLng.latitude != 0 || latLng.longitude != 0))
                ? '${latLng.latitude.toStringAsFixed(5)}, ${latLng.longitude.toStringAsFixed(5)}'
                : (exif != null && exif.hasGps)
                    ? '${exif.gpsLatitude.toStringAsFixed(5)}, ${exif.gpsLongitude.toStringAsFixed(5)}'
                    : 'Not available';

            final List<MapEntry<String, String>> rows = <MapEntry<String, String>>[
              MapEntry<String, String>('Filename', name),
              MapEntry<String, String>(
                'File size',
                size > 0 ? formatBytes(size) : 'Unavailable',
              ),
              MapEntry<String, String>('Resolution', resolution),
              MapEntry<String, String>('Format', format),
              MapEntry<String, String>(
                'Date taken',
                exif != null && exif.dateTimeOriginal.isNotEmpty
                    ? exif.dateTimeOriginal
                    : formatDateTime(asset.createDateTime),
              ),
              MapEntry<String, String>(
                'Date modified',
                formatDateTime(asset.modifiedDateTime),
              ),
              if (exif != null && exif.make.isNotEmpty)
                MapEntry<String, String>('Manufacturer', exif.make),
              if (exif != null && exif.model.isNotEmpty)
                MapEntry<String, String>('Camera model', exif.model),
              if (exif != null && exif.lensModel.isNotEmpty)
                MapEntry<String, String>('Lens', exif.lensModel),
              if (exif != null && exif.iso > 0)
                MapEntry<String, String>('ISO', '${exif.iso}'),
              if (exif != null && exif.exposureTime > 0)
                MapEntry<String, String>(
                  'Shutter speed',
                  formatExposure(exif.exposureTime),
                ),
              if (exif != null && exif.fNumber > 0)
                MapEntry<String, String>(
                  'Aperture',
                  formatAperture(exif.fNumber),
                ),
              if (exif != null && exif.focalLength > 0)
                MapEntry<String, String>(
                  'Focal length',
                  formatFocalLength(exif.focalLength),
                ),
              MapEntry<String, String>('GPS coordinates', gps),
              MapEntry<String, String>(
                'Storage location',
                file?.path ?? asset.relativePath ?? 'MediaStore URI (${asset.id})',
              ),
              if (tags.isNotEmpty)
                MapEntry<String, String>('Tags', tags.join(', ')),
            ];

            final String allText = rows
                .map((MapEntry<String, String> e) => '${e.key}: ${e.value}')
                .join('\n');

            return SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  SheetHeader(
                    title: 'Media info',
                    subtitle: snap.connectionState == ConnectionState.waiting
                        ? 'Reading EXIF metadata…'
                        : 'Tap any row to copy',
                    icon: Icons.info_outline_rounded,
                    trailing: TextButton.icon(
                      onPressed: () =>
                          copyWithToast(context, allText, label: 'All metadata copied'),
                      icon: const Icon(Icons.copy_all_rounded, size: 18),
                      label: const Text('Copy all'),
                    ),
                  ),
                  LumaCard(
                    margin: const EdgeInsets.symmetric(horizontal: 12),
                    child: Column(
                      children: List<Widget>.generate(rows.length, (int i) {
                        final MapEntry<String, String> row = rows[i];
                        return LumaListRow(
                          title: row.key,
                          subtitle: row.value,
                          divider: i < rows.length - 1,
                          trailing: const Icon(Icons.copy_rounded, size: 16),
                          onTap: () => copyWithToast(
                            context,
                            row.value,
                            label: '${row.key} copied',
                          ),
                        );
                      }),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _showMoreMenu(AssetEntity asset) async {
    final MediaActions actions = ref.read(mediaActionsProvider);
    await showLumaSheet<void>(
      context: context,
      builder: (BuildContext sheetCtx) {
        return SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              SheetHeader(
                title: assetDisplayName(asset),
                icon: Icons.tune_rounded,
              ),
              LumaCard(
                margin: const EdgeInsets.symmetric(horizontal: 12),
                child: Column(
                  children: <Widget>[
                    LumaListRow(
                      title: _slideshowActive ? 'Stop slideshow' : 'Start slideshow',
                      subtitle:
                          'Interval: ${ref.read(settingsProvider).slideshowSeconds}s',
                      leading: Icon(
                        _slideshowActive
                            ? Icons.pause_circle_outline_rounded
                            : Icons.slideshow_rounded,
                      ),
                      onTap: () {
                        Navigator.pop(sheetCtx);
                        _toggleSlideshow();
                      },
                    ),
                    if (asset.type == AssetType.image)
                      LumaListRow(
                        title: 'Set as wallpaper',
                        leading: const Icon(Icons.wallpaper_rounded),
                        onTap: () async {
                          Navigator.pop(sheetCtx);
                          try {
                            final bool ok = await actions.setAsWallpaper(asset);
                            if (mounted) {
                              showLumaSnack(
                                context,
                                ok
                                    ? 'Wallpaper updated.'
                                    : 'Could not set wallpaper.',
                                error: !ok,
                              );
                            }
                          } catch (e) {
                            if (mounted) showLumaSnack(context, '$e', error: true);
                          }
                        },
                      ),
                    LumaListRow(
                      title: 'Open with another app',
                      leading: const Icon(Icons.open_in_new_rounded),
                      onTap: () async {
                        Navigator.pop(sheetCtx);
                        try {
                          await actions.openWith(asset);
                        } catch (e) {
                          if (mounted) showLumaSnack(context, '$e', error: true);
                        }
                      },
                    ),
                    LumaListRow(
                      title: 'Add tags',
                      leading: const Icon(Icons.label_outline_rounded),
                      onTap: () async {
                        Navigator.pop(sheetCtx);
                        await showBatchTagDialog(
                          context,
                          ref,
                          <AssetEntity>[asset],
                        );
                      },
                    ),
                    LumaListRow(
                      title: 'Add to collection',
                      leading: const Icon(Icons.collections_bookmark_outlined),
                      onTap: () async {
                        Navigator.pop(sheetCtx);
                        await showAddToCollectionSheet(
                          context,
                          ref,
                          <AssetEntity>[asset],
                        );
                      },
                    ),
                    LumaListRow(
                      title: 'Rename copy',
                      leading: const Icon(Icons.drive_file_rename_outline),
                      onTap: () async {
                        Navigator.pop(sheetCtx);
                        await showRenameAssetDialog(context, ref, asset);
                      },
                    ),
                    LumaListRow(
                      title: 'Move to album',
                      leading: const Icon(Icons.drive_file_move_outlined),
                      onTap: () async {
                        Navigator.pop(sheetCtx);
                        await showAlbumTransferSheet(
                          context: context,
                          ref: ref,
                          assets: <AssetEntity>[asset],
                          move: true,
                        );
                      },
                    ),
                    LumaListRow(
                      title: 'Copy to album',
                      leading: const Icon(Icons.copy_all_outlined),
                      onTap: () async {
                        Navigator.pop(sheetCtx);
                        await showAlbumTransferSheet(
                          context: context,
                          ref: ref,
                          assets: <AssetEntity>[asset],
                          move: false,
                        );
                      },
                    ),
                    LumaListRow(
                      title: 'Move to Private Vault',
                      divider: false,
                      leading: const Icon(Icons.lock_outline_rounded),
                      onTap: () async {
                        Navigator.pop(sheetCtx);
                        await importToVaultFlow(
                          context,
                          ref,
                          <AssetEntity>[asset],
                        );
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

  @override
  Widget build(BuildContext context) {
    if (_assets.isEmpty) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: Text('No media', style: TextStyle(color: Colors.white)),
        ),
      );
    }

    final FavoritesIndex favorites = ref.watch(favoritesIndexProvider);
    final double bgOpacity =
        (1.0 - (_dismissDy.abs() / 260)).clamp(0.35, 1.0);
    final AssetEntity current = _current;

    return Scaffold(
      backgroundColor: Colors.black.withValues(alpha: bgOpacity),
      body: Stack(
        children: <Widget>[
          GestureDetector(
            onVerticalDragUpdate: _isZoomed
                ? null
                : (DragUpdateDetails details) {
                    setState(() => _dismissDy += details.delta.dy);
                  },
            onVerticalDragEnd: _isZoomed
                ? null
                : (DragEndDetails details) {
                    if (_dismissDy.abs() > 110 ||
                        details.velocity.pixelsPerSecond.dy.abs() > 750) {
                      Navigator.of(context).pop();
                    } else {
                      setState(() => _dismissDy = 0);
                    }
                  },
            child: Transform.translate(
              offset: Offset(0, _dismissDy),
              child: PageView.builder(
                controller: _pageController,
                physics: _isZoomed
                    ? const NeverScrollableScrollPhysics()
                    : const BouncingScrollPhysics(),
                itemCount: _assets.length,
                onPageChanged: (int page) {
                  setState(() {
                    _index = page;
                    _isZoomed = false;
                  });
                },
                itemBuilder: (BuildContext context, int i) {
                  final AssetEntity item = _assets[i];
                  return _MediaPage(
                    asset: item,
                    heroTag: '${widget.args.heroPrefix}-${item.id}',
                    onTap: _toggleControls,
                    onZoomChanged: (bool z) {
                      if (z != _isZoomed) setState(() => _isZoomed = z);
                    },
                    onPlayVideo: () => context.push(
                      '/video',
                      extra: VideoRouteArgs(asset: item),
                    ),
                  );
                },
              ),
            ),
          ),

          // Top floating controls
          AnimatedPositioned(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            top: _controlsVisible ? 0 : -110,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  children: <Widget>[
                    GlassIconButton(
                      icon: Icons.arrow_back_rounded,
                      tooltip: 'Back',
                      foreground: Colors.white,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: LiquidGlass(
                        borderRadius: 22,
                        blur: 18,
                        thickness: 10,
                        interactive: false,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Text(
                              assetDisplayName(current),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .labelLarge
                                  ?.copyWith(color: Colors.white),
                            ),
                            Text(
                              formatDateTime(current.createDateTime),
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(
                                    color: Colors.white.withValues(alpha: 0.72),
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    GlassIconButton(
                      icon: _slideshowActive
                          ? Icons.pause_rounded
                          : Icons.slideshow_rounded,
                      tooltip: _slideshowActive ? 'Stop slideshow' : 'Slideshow',
                      active: _slideshowActive,
                      foreground: Colors.white,
                      onPressed: _toggleSlideshow,
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Bottom Liquid Glass toolbar
          AnimatedPositioned(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            bottom: _controlsVisible ? 0 : -120,
            left: 0,
            right: 0,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 460),
                    child: LiquidGlass(
                      borderRadius: 30,
                      blur: 24,
                      thickness: 16,
                      refraction: 0.6,
                      interactive: true,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 6,
                      ),
                      child: AnimatedBuilder(
                        animation: favorites,
                        builder: (BuildContext context, Widget? _) {
                          final bool isFav = favorites.isFavorite(current);
                          return Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: <Widget>[
                              IconButton(
                                tooltip: isFav ? 'Unfavorite' : 'Favorite',
                                onPressed: () async {
                                  LumaHaptics.selection();
                                  await ref
                                      .read(mediaActionsProvider)
                                      .toggleFavorite(current);
                                },
                                icon: Icon(
                                  isFav
                                      ? Icons.favorite_rounded
                                      : Icons.favorite_border_rounded,
                                  color: isFav
                                      ? const Color(0xFFFF3B5C)
                                      : Colors.white,
                                ),
                              ),
                              IconButton(
                                tooltip: 'Share',
                                onPressed: () async {
                                  try {
                                    await ref
                                        .read(mediaActionsProvider)
                                        .share(<AssetEntity>[current]);
                                  } catch (e) {
                                    if (context.mounted) {
                                      showLumaSnack(context, '$e', error: true);
                                    }
                                  }
                                },
                                icon: const Icon(
                                  Icons.ios_share_rounded,
                                  color: Colors.white,
                                ),
                              ),
                              if (current.type == AssetType.image)
                                IconButton(
                                  tooltip: 'Edit',
                                  onPressed: () => context.push(
                                    '/editor',
                                    extra: current,
                                  ),
                                  icon: const Icon(
                                    Icons.tune_rounded,
                                    color: Colors.white,
                                  ),
                                ),
                              IconButton(
                                tooltip: 'Info & EXIF',
                                onPressed: () => _showInfoSheet(current),
                                icon: const Icon(
                                  Icons.info_outline_rounded,
                                  color: Colors.white,
                                ),
                              ),
                              IconButton(
                                tooltip: 'Delete',
                                onPressed: () async {
                                  final bool moved = await trashAssetsFlow(
                                    context,
                                    ref,
                                    <AssetEntity>[current],
                                  );
                                  if (!moved || !context.mounted) return;
                                  setState(() {
                                    _assets.removeAt(_index);
                                    if (_index >= _assets.length &&
                                        _assets.isNotEmpty) {
                                      _index = _assets.length - 1;
                                    }
                                  });
                                  if (_assets.isEmpty && mounted) {
                                    Navigator.of(context).pop();
                                  }
                                },
                                icon: Icon(
                                  Icons.delete_outline_rounded,
                                  color: context.lumaColors.danger,
                                ),
                              ),
                              IconButton(
                                tooltip: 'More',
                                onPressed: () => _showMoreMenu(current),
                                icon: const Icon(
                                  Icons.more_horiz_rounded,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MediaPage extends ConsumerStatefulWidget {
  const _MediaPage({
    required this.asset,
    required this.heroTag,
    required this.onTap,
    required this.onZoomChanged,
    required this.onPlayVideo,
  });

  final AssetEntity asset;
  final String heroTag;
  final VoidCallback onTap;
  final ValueChanged<bool> onZoomChanged;
  final VoidCallback onPlayVideo;

  @override
  ConsumerState<_MediaPage> createState() => _MediaPageState();
}

class _MediaPageState extends ConsumerState<_MediaPage>
    with SingleTickerProviderStateMixin {
  final TransformationController _transform = TransformationController();
  File? _file;
  Uint8List? _bytes;
  Uint8List? _thumb;
  bool _failed = false;
  Offset? _doubleTapPos;

  @override
  void initState() {
    super.initState();
    _transform.addListener(_checkScale);
    _loadMedia();
  }

  @override
  void dispose() {
    _transform.removeListener(_checkScale);
    _transform.dispose();
    super.dispose();
  }

  void _checkScale() {
    final double scale = _transform.value.getMaxScaleOnAxis();
    widget.onZoomChanged(scale > 1.04);
  }

  Future<void> _loadMedia() async {
    final Uint8List? thumb = await ref
        .read(thumbnailCacheProvider)
        .load(widget.asset, size: 640);
    if (mounted && thumb != null) {
      setState(() => _thumb = thumb);
    }
    if (widget.asset.type == AssetType.video) return;

    try {
      final File? file = await safeAssetFile(widget.asset, origin: true);
      if (file != null && await file.exists()) {
        if (mounted) setState(() => _file = file);
        return;
      }
      final Uint8List? bytes = await safeAssetBytes(widget.asset, origin: true);
      if (bytes != null && bytes.isNotEmpty) {
        if (mounted) setState(() => _bytes = bytes);
        return;
      }
      if (mounted && _thumb == null) setState(() => _failed = true);
    } catch (_) {
      if (mounted && _thumb == null) setState(() => _failed = true);
    }
  }

  void _handleDoubleTap() {
    final double current = _transform.value.getMaxScaleOnAxis();
    if (current > 1.1) {
      _transform.value = Matrix4.identity();
    } else {
      final Offset pos = _doubleTapPos ?? Offset.zero;
      const double zoom = 2.5;
      _transform.value = Matrix4.identity()
        ..translateByDouble(-pos.dx * (zoom - 1), -pos.dy * (zoom - 1), 0, 1)
        ..scaleByDouble(zoom, zoom, 1, 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget content;
    if (_failed) {
      content = const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.broken_image_outlined, color: Colors.white54, size: 48),
            SizedBox(height: 12),
            Text(
              'Unable to decode this file',
              style: TextStyle(color: Colors.white70),
            ),
          ],
        ),
      );
    } else if (_file != null) {
      content = Image.file(
        _file!,
        fit: BoxFit.contain,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => _thumb != null
            ? Image.memory(_thumb!, fit: BoxFit.contain)
            : const Icon(Icons.broken_image_outlined, color: Colors.white54, size: 48),
      );
    } else if (_bytes != null) {
      content = Image.memory(
        _bytes!,
        fit: BoxFit.contain,
        gaplessPlayback: true,
      );
    } else if (_thumb != null) {
      content = Image.memory(
        _thumb!,
        fit: BoxFit.contain,
        gaplessPlayback: true,
      );
    } else {
      content = const Center(child: CircularProgressIndicator(color: Colors.white));
    }

    if (widget.asset.type == AssetType.video) {
      return GestureDetector(
        onTap: widget.onTap,
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            Center(child: Hero(tag: widget.heroTag, child: content)),
            Center(
              child: GestureDetector(
                onTap: widget.onPlayVideo,
                child: LiquidGlass(
                  borderRadius: 40,
                  blur: 22,
                  thickness: 14,
                  padding: const EdgeInsets.all(20),
                  child: const Icon(
                    Icons.play_arrow_rounded,
                    size: 42,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return GestureDetector(
      onTap: widget.onTap,
      onDoubleTapDown: (TapDownDetails d) => _doubleTapPos = d.localPosition,
      onDoubleTap: _handleDoubleTap,
      child: InteractiveViewer(
        transformationController: _transform,
        minScale: 1.0,
        maxScale: 5.0,
        child: Center(
          child: Hero(
            tag: widget.heroTag,
            child: content,
          ),
        ),
      ),
    );
  }
}
