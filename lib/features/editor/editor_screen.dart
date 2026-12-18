import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photo_manager/photo_manager.dart';

import '../../design_system/components/glass_controls.dart';
import '../../design_system/components/luma_haptics.dart';
import '../../design_system/glass/glass_shader.dart';
import '../../design_system/glass/liquid_glass.dart';
import '../../services/editor/editor_export.dart';
import '../../services/editor/editor_painting.dart';
import '../../services/editor/editor_state.dart';
import '../../services/media/media_actions.dart';
import '../../services/rust/rust_engine.dart';

enum _AdjustParam {
  exposure('Exposure', true),
  contrast('Contrast', true),
  brightness('Brightness', true),
  highlights('Highlights', true),
  shadows('Shadows', true),
  saturation('Saturation', true),
  vibrance('Vibrance', true),
  temperature('Temp', true),
  tint('Tint', true),
  fade('Fade', false),
  vignette('Vignette', false),
  grain('Grain', false),
  blur('Blur', false),
  sharpen('Sharpen', false),
  clarity('Clarity', false);

  const _AdjustParam(this.label, this.bipolar);
  final String label;
  final bool bipolar;
}

class EditorScreen extends ConsumerStatefulWidget {
  const EditorScreen({super.key, required this.asset});
  final AssetEntity asset;

  @override
  ConsumerState<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends ConsumerState<EditorScreen> {
  ui.Image? _image;
  ui.FragmentShader? _shader;
  bool _loading = true;
  String? _error;

  EditorTool _tool = EditorTool.adjust;
  _AdjustParam _selectedParam = _AdjustParam.exposure;
  double _filterIntensity = 1.0;

  EditorState _state = const EditorState();
  final List<EditorState> _undo = <EditorState>[];
  final List<EditorState> _redo = <EditorState>[];

  bool _comparing = false;
  bool _exporting = false;

  // Markup tool state
  bool _markupDrawMode = true;
  Color _markupColor = const Color(0xFFFFFFFF);
  double _brushSize = 0.008;
  DrawStroke? _activeStroke;
  int? _selectedTextIndex;

  // Crop ratio preset (null = freeform)
  double? _cropAspect;

  static const List<Color> _palette = <Color>[
    Color(0xFFFFFFFF),
    Color(0xFF111113),
    Color(0xFFFF3B30),
    Color(0xFFFF9F0A),
    Color(0xFF34C759),
    Color(0xFF0A84FF),
    Color(0xFFBF5AF2),
  ];

  @override
  void initState() {
    super.initState();
    _loadImage();
  }

  @override
  void dispose() {
    _shader?.dispose();
    _image?.dispose();
    super.dispose();
  }

  Future<void> _loadImage() async {
    try {
      await ShaderLibrary.load();
      final ui.FragmentProgram? prog = ShaderLibrary.editorProgram;
      if (prog != null) {
        _shader = prog.fragmentShader();
      }
      Uint8List? bytes = await safeAssetBytes(widget.asset, origin: true);
      bytes ??= await safeAssetBytes(widget.asset, origin: false);
      if (bytes == null || bytes.isEmpty) {
        throw StateError('Could not read pixels for editing.');
      }
      final ui.Codec codec = await ui.instantiateImageCodec(
        bytes,
        targetWidth: 2048,
      );
      final ui.FrameInfo frame = await codec.getNextFrame();
      codec.dispose();
      if (!mounted) {
        frame.image.dispose();
        return;
      }
      setState(() {
        _image = frame.image;
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = '$e';
          _loading = false;
        });
      }
    }
  }

  void _commit(EditorState next, {bool recordUndo = true}) {
    if (next == _state) return;
    if (recordUndo) {
      _undo.add(_state);
      if (_undo.length > 40) _undo.removeAt(0);
      _redo.clear();
    }
    setState(() => _state = next);
  }

