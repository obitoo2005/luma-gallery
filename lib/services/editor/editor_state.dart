import 'dart:ui' show Color, Offset;

import 'package:flutter/foundation.dart';

import '../rust/rust_engine.dart' show Adjustments;

/// Tools shown in the editor's bottom rail.
enum EditorTool { adjust, filters, markup, transform }

/// Adjustment values mirroring `shaders/editor_preview.frag` and the Rust
/// `Adjustments` struct. Every value is in the same range the shader expects.
@immutable
class EditorAdjustValues {
  const EditorAdjustValues({
    this.exposure = 0,
    this.contrast = 0,
    this.brightness = 0,
    this.highlights = 0,
    this.shadows = 0,
    this.saturation = 0,
    this.vibrance = 0,
    this.temperature = 0,
    this.tint = 0,
    this.fade = 0,
    this.vignette = 0,
    this.grain = 0,
    this.blur = 0,
    this.sharpen = 0,
    this.clarity = 0,
  });

  // -1..1 (bipolar)
  final double exposure;
  final double contrast;
  final double brightness;
  final double highlights;
  final double shadows;
  final double saturation;
  final double vibrance;
  final double temperature;
  final double tint;

  // 0..1 (unipolar)
  final double fade;
  final double vignette;
  final double grain;
  final double blur;
  final double sharpen;
  final double clarity;

  bool get isDefault =>
      exposure.abs() < 1e-6 &&
      contrast.abs() < 1e-6 &&
      brightness.abs() < 1e-6 &&
      highlights.abs() < 1e-6 &&
      shadows.abs() < 1e-6 &&
      saturation.abs() < 1e-6 &&
      vibrance.abs() < 1e-6 &&
      temperature.abs() < 1e-6 &&
      tint.abs() < 1e-6 &&
      fade.abs() < 1e-6 &&
      vignette.abs() < 1e-6 &&
      grain.abs() < 1e-6 &&
      blur.abs() < 1e-6 &&
      sharpen.abs() < 1e-6 &&
      clarity.abs() < 1e-6;

  EditorAdjustValues copyWith({
    double? exposure,
    double? contrast,
    double? brightness,
    double? highlights,
    double? shadows,
    double? saturation,
    double? vibrance,
    double? temperature,
    double? tint,
    double? fade,
    double? vignette,
    double? grain,
    double? blur,
    double? sharpen,
    double? clarity,
  }) {
    return EditorAdjustValues(
      exposure: exposure ?? this.exposure,
      contrast: contrast ?? this.contrast,
      brightness: brightness ?? this.brightness,
      highlights: highlights ?? this.highlights,
      shadows: shadows ?? this.shadows,
      saturation: saturation ?? this.saturation,
      vibrance: vibrance ?? this.vibrance,
      temperature: temperature ?? this.temperature,
      tint: tint ?? this.tint,
      fade: fade ?? this.fade,
      vignette: vignette ?? this.vignette,
      grain: grain ?? this.grain,
      blur: blur ?? this.blur,
      sharpen: sharpen ?? this.sharpen,
      clarity: clarity ?? this.clarity,
    );
  }

  Adjustments toRust({
    int rotationDegrees = 0,
    double straightenDegrees = 0,
    bool flipHorizontal = false,
    bool flipVertical = false,
    double cropLeft = 0,
    double cropTop = 0,
    double cropRight = 1,
    double cropBottom = 1,
    double grainSeed = 0,
  }) {
    return Adjustments(
      exposure: exposure,
      contrast: contrast,
      brightness: brightness,
      highlights: highlights,
      shadows: shadows,
      saturation: saturation,
      vibrance: vibrance,
      temperature: temperature,
      tint: tint,
      fade: fade,
      vignette: vignette,
      grain: grain,
      blur: blur,
      sharpen: sharpen,
      clarity: clarity,
      rotationDegrees: rotationDegrees,
      straightenDegrees: straightenDegrees,
      flipHorizontal: flipHorizontal,
      flipVertical: flipVertical,
      cropLeft: cropLeft,
      cropTop: cropTop,
      cropRight: cropRight,
      cropBottom: cropBottom,
      grainSeed: grainSeed,
    );
  }
}

/// One freehand markup stroke in normalised image coordinates.
@immutable
class DrawStroke {
  const DrawStroke({
    required this.points,
    required this.color,
    this.width = 0.006,
  });

  final List<Offset> points;
  final Color color;

  /// Stroke width as a fraction of the image width.
  final double width;

  DrawStroke extend(Offset point) => DrawStroke(
        points: <Offset>[...points, point],
        color: color,
        width: width,
      );
}

/// One text overlay in normalised image coordinates.
@immutable
class TextOverlay {
  const TextOverlay({
    required this.text,
    required this.position,
    required this.color,
    this.size = 0.065,
  });

  final String text;
  final Offset position;
  final Color color;

  /// Font size as a fraction of the image width.
  final double size;

  TextOverlay copyWith({String? text, Offset? position, Color? color, double? size}) {
    return TextOverlay(
      text: text ?? this.text,
      position: position ?? this.position,
      color: color ?? this.color,
      size: size ?? this.size,
    );
  }
}

/// Complete editable state of one editor session.
@immutable
class EditorState {
  const EditorState({
    this.adjust = const EditorAdjustValues(),
    this.presetId = 'original',
    this.rotationDegrees = 0,
    this.straightenDegrees = 0,
    this.flipHorizontal = false,
    this.flipVertical = false,
    this.cropLeft = 0,
    this.cropTop = 0,
    this.cropRight = 1,
    this.cropBottom = 1,
    this.strokes = const <DrawStroke>[],
    this.texts = const <TextOverlay>[],
    this.watermark = false,
    this.watermarkText = 'Luma',
  });

