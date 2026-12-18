import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photo_manager/photo_manager.dart';

import '../../core/platform/platform_bridge.dart';
import '../../core/utils/formatters.dart';
import '../../data/db/luma_dao.dart';
import '../../design_system/components/glass_controls.dart';
import '../../design_system/theme/luma_colors.dart';
import '../../services/library/library_providers.dart';
import '../../services/media/media_actions.dart';
import '../../services/media/media_actions_service.dart';
import '../../services/media/media_filters.dart';
import '../../services/media/media_repository.dart';
import '../../services/media/thumbnail_cache.dart';
import '../../services/rust/rust_engine.dart';
import '../shared/batch_actions_sheet.dart';
import '../shared/permission_gate.dart';

class _CleanerCandidate {
  _CleanerCandidate({
    required this.asset,
    required this.sizeBytes,
    this.blurScore,
  });

  final AssetEntity asset;
  final int sizeBytes;
  final double? blurScore;
}

class _DuplicateCluster {
  _DuplicateCluster({
    required this.exact,
    required this.items,
    required this.recommendedKeepId,
  });

  final bool exact;
  final List<_CleanerCandidate> items;
  final String recommendedKeepId;

  int get recoverableBytes {
    int total = 0;
    for (final _CleanerCandidate c in items) {
      if (c.asset.id != recommendedKeepId) total += c.sizeBytes;
    }
    return total;
  }
}

class CleanerScreen extends ConsumerStatefulWidget {
  const CleanerScreen({super.key});

  @override
  ConsumerState<CleanerScreen> createState() => _CleanerScreenState();
}

class _CleanerScreenState extends ConsumerState<CleanerScreen> {
  StorageBreakdown? _storage;
  bool _scanning = false;
  bool _cancelRequested = false;
  int _scanDone = 0;
  int _scanTotal = 0;
  bool _scannedOnce = false;

