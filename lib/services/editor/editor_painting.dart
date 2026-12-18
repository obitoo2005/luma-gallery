import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

import 'editor_state.dart';

/// Shared markup renderer used by both the on-screen preview painter and the
/// off-screen export compositor, so strokes and text land in the same place.
void paintMarkup(
  Canvas canvas,
  Size size,
  EditorState state, {
  bool includeWatermark = true,
  int? selectedTextIndex,
}) {
  for (final DrawStroke stroke in state.strokes) {
    if (stroke.points.isEmpty) continue;
    final Path path = Path();
    Offset p0 = Offset(
      stroke.points.first.dx * size.width,
      stroke.points.first.dy * size.height,
    );
    path.moveTo(p0.dx, p0.dy);
    if (stroke.points.length == 1) {
      path.lineTo(p0.dx + 0.01, p0.dy + 0.01);
    } else {
      for (int i = 1; i < stroke.points.length; i++) {
        final Offset p = stroke.points[i];
        path.lineTo(p.dx * size.width, p.dy * size.height);
      }
    }
    final Paint paint = Paint()
      ..color = stroke.color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = math.max(1.5, stroke.width * size.width)
      ..isAntiAlias = true;
    canvas.drawPath(path, paint);
  }

  for (int i = 0; i < state.texts.length; i++) {
    final TextOverlay overlay = state.texts[i];
    if (overlay.text.trim().isEmpty) continue;
    final double width = size.width;
    final TextPainter painter = TextPainter(
      text: TextSpan(
        text: overlay.text,
        style: TextStyle(
          color: overlay.color,
          fontSize: math.max(10, overlay.size * width),
          fontWeight: FontWeight.w700,
          height: 1.1,
          shadows: const <Shadow>[
            Shadow(color: Color(0x99000000), blurRadius: 6, offset: Offset(0, 2)),
          ],
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 4,
    )..layout(maxWidth: width * 0.92);
    final Offset pos = Offset(
      overlay.position.dx * size.width,
      overlay.position.dy * size.height,
    );
    canvas.save();
    // Keep overlays inside the frame when dragged near the edges.
    final double x = pos.dx.clamp(0.0, math.max(0.0, width - painter.width));
    final double y = pos.dy.clamp(0.0, math.max(0.0, size.height - painter.height));
    canvas.translate(x, y);
    painter.paint(canvas, Offset.zero);
    if (selectedTextIndex == i) {
      final Rect box = Rect.fromLTWH(
        -6,
        -6,
        painter.width + 12,
        painter.height + 12,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(box, const Radius.circular(8)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = const Color(0xCCFFFFFF),
      );
    }
    canvas.restore();
    painter.dispose();
  }

  if (includeWatermark && state.watermark && state.watermarkText.trim().isNotEmpty) {
    final double fontSize = math.max(10, 0.034 * size.width);
    final TextPainter painter = TextPainter(
      text: TextSpan(
        text: state.watermarkText.trim(),
        style: TextStyle(
          color: const Color(0xB3FFFFFF),
          fontSize: fontSize,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.4,
          shadows: const <Shadow>[
            Shadow(color: Color(0x80000000), blurRadius: 4, offset: Offset(0, 1)),
          ],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: size.width * 0.8);
    final double margin = size.width * 0.028;
    painter.paint(
      canvas,
      Offset(
        size.width - painter.width - margin,
        size.height - painter.height - margin,
      ),
    );
    painter.dispose();
  }
}

/// Renders source image + transform + optional shader adjustments.
class EditorCanvasPainter extends CustomPainter {
  EditorCanvasPainter({
    required this.image,
    required this.adjust,
    required this.shader,
    required this.seed,
    this.repaintTick = 0,
  });

  final ui.Image image;
  final EditorAdjustValues adjust;
  final ui.FragmentShader? shader;
  final double seed;
  final int repaintTick;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect rect = Offset.zero & size;
    final ui.FragmentShader? s = shader;
    if (s != null) {
      final double w = math.max(1, size.width);
      final double h = math.max(1, size.height);
      s
        ..setFloat(0, w)
        ..setFloat(1, h)
        ..setFloat(2, adjust.exposure)
        ..setFloat(3, adjust.contrast)
        ..setFloat(4, adjust.brightness)
        ..setFloat(5, adjust.highlights)
        ..setFloat(6, adjust.shadows)
        ..setFloat(7, adjust.saturation)
        ..setFloat(8, adjust.vibrance)
        ..setFloat(9, adjust.temperature)
        ..setFloat(10, adjust.tint)
        ..setFloat(11, adjust.fade)
        ..setFloat(12, adjust.vignette)
        ..setFloat(13, adjust.grain)
        ..setFloat(14, adjust.blur)
        ..setFloat(15, adjust.sharpen)
        ..setFloat(16, adjust.clarity)
        ..setFloat(17, seed)
        ..setImageSampler(0, image);
      final Paint paint = Paint()
        ..isAntiAlias = true
        ..shader = s;
      canvas.drawRect(rect, paint);
      return;
    }
    final Paint paint = Paint()
      ..isAntiAlias = true
      ..filterQuality = FilterQuality.medium
      ..colorFilter = ColorFilter.matrix(_fallbackMatrix(adjust));
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      rect,
      paint,
    );
  }

  /// A compact matrix approximation for devices without fragment-shader
  /// support. The Rust export still applies the full pipeline.
  static List<double> _fallbackMatrix(EditorAdjustValues a) {
    final double exposureGain = math.pow(2, a.exposure * 1.35).toDouble();
    final double contrast = 1 + a.contrast * 0.9;
    final double sat = 1 + a.saturation;
    final double bright = (a.brightness * 0.22 + a.fade * 0.13) * 255;
    final double t = contrast * exposureGain;
    // Luma weights (Rec.709).
    const double lr = 0.2126, lg = 0.7152, lb = 0.0722;
    final double sr = (1 - sat) * lr;
    final double sg = (1 - sat) * lg;
    final double sb = (1 - sat) * lb;
    // Temperature shifts red up and blue down.
    final double tr = a.temperature * 0.075 * 255;
    final double tb = -a.temperature * 0.075 * 255;
    final double tg = a.tint * 0.06 * 255;
    final double offset = (0.5 - 0.5 * contrast) * 255 + bright;
    return <double>[
      t * (sat + sr), t * sg, t * sb, 0, offset + tr,
      t * sr, t * (sat + sg), t * sb, 0, offset + tg,
      t * sr, t * sg, t * (sat + sb), 0, offset + tb,
      0, 0, 0, 1, 0,
    ];
  }

  @override
  bool shouldRepaint(EditorCanvasPainter oldDelegate) =>
      oldDelegate.image != image ||
      oldDelegate.shader != shader ||
      oldDelegate.seed != seed ||
      oldDelegate.repaintTick != repaintTick ||
      oldDelegate.adjust != adjust;
}

/// Normalised crop overlay with four corner handles. Empty when
/// [rect] is null.
class CropSelectionPainter extends CustomPainter {
  const CropSelectionPainter({
    required this.rect,
    required this.dimColor,
    required this.borderColor,
  });

  final Rect? rect;
  final Color dimColor;
  final Color borderColor;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect? r = rect;
    if (r == null) return;
    final Rect crop = Rect.fromLTRB(
      r.left * size.width,
      r.top * size.height,
      r.right * size.width,
      r.bottom * size.height,
    );
    final Path outside = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addRect(crop);
    canvas.drawPath(outside, Paint()..color = dimColor);

    final Paint border = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = borderColor;
    canvas.drawRect(crop, border);

    // Rule-of-thirds grid.
    final Paint grid = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = borderColor.withValues(alpha: 0.55);
    for (int i = 1; i <= 2; i++) {
      final double x = crop.left + crop.width * i / 3;
      final double y = crop.top + crop.height * i / 3;
      canvas.drawLine(Offset(x, crop.top), Offset(x, crop.bottom), grid);
      canvas.drawLine(Offset(crop.left, y), Offset(crop.right, y), grid);
    }

    // Corner handles.
    const double arm = 22;
    final Paint handle = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..color = borderColor;
    void corner(Offset c, double sx, double sy) {
      canvas.drawLine(c, c + Offset(arm * sx, 0), handle);
      canvas.drawLine(c, c + Offset(0, arm * sy), handle);
    }

    corner(crop.topLeft, 1, 1);
    corner(crop.topRight, -1, 1);
    corner(crop.bottomLeft, 1, -1);
    corner(crop.bottomRight, -1, -1);
  }

  @override
  bool shouldRepaint(CropSelectionPainter oldDelegate) =>
      oldDelegate.rect != rect ||
      oldDelegate.borderColor != borderColor ||
      oldDelegate.dimColor != dimColor;
}
