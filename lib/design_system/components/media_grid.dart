import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photo_manager/photo_manager.dart';

import '../../core/utils/formatters.dart';
import '../../data/settings/settings_repository.dart';
import '../../services/library/library_providers.dart';
import '../../services/media/media_actions.dart';
import '../../services/media/thumbnail_cache.dart';
import '../glass/liquid_glass.dart';
import '../theme/luma_colors.dart';
import 'luma_haptics.dart';

/// Efficient, cache-backed thumbnail cell used in all gallery grids.
class MediaThumbnailTile extends ConsumerStatefulWidget {
  const MediaThumbnailTile({
    super.key,
    required this.asset,
    required this.thumbSize,
    required this.isFavorite,
    this.selected = false,
    this.selectionMode = false,
    this.heroPrefix = 'luma-media',
    this.onTap,
    this.onLongPress,
  });

  final AssetEntity asset;
  final int thumbSize;
  final bool isFavorite;
  final bool selected;
  final bool selectionMode;
  final String heroPrefix;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  ConsumerState<MediaThumbnailTile> createState() => _MediaThumbnailTileState();
}

class _MediaThumbnailTileState extends ConsumerState<MediaThumbnailTile> {
  Uint8List? _bytes;
  bool _failed = false;
  String _loadedKey = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(MediaThumbnailTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.asset.id != widget.asset.id ||
        oldWidget.thumbSize != widget.thumbSize) {
      _load();
    }
  }

  Future<void> _load() async {
    final ThumbnailCache cache = ref.read(thumbnailCacheProvider);
    final String key = '${widget.asset.id}:${widget.thumbSize}';
    _loadedKey = key;
    final Uint8List? cached = cache.peek(widget.asset, size: widget.thumbSize);
    if (cached != null) {
      if (mounted) {
        setState(() {
          _bytes = cached;
          _failed = false;
        });
      }
      return;
    }
    final Uint8List? loaded = await cache.load(
      widget.asset,
      size: widget.thumbSize,
    );
    if (!mounted || _loadedKey != key) return;
    setState(() {
      _bytes = loaded;
      _failed = loaded == null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final LumaColors luma = context.lumaColors;
    final double animScale = ref.watch(animationScaleProvider).clamp(0.0, 1.25);
    final bool isVideo = widget.asset.type == AssetType.video;
    final bool isGif = !isVideo && isGifAsset(widget.asset);
    final String name = assetDisplayName(widget.asset);

    Widget imageContent;
    if (_bytes != null) {
      imageContent = Image.memory(
        _bytes!,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        filterQuality: FilterQuality.low,
        errorBuilder: (_, _, _) => _BrokenThumb(luma: luma),
      );
    } else if (_failed) {
      imageContent = _BrokenThumb(luma: luma);
    } else {
      imageContent = ColoredBox(color: luma.surfaceElevated);
    }

    final Widget heroChild = Hero(
      tag: '${widget.heroPrefix}-${widget.asset.id}',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(widget.selected ? 10 : 4),
        child: imageContent,
      ),
    );

    return Semantics(
      button: true,
      selected: widget.selected,
      label: '${isVideo ? 'Video' : 'Photo'} $name'
          '${widget.isFavorite ? ', favorite' : ''}'
          '${widget.selected ? ', selected' : ''}',
      child: GestureDetector(
        onTap: widget.onTap,
        onLongPress: widget.onLongPress,
        child: AnimatedScale(
          scale: widget.selected ? 0.90 : 1.0,
          duration: Duration(milliseconds: (160 * animScale).round()),
          curve: Curves.easeOutCubic,
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              heroChild,
              if (isVideo)
                Positioned(
                  right: 5,
                  bottom: 5,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.62),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const Icon(
                          Icons.play_arrow_rounded,
                          color: Colors.white,
                          size: 12,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          formatDuration(widget.asset.videoDuration),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            height: 1.1,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              if (isGif)
                Positioned(
                  right: 5,
                  bottom: 5,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.62),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'GIF',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                ),
              if (widget.isFavorite && !widget.selectionMode)
                const Positioned(
                  left: 5,
                  bottom: 5,
                  child: Icon(
                    Icons.favorite_rounded,
                    color: Colors.white,
                    size: 15,
                    shadows: <Shadow>[
                      Shadow(
                        color: Color(0x99000000),
                        blurRadius: 4,
                        offset: Offset(0, 1),
                      ),
                    ],
                  ),
                ),
              if (widget.selected)
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: luma.accent, width: 2.5),
                      color: luma.accent.withValues(alpha: 0.14),
                    ),
                  ),
                ),
              if (widget.selectionMode)
                Positioned(
                  top: 6,
                  right: 6,
                  child: AnimatedContainer(
                    duration:
                        Duration(milliseconds: (140 * animScale).round()),
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: widget.selected
                          ? luma.accent
                          : Colors.black.withValues(alpha: 0.36),
                      border: Border.all(
                        color: Colors.white,
                        width: 1.6,
                      ),
                    ),
                    child: widget.selected
                        ? const Icon(
                            Icons.check_rounded,
                            size: 14,
                            color: Colors.white,
                          )
                        : null,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BrokenThumb extends StatelessWidget {
  const _BrokenThumb({required this.luma});
  final LumaColors luma;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: luma.surfaceElevated,
      child: Center(
        child: Icon(
          Icons.broken_image_outlined,
          size: 20,
          color: luma.textSecondary.withValues(alpha: 0.55),
        ),
      ),
    );
  }
}

