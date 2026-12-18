import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/settings/app_settings.dart';
import '../../data/settings/settings_repository.dart';
import '../theme/luma_colors.dart';
import 'glass_shader.dart';

/// Resolved glass level for the current device + settings.
final glassResolutionProvider = Provider<GlassQualityResolver>((Ref ref) {
  final AppSettings settings = ref.watch(settingsProvider);
  final DeviceProfile profile = DeviceProfile.current;
  return GlassQualityResolver(
    preference: settings.glassQuality,
    shaderSupported: ShaderLibrary.glassAvailable,
    sdkInt: profile.sdkInt,
    batterySaver: settings.batterySaver,
  );
});

/// The Liquid Glass surface. Uses an Impeller fragment shader that samples and
/// refracts the live backdrop; falls back to a translucent blur or flat surface
/// when shaders are unavailable or disabled.
class LiquidGlass extends ConsumerStatefulWidget {
  const LiquidGlass({
    super.key,
    required this.child,
    this.borderRadius = 28,
    this.padding = EdgeInsets.zero,
    this.tint,
    this.blur = 22,
    this.thickness = 16,
    this.refraction = 0.6,
    this.dispersion = 0.08,
    this.fresnel = 0.85,
    this.interactive = true,
    this.forceFallback = false,
    this.shadows = true,
    this.semanticLabel,
  });

  final Widget child;
  final double borderRadius;
  final EdgeInsetsGeometry padding;

  /// Optional explicit tint; defaults to the adaptive theme glass tint.
  final Color? tint;
  final double blur;
  final double thickness;
  final double refraction;
  final double dispersion;
  final double fresnel;
  final bool interactive;

  /// Useful in tests and in widgets rendered over non-photo surfaces.
  final bool forceFallback;
  final bool shadows;
  final String? semanticLabel;

  @override
  ConsumerState<LiquidGlass> createState() => _LiquidGlassState();
}

class _LiquidGlassState extends ConsumerState<LiquidGlass>
    with SingleTickerProviderStateMixin {
  late final AnimationController _strength = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
    reverseDuration: const Duration(milliseconds: 520),
  );
  Offset _pointer = const Offset(-1, -1);
  int _activePointers = 0;

  @override
  void dispose() {
    _strength.dispose();
    super.dispose();
  }

  void _onDown(PointerDownEvent event) {
    _activePointers++;
    setState(() => _pointer = event.localPosition);
    _strength.forward();
  }

  void _onMove(PointerMoveEvent event) {
    if (_activePointers == 0) return;
    setState(() => _pointer = event.localPosition);
  }

  void _onEnd(PointerEvent event) {
    _activePointers = (_activePointers - 1).clamp(0, 8);
    if (_activePointers == 0) _strength.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final LumaColors luma = context.lumaColors;
    final GlassQualityResolver resolver = ref.watch(glassResolutionProvider);
    final bool reduceMotion = ref.watch(reducedMotionProvider);
    final GlassQuality resolved = resolver.resolved;
    final Color tint = widget.tint ?? luma.glassTint;

    final BorderRadius radius = BorderRadius.circular(widget.borderRadius);

    Widget content = Padding(padding: widget.padding, child: widget.child);

    final Widget surface;
    if (widget.forceFallback ||
        !resolver.usesShader ||
        resolved == GlassQuality.disabled) {
      // No backdrop filter at all when disabled: a calm flat surface.
      if (resolved == GlassQuality.disabled || widget.forceFallback) {
        surface = DecoratedBox(
          decoration: BoxDecoration(
            color: luma.isDark
                ? luma.surface.withValues(alpha: 0.94)
                : luma.surface.withValues(alpha: 0.96),
            borderRadius: radius,
          ),
          child: content,
        );
      } else {
        surface = _BlurFallback(
          radius: radius,
          tint: tint,
          blur: widget.blur,
          child: content,
        );
      }
    } else {
      surface = _ShaderGlass(
        radius: radius,
        tint: tint,
        blur: widget.blur,
        thickness: widget.thickness,
        refraction: widget.refraction,
        dispersion: resolved == GlassQuality.low ? 0 : widget.dispersion,
        fresnel: widget.fresnel,
        level: resolved,
        pointer: _pointer,
        strength: _strength,
        reduceMotion: reduceMotion,
        child: content,
      );
    }

    Widget result = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: widget.shadows && resolved != GlassQuality.disabled
            ? <BoxShadow>[
                BoxShadow(
                  color: Colors.black.withValues(alpha: luma.isDark ? 0.34 : 0.10),
                  blurRadius: 28,
                  offset: const Offset(0, 10),
                  spreadRadius: -6,
                ),
                BoxShadow(
                  color: Colors.black.withValues(alpha: luma.isDark ? 0.18 : 0.05),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: surface,
    );

    if (widget.interactive) {
      result = Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: _onDown,
        onPointerMove: _onMove,
        onPointerUp: _onEnd,
        onPointerCancel: _onEnd,
        child: result,
      );
    }

    if (widget.semanticLabel != null) {
      result = Semantics(container: true, label: widget.semanticLabel, child: result);
    }
    return result;
  }
}

