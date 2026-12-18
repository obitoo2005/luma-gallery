import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';

import '../../app/route_args.dart';
import '../../core/platform/platform_bridge.dart';
import '../../core/utils/formatters.dart';
import '../../data/settings/settings_repository.dart';
import '../../design_system/components/glass_controls.dart';
import '../../design_system/components/luma_haptics.dart';
import '../../design_system/glass/liquid_glass.dart';
import '../../services/library/library_providers.dart';
import '../../services/media/media_actions.dart';
import '../../services/media/media_actions_service.dart';

enum _AspectMode { fit, fill, crop16x9 }

class VideoPlayerScreen extends ConsumerStatefulWidget {
  const VideoPlayerScreen({super.key, required this.args});
  final VideoRouteArgs args;

  @override
  ConsumerState<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends ConsumerState<VideoPlayerScreen> {
  VideoPlayerController? _controller;
  bool _loading = true;
  String? _error;
  bool _controlsVisible = true;
  Timer? _hideTimer;
  double _speed = 1.0;
  bool _muted = false;
  bool _repeat = false;
  bool _fullscreenLandscape = false;
  bool _subtitlesEnabled = true;
  bool _hasSubtitles = false;
  bool _pipSupported = false;
  _AspectMode _aspectMode = _AspectMode.fit;

  double _brightness = 0.6;
  double _volume = 0.7;
  String? _hudLabel;
  IconData? _hudIcon;
  Timer? _hudTimer;
  String? _seekIndicator;
  Timer? _seekTimer;

  String get _positionKey {
    final String? id = widget.args.asset?.id ?? widget.args.localFile?.path;
    return 'luma.video.pos.${id ?? 'unknown'}';
  }

  @override
  void initState() {
    super.initState();
    _initPlayer();
  }

  @override
  void dispose() {
    _savePosition();
    _hideTimer?.cancel();
    _hudTimer?.cancel();
    _seekTimer?.cancel();
    _controller?.dispose();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    super.dispose();
  }

  Future<void> _savePosition() async {
    final VideoPlayerController? c = _controller;
    if (c == null || !c.value.isInitialized) return;
    final SharedPreferences prefs = ref.read(sharedPreferencesProvider);
    final int ms = c.value.position.inMilliseconds;
    final int total = c.value.duration.inMilliseconds;
    if (total > 5000 && ms > 1000 && ms < total - 1500) {
      await prefs.setInt(_positionKey, ms);
    } else {
      await prefs.remove(_positionKey);
    }
  }

  Future<void> _initPlayer() async {
    try {
      final PlatformBridge bridge = ref.read(platformBridgeProvider);
      _pipSupported = await bridge.isPipSupported();

      File? file = widget.args.localFile;
      final AssetEntity? asset = widget.args.asset;
      if (file == null && asset != null) {
        file = await safeAssetFile(asset, origin: true);
      }

      Future<ClosedCaptionFile>? captions;
      if (file != null) {
        final String stem = file.path.replaceAll(RegExp(r'\.[^.]+$'), '');
        final File srt = File('$stem.srt');
        final File vtt = File('$stem.vtt');
        if (await srt.exists()) {
          final String text = await srt.readAsString();
          captions = Future<ClosedCaptionFile>.value(SubRipCaptionFile(text));
          _hasSubtitles = true;
        } else if (await vtt.exists()) {
          final String text = await vtt.readAsString();
          captions = Future<ClosedCaptionFile>.value(WebVTTCaptionFile(text));
          _hasSubtitles = true;
        }
      }

      late final VideoPlayerController controller;
      if (file != null) {
        controller = VideoPlayerController.file(
          file,
          closedCaptionFile: captions,
        );
      } else if (asset != null) {
        final String? mediaUrl = await asset.getMediaUrl();
        if (mediaUrl == null || mediaUrl.isEmpty) {
          throw StateError('Video stream URI is unavailable.');
        }
        controller = VideoPlayerController.contentUri(
          Uri.parse(mediaUrl),
          closedCaptionFile: captions,
        );
      } else {
        throw StateError('No video provided.');
      }

      await controller.initialize();
      final SharedPreferences prefs = ref.read(sharedPreferencesProvider);
      final int resumeMs = prefs.getInt(_positionKey) ?? 0;
      if (resumeMs > 1000 &&
          resumeMs < controller.value.duration.inMilliseconds - 1500) {
        await controller.seekTo(Duration(milliseconds: resumeMs));
      }

      await controller.play();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _controller = controller;
        _loading = false;
      });
      _scheduleAutoHide();
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = '$e';
          _loading = false;
        });
      }
    }
  }

  void _scheduleAutoHide() {
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(seconds: 3), () {
      if (!mounted) return;
      if (_controller?.value.isPlaying == true) {
        setState(() => _controlsVisible = false);
      }
    });
  }

  void _toggleControls() {
    setState(() => _controlsVisible = !_controlsVisible);
    if (_controlsVisible) {
      _scheduleAutoHide();
    }
  }

  void _showHud(IconData icon, String label) {
    _hudTimer?.cancel();
    setState(() {
      _hudIcon = icon;
      _hudLabel = label;
    });
    _hudTimer = Timer(const Duration(milliseconds: 900), () {
      if (mounted) setState(() => _hudLabel = null);
    });
  }

  Future<void> _seekBy(int seconds) async {
    final VideoPlayerController? c = _controller;
    if (c == null || !c.value.isInitialized) return;
    final Duration next = c.value.position + Duration(seconds: seconds);
    final Duration clamped = next < Duration.zero
        ? Duration.zero
        : (next > c.value.duration ? c.value.duration : next);
    await c.seekTo(clamped);
    LumaHaptics.selection();
    _seekTimer?.cancel();
    setState(() {
      _seekIndicator = seconds > 0 ? '+${seconds}s' : '${seconds}s';
    });
    _seekTimer = Timer(const Duration(milliseconds: 650), () {
      if (mounted) setState(() => _seekIndicator = null);
    });
  }

  Future<void> _captureFrame() async {
    final AssetEntity? asset = widget.args.asset;
    final VideoPlayerController? c = _controller;
    if (asset == null || c == null) return;
    try {
      final bool ok = await ref
          .read(mediaActionsProvider)
          .captureAndSaveFrame(asset, c.value.position);
      if (mounted) {
        showLumaSnack(
          context,
          ok ? 'Frame saved to gallery.' : 'Could not save captured frame.',
          error: !ok,
        );
      }
    } catch (e) {
      if (mounted) showLumaSnack(context, '$e', error: true);
    }
  }

  Future<void> _toggleFullscreen() async {
    setState(() => _fullscreenLandscape = !_fullscreenLandscape);
    if (_fullscreenLandscape) {
      await SystemChrome.setPreferredOrientations(const <DeviceOrientation>[
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    } else {
      await SystemChrome.setPreferredOrientations(DeviceOrientation.values);
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
  }

  void _showVideoInfo() {
    final VideoPlayerController? c = _controller;
    final AssetEntity? a = widget.args.asset;
    if (c == null) return;
    showLumaSheet<void>(
      context: context,
      builder: (BuildContext ctx) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const SheetHeader(
                title: 'Video metadata',
                icon: Icons.movie_outlined,
              ),
              LumaCard(
                margin: const EdgeInsets.symmetric(horizontal: 12),
                child: Column(
                  children: <Widget>[
                    LumaListRow(
                      title: 'Title',
                      subtitle: widget.args.title ??
                          (a != null ? assetDisplayName(a) : 'Video'),
                    ),
                    LumaListRow(
                      title: 'Resolution',
                      subtitle:
                          '${c.value.size.width.round()} × ${c.value.size.height.round()}',
                    ),
                    LumaListRow(
                      title: 'Duration',
                      subtitle: formatDuration(c.value.duration),
                    ),
                    if (a != null)
                      LumaListRow(
                        title: 'Date',
                        subtitle: formatDateTime(a.createDateTime),
                        divider: false,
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
    final String title = widget.args.title ??
        (widget.args.asset != null
            ? assetDisplayName(widget.args.asset!)
            : 'Video');

    return Scaffold(
      backgroundColor: Colors.black,
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Colors.white))
          : _error != null
              ? Center(
                  child: LumaErrorState(
                    title: 'Playback error',
                    message: _error!,
                    onRetry: () {
                      setState(() {
                        _loading = true;
                        _error = null;
                      });
                      _initPlayer();
                    },
                  ),
                )
              : ValueListenableBuilder<VideoPlayerValue>(
                  valueListenable: _controller!,
                  builder: (BuildContext context, VideoPlayerValue val, Widget? _) {
                    final double width = MediaQuery.sizeOf(context).width;
                    final double rawAspect = val.aspectRatio > 0
                        ? val.aspectRatio
                        : 16 / 9;

                    Widget videoBox = AspectRatio(
                      aspectRatio: _aspectMode == _AspectMode.crop16x9
                          ? 16 / 9
                          : rawAspect,
                      child: VideoPlayer(_controller!),
                    );
                    if (_aspectMode == _AspectMode.fill) {
                      videoBox = SizedBox.expand(
                        child: FittedBox(
                          fit: BoxFit.cover,
                          child: SizedBox(
                            width: val.size.width,
                            height: val.size.height,
                            child: VideoPlayer(_controller!),
                          ),
                        ),
                      );
                    }

                    return Stack(
                      fit: StackFit.expand,
                      children: <Widget>[
                        Center(child: videoBox),
                        if (_hasSubtitles &&
                            _subtitlesEnabled &&
                            val.caption.text.isNotEmpty)
                          Positioned(
                            bottom: _controlsVisible ? 120 : 32,
                            left: 24,
                            right: 24,
                            child: ClosedCaption(text: val.caption.text),
                          ),
                        // Gesture layer: tap, double-tap left/right, vertical drag brightness/volume.
                        Positioned.fill(
                          child: GestureDetector(
                            behavior: HitTestBehavior.translucent,
                            onTap: _toggleControls,
                            onDoubleTapDown: (TapDownDetails d) {
                              if (d.localPosition.dx < width / 2) {
                                _seekBy(-10);
                              } else {
                                _seekBy(10);
                              }
                            },
                            onVerticalDragUpdate: (DragUpdateDetails d) {
                              final double delta = -d.delta.dy / 260;
                              if (d.localPosition.dx < width / 2) {
                                _brightness =
                                    (_brightness + delta).clamp(0.02, 1.0);
                                ref
                                    .read(platformBridgeProvider)
                                    .setScreenBrightness(_brightness);
                                _showHud(
                                  Icons.brightness_6_rounded,
                                  '${(_brightness * 100).round()}%',
                                );
                              } else {
                                _volume = (_volume + delta).clamp(0.0, 1.0);
                                _controller!.setVolume(_muted ? 0 : _volume);
                                ref
                                    .read(platformBridgeProvider)
                                    .setVolume(_volume);
                                _showHud(
                                  Icons.volume_up_rounded,
                                  '${(_volume * 100).round()}%',
                                );
                              }
                            },
                          ),
                        ),
                        if (_hudLabel != null)
                          Center(
                            child: LiquidGlass(
                              borderRadius: 22,
                              blur: 20,
                              thickness: 12,
                              interactive: false,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 12,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Icon(_hudIcon, color: Colors.white, size: 20),
                                  const SizedBox(width: 8),
                                  Text(
                                    _hudLabel!,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        if (_seekIndicator != null)
                          Center(
                            child: LiquidGlass(
                              borderRadius: 22,
                              blur: 18,
                              thickness: 10,
                              interactive: false,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 10,
                              ),
                              child: Text(
                                _seekIndicator!,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        // Top bar
                        AnimatedPositioned(
                          duration: const Duration(milliseconds: 220),
                          top: _controlsVisible ? 0 : -110,
                          left: 0,
                          right: 0,
                          child: SafeArea(
                            bottom: false,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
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
                                    child: Text(
                                      title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ),
                                  if (widget.args.asset != null)
                                    GlassIconButton(
                                      icon: Icons.camera_alt_outlined,
                                      tooltip: 'Capture frame',
                                      foreground: Colors.white,
                                      onPressed: _captureFrame,
                                    ),
                                  if (_pipSupported) ...<Widget>[
                                    const SizedBox(width: 6),
                                    GlassIconButton(
                                      icon: Icons.picture_in_picture_alt_rounded,
                                      tooltip: 'Picture-in-Picture',
                                      foreground: Colors.white,
                                      onPressed: () {
                                        ref
                                            .read(platformBridgeProvider)
                                            .enterPictureInPicture(
                                              width: val.size.width
                                                  .round()
                                                  .clamp(1, 9999),
                                              height: val.size.height
                                                  .round()
                                                  .clamp(1, 9999),
                                            );
                                      },
                                    ),
                                  ],
                                  const SizedBox(width: 6),
                                  GlassIconButton(
                                    icon: Icons.info_outline_rounded,
                                    tooltip: 'Video info',
                                    foreground: Colors.white,
                                    onPressed: _showVideoInfo,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        // Bottom Liquid Glass playback controls
                        AnimatedPositioned(
                          duration: const Duration(milliseconds: 220),
                          bottom: _controlsVisible ? 0 : -190,
                          left: 0,
                          right: 0,
                          child: SafeArea(
                            top: false,
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                              child: LiquidGlass(
                                borderRadius: 28,
                                blur: 24,
                                thickness: 16,
                                refraction: 0.6,
                                interactive: true,
                                padding: const EdgeInsets.fromLTRB(
                                  14,
                                  10,
                                  14,
                                  10,
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    Row(
                                      children: <Widget>[
                                        Text(
                                          formatDuration(val.position),
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 12,
                                          ),
                                        ),
                                        Expanded(
                                          child: Slider(
                                            value: val.position.inMilliseconds
                                                .toDouble()
                                                .clamp(
                                                  0,
                                                  val.duration.inMilliseconds
                                                      .toDouble()
                                                      .clamp(1, double.infinity),
                                                ),
                                            max: val.duration.inMilliseconds
                                                .toDouble()
                                                .clamp(1, double.infinity),
                                            onChanged: (double ms) {
                                              _scheduleAutoHide();
                                              _controller!.seekTo(
                                                Duration(
                                                  milliseconds: ms.round(),
                                                ),
                                              );
                                            },
                                          ),
                                        ),
                                        Text(
                                          formatDuration(val.duration),
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: <Widget>[
                                        PopupMenuButton<double>(
                                          tooltip: 'Playback speed',
                                          initialValue: _speed,
                                          onSelected: (double s) {
                                            setState(() => _speed = s);
                                            _controller!.setPlaybackSpeed(s);
                                            _scheduleAutoHide();
                                          },
                                          itemBuilder: (_) => const <double>[
                                            0.25,
                                            0.5,
                                            0.75,
                                            1.0,
                                            1.25,
                                            1.5,
                                            2.0,
                                            3.0,
                                          ]
                                              .map(
                                                (double s) =>
                                                    PopupMenuItem<double>(
                                                  value: s,
                                                  child: Text('${s}x'),
                                                ),
                                              )
                                              .toList(growable: false),
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 6,
                                            ),
                                            child: Text(
                                              '${_speed}x',
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                        ),
                                        IconButton(
                                          tooltip: 'Seek back 10s',
                                          onPressed: () => _seekBy(-10),
                                          icon: const Icon(
                                            Icons.replay_10_rounded,
                                            color: Colors.white,
                                          ),
                                        ),
                                        IconButton(
                                          tooltip: val.isPlaying ? 'Pause' : 'Play',
                                          iconSize: 34,
                                          onPressed: () {
                                            LumaHaptics.selection();
                                            if (val.isPlaying) {
                                              _controller!.pause();
                                            } else {
                                              _controller!.play();
                                              _scheduleAutoHide();
                                            }
                                          },
                                          icon: Icon(
                                            val.isPlaying
                                                ? Icons.pause_rounded
                                                : Icons.play_arrow_rounded,
                                            color: Colors.white,
                                          ),
                                        ),
                                        IconButton(
                                          tooltip: 'Seek forward 10s',
                                          onPressed: () => _seekBy(10),
                                          icon: const Icon(
                                            Icons.forward_10_rounded,
                                            color: Colors.white,
                                          ),
                                        ),
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: <Widget>[
                                            IconButton(
                                              tooltip: _muted ? 'Unmute' : 'Mute',
                                              onPressed: () {
                                                setState(() => _muted = !_muted);
                                                _controller!
                                                    .setVolume(_muted ? 0 : _volume);
                                              },
                                              icon: Icon(
                                                _muted
                                                    ? Icons.volume_off_rounded
                                                    : Icons.volume_up_rounded,
                                                color: Colors.white,
                                                size: 20,
                                              ),
                                            ),
                                            PopupMenuButton<String>(
                                              tooltip: 'More video controls',
                                              icon: const Icon(
                                                Icons.more_vert_rounded,
                                                color: Colors.white,
                                                size: 20,
                                              ),
                                              onSelected: (String action) {
                                                switch (action) {
                                                  case 'repeat':
                                                    setState(() =>
                                                        _repeat = !_repeat);
                                                    _controller!
                                                        .setLooping(_repeat);
                                                  case 'aspect':
                                                    setState(() {
                                                      _aspectMode = _AspectMode
                                                          .values[(_aspectMode
                                                                  .index +
                                                              1) %
                                                          _AspectMode
                                                              .values.length];
                                                    });
                                                  case 'rotate':
                                                    _toggleFullscreen();
                                                  case 'subs':
                                                    setState(() =>
                                                        _subtitlesEnabled =
                                                            !_subtitlesEnabled);
                                                }
                                              },
                                              itemBuilder: (_) =>
                                                  <PopupMenuEntry<String>>[
                                                PopupMenuItem<String>(
                                                  value: 'repeat',
                                                  child: Text(
                                                    _repeat
                                                        ? 'Repeat: On'
                                                        : 'Repeat: Off',
                                                  ),
                                                ),
                                                PopupMenuItem<String>(
                                                  value: 'aspect',
                                                  child: Text(
                                                    'Aspect: ${_aspectMode.name}',
                                                  ),
                                                ),
                                                PopupMenuItem<String>(
                                                  value: 'rotate',
                                                  child: Text(
                                                    _fullscreenLandscape
                                                        ? 'Exit landscape'
                                                        : 'Rotate landscape',
                                                  ),
                                                ),
                                                if (_hasSubtitles)
                                                  PopupMenuItem<String>(
                                                    value: 'subs',
                                                    child: Text(
                                                      _subtitlesEnabled
                                                          ? 'Hide subtitles'
                                                          : 'Show subtitles',
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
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