  List<_DuplicateCluster> _exactDuplicates = <_DuplicateCluster>[];
  List<_DuplicateCluster> _similarGroups = <_DuplicateCluster>[];
  List<_CleanerCandidate> _blurryPhotos = <_CleanerCandidate>[];
  List<_CleanerCandidate> _largeVideos = <_CleanerCandidate>[];
  List<_CleanerCandidate> _largePhotos = <_CleanerCandidate>[];
  List<_CleanerCandidate> _screenshots = <_CleanerCandidate>[];

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_loadStorage);
  }

  Future<void> _loadStorage() async {
    final StorageBreakdown? b =
        await ref.read(platformBridgeProvider).storageBreakdown();
    if (mounted) setState(() => _storage = b);
  }

  Future<void> _runScan() async {
    if (_scanning) return;
    setState(() {
      _scanning = true;
      _cancelRequested = false;
      _scanDone = 0;
      _scanTotal = 0;
    });

    try {
      final MediaRepository repo = ref.read(mediaRepositoryProvider);
      final MediaActions actions = ref.read(mediaActionsProvider);
      final RustEngine engine = ref.read(rustEngineProvider);
      final LumaDao dao = ref.read(daoProvider);
      await engine.ensureInitialized();

      final List<AssetEntity> all = <AssetEntity>[];
      for (int p = 0; p < 4; p++) {
        final List<AssetEntity> chunk = await repo.fetchPage(
          page: p,
          pageSize: 150,
          query: const MediaFilterQuery(),
        );
        if (chunk.isEmpty) break;
        all.addAll(chunk);
        if (chunk.length < 150) break;
      }

      if (mounted) setState(() => _scanTotal = all.length);

      final Map<String, _CleanerCandidate> byId = <String, _CleanerCandidate>{};
      final List<ScanItem> scanItems = <ScanItem>[];
      final List<_CleanerCandidate> blurry = <_CleanerCandidate>[];
      final List<_CleanerCandidate> largeVids = <_CleanerCandidate>[];
      final List<_CleanerCandidate> largePics = <_CleanerCandidate>[];
      final List<_CleanerCandidate> shots = <_CleanerCandidate>[];

      for (int i = 0; i < all.length; i++) {
        if (_cancelRequested) break;
        final AssetEntity asset = all[i];
        final int size = await actions.fileSizeOf(asset);

        if (asset.type == AssetType.video) {
          final _CleanerCandidate cand =
              _CleanerCandidate(asset: asset, sizeBytes: size);
          byId[asset.id] = cand;
          if (size >= kLargeFileThresholdBytes) largeVids.add(cand);
        } else if (asset.type == AssetType.image) {
          double? blur;
          if (engine.isReady) {
            try {
              final ImageAnalysis analysis = await engine.analyzeAsset(asset);
              blur = analysis.blurScore;
              scanItems.add(
                ScanItem(
                  id: asset.id,
                  contentHash: analysis.contentHash,
                  phash: analysis.phash,
                  blurScore: analysis.blurScore,
                  sizeBytes: size,
                  isVideo: false,
                ),
              );
              await dao.saveAnalysis(
                assetId: asset.id,
                pHash: analysis.phash,
                contentHash: analysis.contentHash,
                blurScore: analysis.blurScore,
                dominantColor: analysis.dominantColor,
                width: analysis.width,
                height: analysis.height,
                sizeBytes: size,
                title: asset.title,
                mimeType: asset.mimeType,
                dateAdded: asset.createDateTime.millisecondsSinceEpoch,
              );
            } catch (_) {
              // Skip unreadable/corrupted images gracefully.
            }
          }
          final _CleanerCandidate cand = _CleanerCandidate(
            asset: asset,
            sizeBytes: size,
            blurScore: blur,
          );
          byId[asset.id] = cand;
          if (blur != null && blur < 42.0) blurry.add(cand);
          if (size >= kLargeFileThresholdBytes) largePics.add(cand);
          if (isScreenshotAsset(asset)) shots.add(cand);
        }

        if (mounted && (i % 5 == 0 || i == all.length - 1)) {
          setState(() => _scanDone = i + 1);
        }
      }

      final List<_DuplicateCluster> exact = <_DuplicateCluster>[];
      final List<_DuplicateCluster> similar = <_DuplicateCluster>[];
      if (engine.isReady && scanItems.isNotEmpty) {
        final List<DuplicateGroup> groups =
            await engine.findDuplicateGroups(scanItems, similarThreshold: 8);
        for (final DuplicateGroup g in groups) {
          final List<_CleanerCandidate> members = g.ids
              .map((String id) => byId[id])
              .whereType<_CleanerCandidate>()
              .toList(growable: false);
          if (members.length < 2) continue;
          final bool isExact = g.kind == 'exact';
          _CleanerCandidate best = members.first;
          for (final _CleanerCandidate m in members.skip(1)) {
            final int bestPx = best.asset.width * best.asset.height;
            final int mPx = m.asset.width * m.asset.height;
            if (mPx > bestPx || (mPx == bestPx && m.sizeBytes > best.sizeBytes)) {
              best = m;
            }
          }
          final _DuplicateCluster cluster = _DuplicateCluster(
            exact: isExact,
            items: members,
            recommendedKeepId: best.asset.id,
          );
          if (isExact) {
            exact.add(cluster);
          } else {
            similar.add(cluster);
          }
        }
      }

      largeVids.sort((a, b) => b.sizeBytes.compareTo(a.sizeBytes));
      largePics.sort((a, b) => b.sizeBytes.compareTo(a.sizeBytes));
      blurry.sort(
        (a, b) => (a.blurScore ?? 0).compareTo(b.blurScore ?? 0),
      );

      if (mounted) {
        setState(() {
          _exactDuplicates = exact;
          _similarGroups = similar;
          _blurryPhotos = blurry;
          _largeVideos = largeVids;
          _largePhotos = largePics;
          _screenshots = shots;
          _scanning = false;
          _scannedOnce = true;
        });
      }
      await _loadStorage();
    } catch (e) {
      if (mounted) {
        setState(() => _scanning = false);
        showLumaSnack(context, 'Scan error: $e', error: true);
      }
    }
  }

  int get _estimatedRecoverableBytes {
    int total = 0;
    for (final _DuplicateCluster c in _exactDuplicates) {
      total += c.recoverableBytes;
    }
    for (final _DuplicateCluster c in _similarGroups) {
      total += c.recoverableBytes;
    }
    for (final _CleanerCandidate c in _blurryPhotos) {
      total += c.sizeBytes;
    }
    for (final _CleanerCandidate c in _screenshots) {
      total += c.sizeBytes;
    }
    return total;
  }

  Future<void> _reviewDuplicateCluster(_DuplicateCluster cluster) async {
    final Set<String> toDelete = cluster.items
        .map((c) => c.asset.id)
        .where((id) => id != cluster.recommendedKeepId)
        .toSet();

    await showLumaSheet<void>(
      context: context,
      builder: (BuildContext sheetCtx) {
        return StatefulBuilder(
          builder: (BuildContext ctx, StateSetter setSheet) {
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  SheetHeader(
                    title: cluster.exact
                        ? 'Exact duplicate group'
                        : 'Similar photos',
                    subtitle: 'Tap copies to mark for Trash (recommended kept)',
                    icon: Icons.compare_rounded,
                  ),
                  SizedBox(
                    height: 250,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: cluster.items.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 10),
                      itemBuilder: (BuildContext context, int i) {
                        final _CleanerCandidate c = cluster.items[i];
                        final bool markedDelete =
                            toDelete.contains(c.asset.id);
                        final bool recommended =
                            c.asset.id == cluster.recommendedKeepId;
                        return GestureDetector(
                          onTap: () {
                            setSheet(() {
                              if (!toDelete.remove(c.asset.id)) {
                                toDelete.add(c.asset.id);
                              }
                            });
                          },
                          child: SizedBox(
                            width: 165,
                            child: LumaCard(
                              radius: 18,
                              padding: const EdgeInsets.all(8),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Expanded(
                                    child: Stack(
                                      fit: StackFit.expand,
                                      children: <Widget>[
                                        _CleanerThumb(asset: c.asset),
                                        Positioned(
                                          top: 6,
                                          right: 6,
                                          child: LumaBadge(
                                            label: markedDelete
                                                ? 'Trash'
                                                : (recommended
                                                    ? 'Keep ★'
                                                    : 'Keep'),
                                            color: markedDelete
                                                ? ctx.lumaColors.danger
                                                : ctx.lumaColors.accent,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    assetDisplayName(c.asset),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style:
                                        Theme.of(ctx).textTheme.labelMedium,
                                  ),
                                  Text(
                                    '${c.asset.width}×${c.asset.height} · ${formatBytes(c.sizeBytes)}',
                                    style: Theme.of(ctx).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: toDelete.isEmpty
                        ? null
                        : () async {
                            Navigator.pop(sheetCtx);
                            final List<AssetEntity> victims = cluster.items
                                .where((c) => toDelete.contains(c.asset.id))
                                .map((c) => c.asset)
                                .toList(growable: false);
                            final bool ok =
                                await trashAssetsFlow(context, ref, victims);
                            if (ok) _runScan();
                          },
                    icon: const Icon(Icons.delete_outline_rounded),
                    label: Text(
                      'Review & move ${toDelete.length} to Trash',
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

  Future<void> _reviewCandidateList(
    String title,
    List<_CleanerCandidate> list, {
    bool allowCompress = false,
  }) async {
    final Set<String> selected = <String>{};
    await showLumaSheet<void>(
      context: context,
      builder: (BuildContext sheetCtx) {
        return StatefulBuilder(
          builder: (BuildContext ctx, StateSetter setSheet) {
            final List<AssetEntity> chosen = list
                .where((c) => selected.contains(c.asset.id))
                .map((c) => c.asset)
                .toList(growable: false);
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                SheetHeader(
                  title: title,
                  subtitle: '${list.length} items · select items to clean',
                  icon: Icons.cleaning_services_outlined,
                  trailing: TextButton(
                    onPressed: () {
                      setSheet(() {
                        if (selected.length == list.length) {
                          selected.clear();
                        } else {
                          selected
                            ..clear()
                            ..addAll(list.map((c) => c.asset.id));
                        }
                      });
                    },
                    child: Text(
                      selected.length == list.length ? 'None' : 'All',
                    ),
                  ),
                ),
                SizedBox(
                  height: 330,
                  child: ListView.builder(
                    itemCount: list.length,
                    itemBuilder: (BuildContext context, int i) {
                      final _CleanerCandidate c = list[i];
                      final bool checked = selected.contains(c.asset.id);
                      return CheckboxListTile(
                        value: checked,
                        onChanged: (bool? v) {
                          setSheet(() {
                            if (v == true) {
                              selected.add(c.asset.id);
                            } else {
                              selected.remove(c.asset.id);
                            }
                          });
                        },
                        secondary: SizedBox(
                          width: 48,
                          height: 48,
                          child: _CleanerThumb(asset: c.asset),
                        ),
                        title: Text(
                          assetDisplayName(c.asset),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          '${formatBytes(c.sizeBytes)}'
                          '${c.blurScore != null ? ' · Sharpness ${c.blurScore!.round()}' : ''}',
                        ),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
                  child: Row(
                    children: <Widget>[
                      if (allowCompress)
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: chosen.isEmpty
                                ? null
                                : () {
                                    Navigator.pop(sheetCtx);
                                    showBatchProcessSheet(
                                      context: context,
                                      ref: ref,
                                      assets: chosen,
                                    );
                                  },
                            icon: const Icon(Icons.compress_rounded),
                            label: const Text('Compress'),
                          ),
                        ),
                      if (allowCompress) const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: chosen.isEmpty
                              ? null
                              : () async {
                                  Navigator.pop(sheetCtx);
                                  final bool ok = await trashAssetsFlow(
                                    context,
                                    ref,
                                    chosen,
                                  );
                                  if (ok) _runScan();
                                },
                          icon: const Icon(Icons.delete_outline_rounded),
                          label: Text('Trash (${chosen.length})'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final LumaColors luma = context.lumaColors;
    final StorageBreakdown? st = _storage;

    return Scaffold(
      appBar: AppBar(title: const Text('Storage Cleaner')),
      body: PermissionGate(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 32),
          children: <Widget>[
            LumaCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Text(
                        'Device storage',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      if (st != null)
                        Text(
                          '${formatBytes(st.freeBytes)} free',
                          style: Theme.of(context)
                              .textTheme
                              .labelMedium
                              ?.copyWith(color: luma.accent),
                        ),
                    ],
                  ),
                  if (st != null && st.totalBytes > 0) ...<Widget>[
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: ((st.totalBytes - st.freeBytes) / st.totalBytes)
                            .clamp(0.0, 1.0),
                        minHeight: 8,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Photos: ${formatBytes(st.imageBytes)} (${st.imageCount}) · '
                      'Videos: ${formatBytes(st.videoBytes)} (${st.videoCount})',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                  if (_scannedOnce) ...<Widget>[
                    const SizedBox(height: 10),
                    LumaBadge(
                      label:
                          'Estimated recoverable: ${formatBytes(_estimatedRecoverableBytes)}',
                      icon: Icons.auto_awesome_rounded,
                    ),
                  ],
                  const SizedBox(height: 14),
                  if (_scanning) ...<Widget>[
                    LinearProgressIndicator(
                      value: _scanTotal > 0 ? _scanDone / _scanTotal : null,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Text('Analyzing with Rust ($_scanDone / $_scanTotal)…'),
                        TextButton(
                          onPressed: () =>
                              setState(() => _cancelRequested = true),
                          child: const Text('Cancel'),
                        ),
                      ],
                    ),
                  ] else
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _runScan,
                        icon: const Icon(Icons.radar_rounded),
                        label: Text(
                          _scannedOnce ? 'Rescan library' : 'Scan for cleanup',
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (_scannedOnce) ...<Widget>[
              const LumaSectionTitle('Duplicates & similarity'),
              LumaCard(
                child: Column(
                  children: <Widget>[
                    if (_exactDuplicates.isEmpty)
                      const LumaListRow(
                        title: 'Exact duplicates',
                        subtitle: 'None detected',
                        leading: Icon(Icons.check_circle_outline_rounded),
                      )
                    else
                      for (int i = 0; i < _exactDuplicates.length; i++)
                        LumaListRow(
                          title:
                              'Exact duplicate (${_exactDuplicates[i].items.length} copies)',
                          subtitle:
                              'Recover ${formatBytes(_exactDuplicates[i].recoverableBytes)}',
                          leading: Icon(
                            Icons.control_point_duplicate_rounded,
                            color: luma.accent,
                          ),
                          onTap: () =>
                              _reviewDuplicateCluster(_exactDuplicates[i]),
                        ),
                    if (_similarGroups.isEmpty)
                      const LumaListRow(
                        title: 'Similar photos',
                        subtitle: 'None detected',
                        divider: false,
                        leading: Icon(Icons.check_circle_outline_rounded),
                      )
                    else
                      for (int i = 0; i < _similarGroups.length; i++)
                        LumaListRow(
                          title:
                              'Similar group (${_similarGroups[i].items.length} photos)',
                          subtitle:
                              'Recover ${formatBytes(_similarGroups[i].recoverableBytes)}',
                          divider: i < _similarGroups.length - 1,
                          leading: const Icon(Icons.burst_mode_outlined),
                          onTap: () =>
                              _reviewDuplicateCluster(_similarGroups[i]),
                        ),
                  ],
                ),
              ),
              const LumaSectionTitle('Cleanup categories'),
              LumaCard(
                child: Column(
                  children: <Widget>[
                    LumaListRow(
                      title: 'Potentially blurry photos',
                      subtitle: '${_blurryPhotos.length} candidates',
                      leading: const Icon(Icons.blur_on_rounded),
                      onTap: _blurryPhotos.isEmpty
                          ? null
                          : () => _reviewCandidateList(
                                'Potentially blurry photos',
                                _blurryPhotos,
                              ),
                    ),
                    LumaListRow(
                      title: 'Large videos (>= 25 MB)',
                      subtitle: '${_largeVideos.length} videos',
                      leading: const Icon(Icons.videocam_outlined),
                      onTap: _largeVideos.isEmpty
                          ? null
                          : () => _reviewCandidateList(
                                'Large videos',
                                _largeVideos,
                              ),
                    ),
                    LumaListRow(
                      title: 'Large photos (>= 25 MB)',
                      subtitle: '${_largePhotos.length} photos · compress or delete',
                      leading: const Icon(Icons.photo_size_select_large_rounded),
                      onTap: _largePhotos.isEmpty
                          ? null
                          : () => _reviewCandidateList(
                                'Large photos',
                                _largePhotos,
                                allowCompress: true,
                              ),
                    ),
                    LumaListRow(
                      title: 'Screenshots cleanup',
                      subtitle: '${_screenshots.length} screenshots',
                      divider: false,
                      leading: const Icon(Icons.screenshot_rounded),
                      onTap: _screenshots.isEmpty
                          ? null
                          : () => _reviewCandidateList(
                                'Screenshots',
                                _screenshots,
                                allowCompress: true,
                              ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CleanerThumb extends ConsumerStatefulWidget {
  const _CleanerThumb({required this.asset});
  final AssetEntity asset;

  @override
  ConsumerState<_CleanerThumb> createState() => _CleanerThumbState();
}

class _CleanerThumbState extends ConsumerState<_CleanerThumb> {
  Uint8List? _bytes;

  @override
  void initState() {
    super.initState();
    ref
        .read(thumbnailCacheProvider)
        .load(widget.asset, size: 160)
        .then((Uint8List? data) {
      if (mounted) setState(() => _bytes = data);
    });
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: _bytes != null
          ? Image.memory(_bytes!, fit: BoxFit.cover)
          : ColoredBox(color: context.lumaColors.surfaceElevated),
    );
  }
}