class _ShaderGlass extends StatelessWidget {
  const _ShaderGlass({
    required this.radius,
    required this.tint,
    required this.blur,
    required this.thickness,
    required this.refraction,
    required this.dispersion,
    required this.fresnel,
    required this.level,
    required this.pointer,
    required this.strength,
    required this.reduceMotion,
    required this.child,
  });

  final BorderRadius radius;
  final Color tint;
  final double blur;
  final double thickness;
  final double refraction;
  final double dispersion;
  final double fresnel;
  final GlassQuality level;
  final Offset pointer;
  final AnimationController strength;
  final bool reduceMotion;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final LumaColors luma = context.lumaColors;
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final Size size = Size(constraints.maxWidth, constraints.maxHeight);
        return AnimatedBuilder(
          animation: strength,
          builder: (BuildContext context, Widget? _) {
            final double effect =
                reduceMotion ? 0 : Curves.easeOutCubic.transform(strength.value);
            final ui.FragmentShader? shader =
                ShaderLibrary.createGlassShader(
              size: size,
              radius: radius.topLeft.x,
              thickness: thickness,
              blur: switch (level) {
                GlassQuality.high => blur,
                GlassQuality.balanced => blur * 0.8,
                _ => blur * 0.55,
              },
              refraction: refraction,
              dispersion: dispersion,
              fresnel: fresnel,
              pointer: pointer,
              pointerStrength: effect,
              quality: switch (level) {
                GlassQuality.high => 2,
                GlassQuality.balanced => 1,
                _ => 0,
              },
              tint: luma.isDark ? -0.025 : 0.015,
              tintColor: tint,
            );

            ui.ImageFilter filter;
            if (shader != null) {
              try {
                filter = ui.ImageFilter.shader(shader);
              } catch (error) {
                debugPrint('Luma: shader filter failed, using blur: $error');
                filter = ui.ImageFilter.blur(
                  sigmaX: blur * 0.7,
                  sigmaY: blur * 0.7,
                  tileMode: TileMode.mirror,
                );
              }
            } else {
              filter = ui.ImageFilter.blur(
                sigmaX: blur * 0.7,
                sigmaY: blur * 0.7,
                tileMode: TileMode.mirror,
              );
            }

            return ClipRRect(
              borderRadius: radius,
              child: BackdropFilter(
                filter: filter,
                child: Stack(
                  fit: StackFit.passthrough,
                  children: <Widget>[
                    child,
                    Positioned.fill(
                      child: IgnorePointer(
                        child: CustomPaint(
                          painter: GlassRimPainter(
                            radius: radius.topLeft.x,
                            highlight: luma.glassHighlight,
                            border: luma.glassBorder,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _BlurFallback extends StatelessWidget {
  const _BlurFallback({
    required this.radius,
    required this.tint,
    required this.blur,
    required this.child,
  });

  final BorderRadius radius;
  final Color tint;
  final double blur;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final LumaColors luma = context.lumaColors;
    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: blur * 0.7, sigmaY: blur * 0.7),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[
                Color.alphaBlend(Colors.white.withValues(alpha: 0.10), tint),
                tint,
              ],
            ),
          ),
          child: Stack(
            fit: StackFit.passthrough,
            children: <Widget>[
              child,
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: GlassRimPainter(
                      radius: radius.topLeft.x,
                      highlight: luma.glassHighlight,
                      border: luma.glassBorder,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Paints the crisp optical rim: a bright top-left arc fading into a soft
/// border, plus a faint inner bevel.
class GlassRimPainter extends CustomPainter {
  const GlassRimPainter({
    required this.radius,
    required this.highlight,
    required this.border,
  });

  final double radius;
  final Color highlight;
  final Color border;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final RRect rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final Rect rect = Offset.zero & size;
    final Paint rim = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: <Color>[
          highlight,
          border,
          border.withValues(alpha: border.a * 0.4),
        ],
        stops: const <double>[0.0, 0.45, 1.0],
      ).createShader(rect);
    canvas.drawRRect(rrect.deflate(0.55), rim);

    // Inner bevel on the top edge catches the light.
    final Paint bevel = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[
          highlight.withValues(alpha: highlight.a * 0.55),
          highlight.withValues(alpha: 0),
        ],
      ).createShader(rect);
    canvas.drawRRect(rrect.deflate(2.2), bevel);
  }

  @override
  bool shouldRepaint(GlassRimPainter oldDelegate) =>
      oldDelegate.radius != radius ||
      oldDelegate.highlight != highlight ||
      oldDelegate.border != border;
}