/// Groups a flat [List<GridEntry>] into sections (date header + items) so each
/// date group can render a single virtualized [SliverGrid] plus header.
class MediaSection {
  MediaSection({this.day, required this.items});
  final DateTime? day;
  final List<AssetEntity> items;
}

List<MediaSection> buildMediaSections(List<GridEntry> entries) {
  final List<MediaSection> sections = <MediaSection>[];
  DateTime? currentDay;
  List<AssetEntity> currentItems = <AssetEntity>[];

  void flush() {
    if (currentItems.isNotEmpty) {
      sections.add(MediaSection(day: currentDay, items: currentItems));
      currentItems = <AssetEntity>[];
    }
  }

  for (final GridEntry entry in entries) {
    switch (entry) {
      case DateHeader(:final DateTime day):
        if (currentDay != day) {
          flush();
          currentDay = day;
        }
      case MediaItem(:final AssetEntity asset):
        currentItems.add(asset);
    }
  }
  flush();
  return sections;
}

/// Virtualized, pinch-resizable, drag-selectable media grid with a fast-scroll
/// timeline scrubber.
class LumaMediaGridView extends ConsumerStatefulWidget {
  const LumaMediaGridView({
    super.key,
    required this.pager,
    required this.columns,
    required this.selectedIds,
    required this.onToggleSelect,
    required this.onStartSelect,
    required this.onSetSelected,
    required this.onOpenAsset,
    this.onColumnsChanged,
    this.scrollController,
    this.topSlivers = const <Widget>[],
    this.bottomPadding = 104,
    this.heroPrefix = 'luma-media',
    this.showFastScroll = true,
  });

  final MediaPager pager;
  final int columns;
  final Set<String> selectedIds;
  final ValueChanged<AssetEntity> onToggleSelect;
  final ValueChanged<AssetEntity> onStartSelect;
  final void Function(AssetEntity asset, bool selected) onSetSelected;
  final void Function(AssetEntity asset, int index) onOpenAsset;
  final ValueChanged<int>? onColumnsChanged;
  final ScrollController? scrollController;
  final List<Widget> topSlivers;
  final double bottomPadding;
  final String heroPrefix;
  final bool showFastScroll;

  @override
  ConsumerState<LumaMediaGridView> createState() => _LumaMediaGridViewState();
}