  final EditorAdjustValues adjust;
  final String presetId;
  final int rotationDegrees;
  final double straightenDegrees;
  final bool flipHorizontal;
  final bool flipVertical;
  final double cropLeft;
  final double cropTop;
  final double cropRight;
  final double cropBottom;
  final List<DrawStroke> strokes;
  final List<TextOverlay> texts;
  final bool watermark;
  final String watermarkText;

  bool get hasMarkup =>
      strokes.isNotEmpty ||
      texts.isNotEmpty ||
      (watermark && watermarkText.trim().isNotEmpty);

  bool get hasCrop =>
      cropLeft > 0.0001 ||
      cropTop > 0.0001 ||
      cropRight < 0.9999 ||
      cropBottom < 0.9999;

  bool get hasTransform =>
      rotationDegrees % 360 != 0 ||
      straightenDegrees.abs() > 0.001 ||
      flipHorizontal ||
      flipVertical ||
      hasCrop;

  bool get hasEdits => hasTransform || !adjust.isDefault || hasMarkup;

  EditorState copyWith({
    EditorAdjustValues? adjust,
    String? presetId,
    int? rotationDegrees,
    double? straightenDegrees,
    bool? flipHorizontal,
    bool? flipVertical,
    double? cropLeft,
    double? cropTop,
    double? cropRight,
    double? cropBottom,
    List<DrawStroke>? strokes,
    List<TextOverlay>? texts,
    bool? watermark,
    String? watermarkText,
  }) {
    return EditorState(
      adjust: adjust ?? this.adjust,
      presetId: presetId ?? this.presetId,
      rotationDegrees: rotationDegrees ?? this.rotationDegrees,
      straightenDegrees: straightenDegrees ?? this.straightenDegrees,
      flipHorizontal: flipHorizontal ?? this.flipHorizontal,
      flipVertical: flipVertical ?? this.flipVertical,
      cropLeft: cropLeft ?? this.cropLeft,
      cropTop: cropTop ?? this.cropTop,
      cropRight: cropRight ?? this.cropRight,
      cropBottom: cropBottom ?? this.cropBottom,
      strokes: strokes ?? this.strokes,
      texts: texts ?? this.texts,
      watermark: watermark ?? this.watermark,
      watermarkText: watermarkText ?? this.watermarkText,
    );
  }

  EditorState applyAdjustment(EditorAdjustValues next) =>
      copyWith(adjust: next, presetId: 'custom');

  EditorState applyPreset(FilterPreset preset) =>
      copyWith(adjust: preset.values, presetId: preset.id);

  /// Adjustments for the Rust exporter, including transform + crop.
  Adjustments toRust() => adjust.toRust(
        rotationDegrees: rotationDegrees,
        straightenDegrees: straightenDegrees,
        flipHorizontal: flipHorizontal,
        flipVertical: flipVertical,
        cropLeft: cropLeft,
        cropTop: cropTop,
        cropRight: cropRight,
        cropBottom: cropBottom,
      );
}

@immutable
class FilterPreset {
  const FilterPreset({
    required this.id,
    required this.name,
    required this.values,
    required this.swatch,
  });

  final String id;
  final String name;
  final EditorAdjustValues values;
  final Color swatch;
}

/// A small curated set of looks built purely from shader adjustments so the
/// live preview matches the Rust export exactly.
const List<FilterPreset> kFilterPresets = <FilterPreset>[
  FilterPreset(
    id: 'original',
    name: 'Original',
    values: EditorAdjustValues(),
    swatch: Color(0xFF8E8E93),
  ),
  FilterPreset(
    id: 'vivid',
    name: 'Vivid',
    values: EditorAdjustValues(
      contrast: 0.1,
      saturation: 0.26,
      vibrance: 0.36,
      clarity: 0.18,
    ),
    swatch: Color(0xFFFF375F),
  ),
  FilterPreset(
    id: 'mono',
    name: 'Mono',
    values: EditorAdjustValues(
      contrast: 0.12,
      saturation: -1,
    ),
    swatch: Color(0xFF6E6E73),
  ),
  FilterPreset(
    id: 'noir',
    name: 'Noir',
    values: EditorAdjustValues(
      contrast: 0.34,
      saturation: -1,
      shadows: -0.18,
      clarity: 0.2,
    ),
    swatch: Color(0xFF1C1C1E),
  ),
  FilterPreset(
    id: 'warm',
    name: 'Warm',
    values: EditorAdjustValues(
      temperature: 0.38,
      tint: 0.06,
      vibrance: 0.16,
      brightness: 0.04,
    ),
    swatch: Color(0xFFFF9F0A),
  ),
  FilterPreset(
    id: 'cool',
    name: 'Cool',
    values: EditorAdjustValues(
      temperature: -0.38,
      tint: -0.04,
      saturation: 0.08,
      contrast: 0.04,
    ),
    swatch: Color(0xFF64D2FF),
  ),
  FilterPreset(
    id: 'film',
    name: 'Film',
    values: EditorAdjustValues(
      contrast: -0.08,
      fade: 0.32,
      grain: 0.22,
      temperature: 0.14,
      saturation: -0.12,
    ),
    swatch: Color(0xFFBF9B6F),
  ),
  FilterPreset(
    id: 'dramatic',
    name: 'Dramatic',
    values: EditorAdjustValues(
      contrast: 0.36,
      shadows: -0.2,
      highlights: -0.12,
      clarity: 0.3,
      vibrance: 0.18,
      vignette: 0.32,
    ),
    swatch: Color(0xFF5E5CE6),
  ),
];