  void _performUndo() {
    if (_undo.isEmpty) return;
    LumaHaptics.selection();
    setState(() {
      _redo.add(_state);
      _state = _undo.removeLast();
    });
  }

  void _performRedo() {
    if (_redo.isEmpty) return;
    LumaHaptics.selection();
    setState(() {
      _undo.add(_state);
      _state = _redo.removeLast();
    });
  }

  double _paramValue(EditorAdjustValues a, _AdjustParam p) => switch (p) {
        _AdjustParam.exposure => a.exposure,
        _AdjustParam.contrast => a.contrast,
        _AdjustParam.brightness => a.brightness,
        _AdjustParam.highlights => a.highlights,
        _AdjustParam.shadows => a.shadows,
        _AdjustParam.saturation => a.saturation,
        _AdjustParam.vibrance => a.vibrance,
        _AdjustParam.temperature => a.temperature,
        _AdjustParam.tint => a.tint,
        _AdjustParam.fade => a.fade,
        _AdjustParam.vignette => a.vignette,
        _AdjustParam.grain => a.grain,
        _AdjustParam.blur => a.blur,
        _AdjustParam.sharpen => a.sharpen,
        _AdjustParam.clarity => a.clarity,
      };

  EditorAdjustValues _withParam(
    EditorAdjustValues a,
    _AdjustParam p,
    double v,
  ) =>
      switch (p) {
        _AdjustParam.exposure => a.copyWith(exposure: v),
        _AdjustParam.contrast => a.copyWith(contrast: v),
        _AdjustParam.brightness => a.copyWith(brightness: v),
        _AdjustParam.highlights => a.copyWith(highlights: v),
        _AdjustParam.shadows => a.copyWith(shadows: v),
        _AdjustParam.saturation => a.copyWith(saturation: v),
        _AdjustParam.vibrance => a.copyWith(vibrance: v),
        _AdjustParam.temperature => a.copyWith(temperature: v),
        _AdjustParam.tint => a.copyWith(tint: v),
        _AdjustParam.fade => a.copyWith(fade: v),
        _AdjustParam.vignette => a.copyWith(vignette: v),
        _AdjustParam.grain => a.copyWith(grain: v),
        _AdjustParam.blur => a.copyWith(blur: v),
        _AdjustParam.sharpen => a.copyWith(sharpen: v),
        _AdjustParam.clarity => a.copyWith(clarity: v),
      };

  EditorAdjustValues _scaleAdjust(EditorAdjustValues v, double factor) {
    return EditorAdjustValues(
      exposure: v.exposure * factor,
      contrast: v.contrast * factor,
      brightness: v.brightness * factor,
      highlights: v.highlights * factor,
      shadows: v.shadows * factor,
      saturation: v.saturation * factor,
      vibrance: v.vibrance * factor,
      temperature: v.temperature * factor,
      tint: v.tint * factor,
      fade: v.fade * factor,
      vignette: v.vignette * factor,
      grain: v.grain * factor,
      blur: v.blur * factor,
      sharpen: v.sharpen * factor,
      clarity: v.clarity * factor,
    );
  }

  void _applyCropPreset(double? aspect) {
    setState(() => _cropAspect = aspect);
    if (aspect == null || _image == null) {
      _commit(
        _state.copyWith(
          cropLeft: 0,
          cropTop: 0,
          cropRight: 1,
          cropBottom: 1,
        ),
      );
      return;
    }
    final bool rotated90 = _state.rotationDegrees % 180 != 0;
    final double imgW =
        (rotated90 ? _image!.height : _image!.width).toDouble();
    final double imgH =
        (rotated90 ? _image!.width : _image!.height).toDouble();
    final double currentAspect = imgW / math.max(1, imgH);
    double w = 1.0;
    double h = 1.0;
    if (aspect > currentAspect) {
      h = currentAspect / aspect;
    } else {
      w = aspect / currentAspect;
    }
    final double l = (1.0 - w) / 2;
    final double t = (1.0 - h) / 2;
    _commit(
      _state.copyWith(
        cropLeft: l,
        cropTop: t,
        cropRight: l + w,
        cropBottom: t + h,
      ),
    );
  }