class _LumaMediaGridViewState extends ConsumerState<LumaMediaGridView> {
  late final ScrollController _scroll =
      widget.scrollController ?? ScrollController();
  final GlobalKey _gridKey = GlobalKey();
  double _pinchStartColumns = 4;
  bool _scrubbing = false;
  double _scrubRatio = 0;
  Timer? _scrubHideTimer;
  double _scrollThumbRatio = 0;
  bool _showThumb = false;
  bool _dragSelecting = false;
  bool _dragSelectTarget = true;
  final Map<String, GlobalKey> _itemKeys = <String, GlobalKey>{};

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrubHideTimer?.cancel();
    _scroll.removeListener(_onScroll);
    if (widget.scrollController == null) {
      _scroll.dispose();
    }
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final ScrollPosition pos = _scroll.position;
    if (pos.maxScrollExtent > 0) {
      if (pos.pixels >= pos.maxScrollExtent - 900) {
        widget.pager.loadMore();
      }
      final double ratio = (pos.pixels / pos.maxScrollExtent).clamp(0.0, 1.0);
      if ((ratio - _scrollThumbRatio).abs() > 0.004 || !_showThumb) {
        setState(() {
          _scrollThumbRatio = ratio;
          _showThumb = true;
        });
      }
      _scrubHideTimer?.cancel();
      if (!_scrubbing) {
        _scrubHideTimer = Timer(const Duration(milliseconds: 1400), () {
          if (mounted) setState(() => _showThumb = false);
        });
      }
    }
  }

  String _currentScrubDateLabel() {
    final List<AssetEntity> items = widget.pager.items;
    if (items.isEmpty) return '';
    final int idx = ((items.length - 1) * _scrollThumbRatio)
        .round()
        .clamp(0, items.length - 1);
    return formatMonth(items[idx].createDateTime);
  }

  void _jumpToScrub(double localY, double trackHeight) {
    if (!_scroll.hasClients || trackHeight <= 0) return;
    final double ratio = (localY / trackHeight).clamp(0.0, 1.0);
    final double target = ratio * _scroll.position.maxScrollExtent;
    _scroll.jumpTo(target);
    setState(() {
      _scrubRatio = ratio;
      _scrollThumbRatio = ratio;
    });
  }

  void _handleDragSelectAt(Offset globalPosition) {
    if (!_dragSelecting || widget.selectedIds.isEmpty) return;
    for (final AssetEntity asset in widget.pager.items) {
      final GlobalKey? key = _itemKeys[asset.id];
      final BuildContext? ctx = key?.currentContext;
      if (ctx == null) continue;
      final RenderObject? ro = ctx.findRenderObject();
      if (ro is RenderBox && ro.hasSize) {
        final Offset local = ro.globalToLocal(globalPosition);
        if (local.dx >= 0 &&
            local.dy >= 0 &&
            local.dx <= ro.size.width &&
            local.dy <= ro.size.height) {
          widget.onSetSelected(asset, _dragSelectTarget);
          break;
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final FavoritesIndex favorites = ref.watch(favoritesIndexProvider);
    final LumaColors luma = context.lumaColors;
    final int thumbSize = switch (widget.columns) {
      <= 2 => 480,
      3 => 320,
      4 => 280,
      _ => 160,
    };

    return AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[widget.pager, favorites]),
      builder: (BuildContext context, Widget? _) {
        final List<MediaSection> sections =
            buildMediaSections(widget.pager.entries);
        final Map<String, int> indexLookup = <String, int>{};
        for (int i = 0; i < widget.pager.items.length; i++) {
          indexLookup[widget.pager.items[i].id] = i;
        }

        final bool selectionMode = widget.selectedIds.isNotEmpty;

        Widget scrollView = CustomScrollView(
          key: _gridKey,
          controller: _scroll,
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          slivers: <Widget>[
            ...widget.topSlivers,
            for (final MediaSection section in sections) ...<Widget>[
              if (section.day != null)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: Text(
                      formatDateGroup(section.day!),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                sliver: SliverGrid(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: widget.columns,
                    mainAxisSpacing: 3,
                    crossAxisSpacing: 3,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (BuildContext context, int i) {
                      final AssetEntity asset = section.items[i];
                      final int globalIndex = indexLookup[asset.id] ?? 0;
                      final bool selected =
                          widget.selectedIds.contains(asset.id);
                      final GlobalKey itemKey = _itemKeys.putIfAbsent(
                        asset.id,
                        GlobalKey.new,
                      );
                      return KeyedSubtree(
                        key: itemKey,
                        child: MediaThumbnailTile(
                          asset: asset,
                          thumbSize: thumbSize,
                          isFavorite: favorites.isFavorite(asset),
                          selected: selected,
                          selectionMode: selectionMode,
                          heroPrefix: widget.heroPrefix,
                          onTap: () {
                            if (selectionMode) {
                              LumaHaptics.selection();
                              widget.onToggleSelect(asset);
                            } else {
                              widget.onOpenAsset(asset, globalIndex);
                            }
                          },
                          onLongPress: () {
                            LumaHaptics.medium();
                            if (!selectionMode) {
                              widget.onStartSelect(asset);
                              _dragSelecting = true;
                              _dragSelectTarget = true;
                            } else {
                              _dragSelecting = true;
                              _dragSelectTarget = !selected;
                              widget.onSetSelected(asset, _dragSelectTarget);
                            }
                          },
                        ),
                      );
                    },
                    childCount: section.items.length,
                    addAutomaticKeepAlives: false,
                  ),
                ),
              ),
            ],
            if (widget.pager.loadingMore)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Center(
                    child: SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2.2),
                    ),
                  ),
                ),
              ),
            SliverToBoxAdapter(
              child: SizedBox(height: widget.bottomPadding),
            ),
          ],
        );

        // Drag-to-select across items when in selection mode.
        scrollView = Listener(
          onPointerMove: (PointerMoveEvent event) {
            if (_dragSelecting) {
              _handleDragSelectAt(event.position);
            }
          },
          onPointerUp: (_) => _dragSelecting = false,
          onPointerCancel: (_) => _dragSelecting = false,
          child: scrollView,
        );

        // Pinch-to-resize columns (2..6).
        if (widget.onColumnsChanged != null) {
          scrollView = GestureDetector(
            onScaleStart: (ScaleStartDetails details) {
              _pinchStartColumns = widget.columns.toDouble();
            },
            onScaleUpdate: (ScaleUpdateDetails details) {
              if (details.pointerCount < 2) return;
              final int next = (_pinchStartColumns / details.scale)
                  .round()
                  .clamp(2, 6);
              if (next != widget.columns) {
                LumaHaptics.selection();
                widget.onColumnsChanged!(next);
              }
            },
            child: scrollView,
          );
        }

        return Stack(
          children: <Widget>[
            scrollView,
            if (widget.showFastScroll &&
                widget.pager.items.length > 40 &&
                (_showThumb || _scrubbing))
              Positioned(
                top: MediaQuery.paddingOf(context).top + 76,
                bottom: widget.bottomPadding + 16,
                right: 4,
                child: LayoutBuilder(
                  builder: (BuildContext context, BoxConstraints box) {
                    final double trackHeight =
                        (box.maxHeight - 40).clamp(60.0, 2000.0);
                    final double thumbTop =
                        (_scrubbing ? _scrubRatio : _scrollThumbRatio) *
                            trackHeight;
                    return SizedBox(
                      width: 190,
                      child: Stack(
                        alignment: Alignment.topRight,
                        children: <Widget>[
                          if (_scrubbing)
                            Positioned(
                              top: thumbTop.clamp(0.0, trackHeight - 4),
                              right: 46,
                              child: LiquidGlass(
                                borderRadius: 16,
                                blur: 18,
                                thickness: 10,
                                interactive: false,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 7,
                                ),
                                child: Text(
                                  _currentScrubDateLabel(),
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelMedium
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                              ),
                            ),
                          Positioned(
                            top: thumbTop,
                            right: 0,
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onVerticalDragStart: (DragStartDetails d) {
                                setState(() {
                                  _scrubbing = true;
                                  _showThumb = true;
                                });
                                _scrubHideTimer?.cancel();
                                LumaHaptics.selection();
                              },
                              onVerticalDragUpdate: (DragUpdateDetails d) {
                                final RenderBox? rb =
                                    context.findRenderObject() as RenderBox?;
                                if (rb == null) return;
                                final double localY =
                                    rb.globalToLocal(d.globalPosition).dy - 20;
                                _jumpToScrub(localY, trackHeight);
                              },
                              onVerticalDragEnd: (_) {
                                setState(() => _scrubbing = false);
                                _scrubHideTimer = Timer(
                                  const Duration(milliseconds: 1200),
                                  () {
                                    if (mounted) {
                                      setState(() => _showThumb = false);
                                    }
                                  },
                                );
                              },
                              child: LiquidGlass(
                                borderRadius: 20,
                                blur: 14,
                                thickness: 10,
                                interactive: false,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 10,
                                ),
                                child: Icon(
                                  Icons.unfold_more_rounded,
                                  size: 18,
                                  color: luma.textPrimary,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
          ],
        );
      },
    );
  }
}