  Future<void> _addTextOverlay() async {
    final TextEditingController ctrl = TextEditingController();
    final String? text = await showLumaDialog<String>(
      context: context,
      builder: (BuildContext ctx) {
        return GlassDialog(
          title: 'Add text overlay',
          icon: Icons.text_fields_rounded,
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
              child: const Text('Add'),
            ),
          ],
          child: TextField(
            controller: ctrl,
            autofocus: true,
            decoration: const InputDecoration(hintText: 'Enter caption or label'),
            onSubmitted: (String v) => Navigator.pop(ctx, v.trim()),
          ),
        );
      },
    );
    ctrl.dispose();
    if (text == null || text.isEmpty) return;
    final List<TextOverlay> next = <TextOverlay>[
      ..._state.texts,
      TextOverlay(
        text: text,
        position: const Offset(0.25, 0.45),
        color: _markupColor,
      ),
    ];
    _commit(_state.copyWith(texts: next));
    setState(() {
      _markupDrawMode = false;
      _selectedTextIndex = next.length - 1;
    });
  }

  Future<void> _openExportSheet() async {
    final String? replaceFormat = EditorExportService.replaceFormatFor(widget.asset);
    String format = replaceFormat ?? 'jpeg';
    int quality = 92;
    int maxDim = 0;
    bool preserveMeta = true;
    bool replaceOrig = false;

    await showLumaSheet<void>(
      context: context,
      builder: (BuildContext sheetCtx) {
        return StatefulBuilder(
          builder: (BuildContext ctx, StateSetter setSheet) {
            final bool canReplace =
                EditorExportService.canReplaceInPlace(widget.asset, format);
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  const SheetHeader(
                    title: 'Export photo',
                    subtitle: 'Processed locally via Rust engine',
                    icon: Icons.ios_share_rounded,
                  ),
                  const SizedBox(height: 8),
                  GlassSegmented<String>(
                    segments: const <String>['jpeg', 'png', 'webp'],
                    selected: format,
                    labelBuilder: (String f) => f.toUpperCase(),
                    onChanged: (String f) {
                      setSheet(() {
                        format = f;
                        if (!EditorExportService.canReplaceInPlace(
                          widget.asset,
                          format,
                        )) {
                          replaceOrig = false;
                        }
                      });
                    },
                  ),
                  if (format != 'png') ...<Widget>[
                    const SizedBox(height: 12),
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
                          setSheet(() => quality = v.round()),
                    ),
                  ],
                  const SizedBox(height: 8),
                  const Text('Resolution'),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: <int>[0, 3840, 2048, 1280].map((int d) {
                      return GlassPillButton(
                        label: d == 0 ? 'Full' : '${d}px',
                        compact: true,
                        selected: maxDim == d,
                        onPressed: () => setSheet(() => maxDim = d),
                      );
                    }).toList(growable: false),
                  ),
                  const SizedBox(height: 10),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Preserve EXIF metadata'),
                    value: preserveMeta,
                    onChanged: (bool v) => setSheet(() => preserveMeta = v),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Replace original photo'),
                    subtitle: Text(
                      canReplace
                          ? 'Overwrites the original after confirmation'
                          : 'Only available when saving in original format (JPEG/PNG/WebP)',
                    ),
                    value: replaceOrig,
                    onChanged: canReplace
                        ? (bool v) => setSheet(() => replaceOrig = v)
                        : null,
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () async {
                      if (replaceOrig) {
                        final bool confirm = await showLumaConfirm(
                          context: ctx,
                          title: 'Overwrite original photo?',
                          message:
                              'This will replace the original MediaStore file. '
                              'Android may ask for write permission.',
                          confirmLabel: 'Replace',
                          destructive: true,
                        );
                        if (!confirm) return;
                      }
                      if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                      await _runExport(
                        format: format,
                        quality: quality,
                        maxDimension: maxDim,
                        preserveMetadata: preserveMeta,
                        replaceOriginal: replaceOrig,
                      );
                    },
                    icon: const Icon(Icons.check_rounded),
                    label: Text(
                      replaceOrig ? 'Replace original' : 'Save as copy',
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

  Future<void> _runExport({
    required String format,
    required int quality,
    required int maxDimension,
    required bool preserveMetadata,
    required bool replaceOriginal,
  }) async {
    setState(() => _exporting = true);
    try {
      final EditorExportService svc = ref.read(editorExportServiceProvider);
      final ProcessedImage out = await svc.processAsset(
        asset: widget.asset,
        state: _state,
        format: format,
        quality: quality,
        maxDimension: maxDimension,
        preserveMetadata: preserveMetadata,
      );
      if (replaceOriginal) {
        final bool ok = await svc.replaceOriginal(
          asset: widget.asset,
          format: format,
          image: out,
        );
        if (mounted) {
          showLumaSnack(
            context,
            ok
                ? 'Original photo updated.'
                : 'System denied overwriting the original.',
            error: !ok,
          );
          if (ok) Navigator.of(context).pop();
        }
      } else {
        final String savedName = await svc.saveCopy(
          asset: widget.asset,
          format: format,
          image: out,
        );
        if (mounted) {
          showLumaSnack(context, 'Saved copy "$savedName".');
          Navigator.of(context).pop();
        }
      }
    } catch (e) {
      if (mounted) showLumaSnack(context, '$e', error: true);
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0D),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator(color: Colors.white))
            : _error != null
                ? LumaErrorState(
                    message: _error!,
                    onRetry: () {
                      setState(() {
                        _loading = true;
                        _error = null;
                      });
                      _loadImage();
                    },
                  )
                : Stack(
                    children: <Widget>[
                      Column(
                        children: <Widget>[
                          _buildTopBar(),
                          Expanded(child: _buildCanvas()),
                          _buildToolControls(),
                          _buildToolRail(),
                        ],
                      ),
                      if (_exporting)
                        const Positioned.fill(
                          child: LumaScrim(
                            opacity: 0.55,
                            child: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  CircularProgressIndicator(
                                    color: Colors.white,
                                  ),
                                  SizedBox(height: 12),
                                  Text(
                                    'Exporting with Rust…',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
      child: Row(
        children: <Widget>[
          GlassIconButton(
            icon: Icons.close_rounded,
            tooltip: 'Discard & close',
            foreground: Colors.white,
            onPressed: () async {
              if (!_state.hasEdits) {
                Navigator.of(context).pop();
                return;
              }
              final bool leave = await showLumaConfirm(
                context: context,
                title: 'Discard edits?',
                message: 'Your unsaved changes will be lost.',
                confirmLabel: 'Discard',
                destructive: true,
              );
              if (leave && mounted) Navigator.of(context).pop();
            },
          ),
          const Spacer(),
          GlassIconButton(
            icon: Icons.undo_rounded,
            tooltip: 'Undo',
            foreground: Colors.white,
            onPressed: _undo.isEmpty ? null : _performUndo,
          ),
          const SizedBox(width: 6),
          GlassIconButton(
            icon: Icons.redo_rounded,
            tooltip: 'Redo',
            foreground: Colors.white,
            onPressed: _redo.isEmpty ? null : _performRedo,
          ),
          const SizedBox(width: 6),
          GestureDetector(
            onTapDown: (_) => setState(() => _comparing = true),
            onTapUp: (_) => setState(() => _comparing = false),
            onTapCancel: () => setState(() => _comparing = false),
            child: GlassPillButton(
              label: _comparing ? 'Before' : 'Compare',
              icon: Icons.compare_rounded,
              compact: true,
              selected: _comparing,
              onPressed: () {},
            ),
          ),
          const SizedBox(width: 6),
          if (_state.hasEdits) ...<Widget>[
            GlassIconButton(
              icon: Icons.restart_alt_rounded,
              tooltip: 'Reset all',
              foreground: Colors.white,
              onPressed: () => _commit(const EditorState()),
            ),
            const SizedBox(width: 6),
          ],
          GlassPillButton(
            label: 'Save',
            icon: Icons.check_rounded,
            compact: true,
            selected: true,
            onPressed: _openExportSheet,
          ),
        ],
      ),
    );
  }

  Widget _buildCanvas() {
    final ui.Image? img = _image;
    if (img == null) return const SizedBox.shrink();
    final EditorState shown = _comparing ? const EditorState() : _state;
    final bool rotated90 = shown.rotationDegrees % 180 != 0;
    final double naturalAspect =
        (rotated90 ? img.height : img.width) /
        math.max(1.0, (rotated90 ? img.width : img.height).toDouble());

    return Padding(
      padding: const EdgeInsets.all(14),
      child: Center(
        child: AspectRatio(
          aspectRatio: naturalAspect,
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints box) {
              final Size size = box.biggest;
              final bool isTransformTab = _tool == EditorTool.transform;
              final Rect cropRect = Rect.fromLTRB(
                shown.cropLeft,
                shown.cropTop,
                shown.cropRight,
                shown.cropBottom,
              );

              Widget artwork = Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..scaleByDouble(
                    shown.flipHorizontal ? -1.0 : 1.0,
                    shown.flipVertical ? -1.0 : 1.0,
                    1.0,
                    1.0,
                  )
                  ..rotateZ(
                    (shown.rotationDegrees + shown.straightenDegrees) *
                        math.pi /
                        180.0,
                  ),
                child: CustomPaint(
                  size: size,
                  painter: EditorCanvasPainter(
                    image: img,
                    adjust: shown.adjust,
                    shader: _shader,
                    seed: 0.0,
                  ),
                ),
              );

              if (!isTransformTab && shown.hasCrop) {
                artwork = ClipRect(
                  clipper: _NormClipper(cropRect),
                  child: artwork,
                );
              }

              final EditorState markupState = _activeStroke != null
                  ? shown.copyWith(
                      strokes: <DrawStroke>[...shown.strokes, _activeStroke!],
                    )
                  : shown;

              return GestureDetector(
                onPanStart: (DragStartDetails d) {
                  final Offset norm = Offset(
                    (d.localPosition.dx / size.width).clamp(0.0, 1.0),
                    (d.localPosition.dy / size.height).clamp(0.0, 1.0),
                  );
                  if (_tool == EditorTool.markup && _markupDrawMode) {
                    setState(() {
                      _activeStroke = DrawStroke(
                        points: <Offset>[norm],
                        color: _markupColor,
                        width: _brushSize,
                      );
                    });
                  } else if (_tool == EditorTool.markup &&
                      !_markupDrawMode &&
                      _selectedTextIndex != null &&
                      _selectedTextIndex! < _state.texts.length) {
                    // Dragging selected text
                  }
                },
                onPanUpdate: (DragUpdateDetails d) {
                  final Offset norm = Offset(
                    (d.localPosition.dx / size.width).clamp(0.0, 1.0),
                    (d.localPosition.dy / size.height).clamp(0.0, 1.0),
                  );
                  if (_tool == EditorTool.markup &&
                      _markupDrawMode &&
                      _activeStroke != null) {
                    setState(() => _activeStroke = _activeStroke!.extend(norm));
                  } else if (_tool == EditorTool.markup &&
                      !_markupDrawMode &&
                      _selectedTextIndex != null &&
                      _selectedTextIndex! < _state.texts.length) {
                    final List<TextOverlay> list =
                        List<TextOverlay>.from(_state.texts);
                    final TextOverlay cur = list[_selectedTextIndex!];
                    list[_selectedTextIndex!] = cur.copyWith(
                      position: Offset(
                        (cur.position.dx + d.delta.dx / size.width)
                            .clamp(0.0, 0.9),
                        (cur.position.dy + d.delta.dy / size.height)
                            .clamp(0.0, 0.9),
                      ),
                    );
                    _commit(_state.copyWith(texts: list), recordUndo: false);
                  } else if (isTransformTab) {
                    _updateCropFromDrag(d, size);
                  }
                },
                onPanEnd: (_) {
                  if (_activeStroke != null) {
                    final DrawStroke finished = _activeStroke!;
                    _activeStroke = null;
                    _commit(
                      _state.copyWith(
                        strokes: <DrawStroke>[..._state.strokes, finished],
                      ),
                    );
                  }
                },
                child: Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    ClipRect(child: artwork),
                    if (!_comparing)
                      IgnorePointer(
                        child: CustomPaint(
                          size: size,
                          painter: _MarkupPainter(
                            state: markupState,
                            selectedTextIndex: _tool == EditorTool.markup
                                ? _selectedTextIndex
                                : null,
                          ),
                        ),
                      ),
                    if (isTransformTab)
                      IgnorePointer(
                        child: CustomPaint(
                          size: size,
                          painter: CropSelectionPainter(
                            rect: cropRect,
                            dimColor: Colors.black.withValues(alpha: 0.48),
                            borderColor: Colors.white,
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  void _updateCropFromDrag(DragUpdateDetails d, Size size) {
    final Offset p = Offset(
      (d.localPosition.dx / size.width).clamp(0.0, 1.0),
      (d.localPosition.dy / size.height).clamp(0.0, 1.0),
    );
    double l = _state.cropLeft;
    double t = _state.cropTop;
    double r = _state.cropRight;
    double b = _state.cropBottom;
    const double minSpan = 0.16;

    if ((p.dx - l).abs() < (p.dx - r).abs()) {
      l = (l + d.delta.dx / size.width).clamp(0.0, r - minSpan);
    } else {
      r = (r + d.delta.dx / size.width).clamp(l + minSpan, 1.0);
    }
    if ((p.dy - t).abs() < (p.dy - b).abs()) {
      t = (t + d.delta.dy / size.height).clamp(0.0, b - minSpan);
    } else {
      b = (b + d.delta.dy / size.height).clamp(t + minSpan, 1.0);
    }
    _commit(
      _state.copyWith(cropLeft: l, cropTop: t, cropRight: r, cropBottom: b),
      recordUndo: false,
    );
  }

  Widget _buildToolControls() {
    switch (_tool) {
      case EditorTool.adjust:
        final double val = _paramValue(_state.adjust, _selectedParam);
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    _selectedParam.label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  GestureDetector(
                    onTap: () => _commit(
                      _state.applyAdjustment(
                        _withParam(_state.adjust, _selectedParam, 0),
                      ),
                    ),
                    child: Text(
                      '${(val * 100).round()}',
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ),
                ],
              ),
              Slider(
                value: val.clamp(_selectedParam.bipolar ? -1.0 : 0.0, 1.0),
                min: _selectedParam.bipolar ? -1.0 : 0.0,
                max: 1.0,
                onChanged: (double v) {
                  _commit(
                    _state.applyAdjustment(
                      _withParam(_state.adjust, _selectedParam, v),
                    ),
                    recordUndo: false,
                  );
                },
                onChangeEnd: (double v) {
                  _undo.add(_state);
                },
              ),
              SizedBox(
                height: 44,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _AdjustParam.values.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (BuildContext context, int i) {
                    final _AdjustParam p = _AdjustParam.values[i];
                    final bool active = p == _selectedParam;
                    final bool edited =
                        _paramValue(_state.adjust, p).abs() > 0.005;
                    return GlassPillButton(
                      label: p.label,
                      compact: true,
                      selected: active,
                      trailing: edited && !active
                          ? const Icon(Icons.circle, size: 6, color: Colors.white70)
                          : null,
                      onPressed: () => setState(() => _selectedParam = p),
                    );
                  },
                ),
              ),
            ],
          ),
        );

      case EditorTool.filters:
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (_state.presetId != 'original' &&
                  _state.presetId != 'custom') ...<Widget>[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    const Text(
                      'Filter intensity',
                      style: TextStyle(color: Colors.white),
                    ),
                    Text(
                      '${(_filterIntensity * 100).round()}%',
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
                Slider(
                  value: _filterIntensity,
                  min: 0,
                  max: 1,
                  onChanged: (double v) {
                    setState(() => _filterIntensity = v);
                    final FilterPreset preset = kFilterPresets.firstWhere(
                      (FilterPreset p) => p.id == _state.presetId,
                      orElse: () => kFilterPresets.first,
                    );
                    _commit(
                      _state.copyWith(
                        adjust: _scaleAdjust(preset.values, v),
                      ),
                      recordUndo: false,
                    );
                  },
                ),
              ],
              SizedBox(
                height: 76,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: kFilterPresets.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (BuildContext context, int i) {
                    final FilterPreset p = kFilterPresets[i];
                    final bool sel = _state.presetId == p.id;
                    return GestureDetector(
                      onTap: () {
                        LumaHaptics.selection();
                        setState(() => _filterIntensity = 1.0);
                        _commit(_state.applyPreset(p));
                      },
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: p.swatch,
                              borderRadius: BorderRadius.circular(14),
                              border: sel
                                  ? Border.all(color: Colors.white, width: 2.5)
                                  : null,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            p.name,
                            style: TextStyle(
                              color: sel ? Colors.white : Colors.white60,
                              fontSize: 11,
                              fontWeight:
                                  sel ? FontWeight.w700 : FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );

      case EditorTool.markup:
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Row(
                children: <Widget>[
                  GlassPillButton(
                    label: 'Draw',
                    icon: Icons.brush_rounded,
                    compact: true,
                    selected: _markupDrawMode,
                    onPressed: () => setState(() => _markupDrawMode = true),
                  ),
                  const SizedBox(width: 8),
                  GlassPillButton(
                    label: 'Add text',
                    icon: Icons.text_fields_rounded,
                    compact: true,
                    onPressed: _addTextOverlay,
                  ),
                  const SizedBox(width: 8),
                  GlassPillButton(
                    label: 'Watermark',
                    icon: Icons.branding_watermark_outlined,
                    compact: true,
                    selected: _state.watermark,
                    onPressed: () => _commit(
                      _state.copyWith(watermark: !_state.watermark),
                    ),
                  ),
                  const Spacer(),
                  if (_selectedTextIndex != null &&
                      _selectedTextIndex! < _state.texts.length)
                    IconButton(
                      tooltip: 'Remove selected text',
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: Colors.redAccent,
                      ),
                      onPressed: () {
                        final List<TextOverlay> list =
                            List<TextOverlay>.from(_state.texts)
                              ..removeAt(_selectedTextIndex!);
                        setState(() => _selectedTextIndex = null);
                        _commit(_state.copyWith(texts: list));
                      },
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: <Widget>[
                  for (final Color c in _palette)
                    GestureDetector(
                      onTap: () => setState(() => _markupColor = c),
                      child: Container(
                        width: 26,
                        height: 26,
                        margin: const EdgeInsets.only(right: 8),
                        decoration: BoxDecoration(
                          color: c,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _markupColor == c
                                ? Colors.white
                                : Colors.white24,
                            width: _markupColor == c ? 2.5 : 1,
                          ),
                        ),
                      ),
                    ),
                  Expanded(
                    child: Slider(
                      value: _brushSize,
                      min: 0.003,
                      max: 0.025,
                      onChanged: (double v) => setState(() => _brushSize = v),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );

      case EditorTool.transform:
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    'Straighten: ${_state.straightenDegrees.toStringAsFixed(1)}°',
                    style: const TextStyle(color: Colors.white),
                  ),
                  Row(
                    children: <Widget>[
                      IconButton(
                        tooltip: 'Rotate 90°',
                        onPressed: () => _commit(
                          _state.copyWith(
                            rotationDegrees:
                                (_state.rotationDegrees + 90) % 360,
                          ),
                        ),
                        icon: const Icon(
                          Icons.rotate_right_rounded,
                          color: Colors.white,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Flip horizontal',
                        onPressed: () => _commit(
                          _state.copyWith(
                            flipHorizontal: !_state.flipHorizontal,
                          ),
                        ),
                        icon: const Icon(
                          Icons.flip_rounded,
                          color: Colors.white,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Flip vertical',
                        onPressed: () => _commit(
                          _state.copyWith(flipVertical: !_state.flipVertical),
                        ),
                        icon: const Icon(
                          Icons.flip_camera_android_rounded,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Slider(
                value: _state.straightenDegrees.clamp(-45.0, 45.0),
                min: -45,
                max: 45,
                onChanged: (double v) => _commit(
                  _state.copyWith(straightenDegrees: v),
                  recordUndo: false,
                ),
              ),
              SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: <(String, double?)>[
                    ('Free', null),
                    ('1:1', 1.0),
                    ('4:3', 4 / 3),
                    ('3:2', 3 / 2),
                    ('16:9', 16 / 9),
                    ('9:16', 9 / 16),
                  ].map(((String, double?) entry) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: GlassPillButton(
                        label: entry.$1,
                        compact: true,
                        selected: _cropAspect == entry.$2,
                        onPressed: () => _applyCropPreset(entry.$2),
                      ),
                    );
                  }).toList(growable: false),
                ),
              ),
            ],
          ),
        );
    }
  }

  Widget _buildToolRail() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
      child: LiquidGlass(
        borderRadius: 26,
        blur: 20,
        thickness: 14,
        interactive: false,
        padding: const EdgeInsets.all(6),
        child: GlassSegmented<EditorTool>(
          segments: EditorTool.values,
          selected: _tool,
          labelBuilder: (EditorTool t) => switch (t) {
            EditorTool.adjust => 'Adjust',
            EditorTool.filters => 'Filters',
            EditorTool.markup => 'Markup',
            EditorTool.transform => 'Crop',
          },
          iconBuilder: (EditorTool t) => switch (t) {
            EditorTool.adjust => Icons.tune_rounded,
            EditorTool.filters => Icons.auto_fix_high_rounded,
            EditorTool.markup => Icons.brush_rounded,
            EditorTool.transform => Icons.crop_rotate_rounded,
          },
          onChanged: (EditorTool t) => setState(() => _tool = t),
        ),
      ),
    );
  }
}

class _MarkupPainter extends CustomPainter {
  _MarkupPainter({required this.state, this.selectedTextIndex});
  final EditorState state;
  final int? selectedTextIndex;

  @override
  void paint(Canvas canvas, Size size) {
    paintMarkup(
      canvas,
      size,
      state,
      selectedTextIndex: selectedTextIndex,
    );
  }

  @override
  bool shouldRepaint(_MarkupPainter oldDelegate) =>
      oldDelegate.state != state ||
      oldDelegate.selectedTextIndex != selectedTextIndex;
}

class _NormClipper extends CustomClipper<Rect> {
  _NormClipper(this.norm);
  final Rect norm;

  @override
  Rect getClip(Size size) => Rect.fromLTRB(
        norm.left * size.width,
        norm.top * size.height,
        norm.right * size.width,
        norm.bottom * size.height,
      );

  @override
  bool shouldReclip(_NormClipper oldClipper) => oldClipper.norm != norm;
}
