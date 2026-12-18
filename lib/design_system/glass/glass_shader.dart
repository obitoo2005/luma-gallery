import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../data/settings/app_settings.dart';

/// Loads and owns the compiled fragment programs. Loading happens once at
/// startup; a failure never crashes the app — it degrades to the fallback.
class ShaderLibrary {
  ShaderLibrary._();

  static ui.FragmentProgram? _glassProgram;
  static ui.FragmentProgram? _editorProgram;
  static bool _glassAvailable = false;
  static bool _editorAvailable = false;
  static bool _loaded = false;

  static bool get glassAvailable => _glassAvailable;
  static bool get editorAvailable => _editorAvailable;
  static ui.FragmentProgram? get glassProgram => _glassProgram;
  static ui.FragmentProgram? get editorProgram => _editorProgram;

  static Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    if (kIsWeb) return;
    try {
      _glassProgram =
          await ui.FragmentProgram.fromAsset('shaders/liquid_glass.frag');
      _glassAvailable = ui.ImageFilter.isShaderFilterSupported;
    } catch (error, stack) {
      _glassAvailable = false;
      debugPrint('Luma: liquid glass shader unavailable: $error\n$stack');
    }
    try {
      _editorProgram =
          await ui.FragmentProgram.fromAsset('shaders/editor_preview.frag');
      _editorAvailable = true;
    } catch (error, stack) {
      _editorAvailable = false;
      debugPrint('Luma: editor shader unavailable: $error\n$stack');
    }
  }

  /// Creates a configured shader for an ImageFilter. Returns null when the
  /// shader path is unavailable so callers can use the blur fallback.
  static ui.FragmentShader? createGlassShader({
    required ui.Size size,
    required double radius,
    required double thickness,
    required double blur,
    required double refraction,
    required double dispersion,
    required double fresnel,
    required ui.Offset pointer,
    required double pointerStrength,
    required double quality,
    required double tint,
    required ui.Color tintColor,
    double time = 0,
  }) {
    final ui.FragmentProgram? program = _glassProgram;
    if (program == null || !_glassAvailable) return null;
    if (size.isEmpty) return null;
    try {
      final ui.FragmentShader shader = program.fragmentShader();
      // Indices follow the float uniform declaration order. The engine owns
      // slots 0-1 (uSize) for image filters, so configuration starts at 2.
      shader
        ..setFloat(2, size.width)
        ..setFloat(3, size.height)
        ..setFloat(4, radius)
        ..setFloat(5, thickness)
        ..setFloat(6, blur)
        ..setFloat(7, refraction)
        ..setFloat(8, dispersion)
        ..setFloat(9, fresnel)
        ..setFloat(10, pointer.dx)
        ..setFloat(11, pointer.dy)
        ..setFloat(12, pointerStrength)
        ..setFloat(13, time)
        ..setFloat(14, quality)
        ..setFloat(15, tint)
        ..setFloat(16, tintColor.r)
        ..setFloat(17, tintColor.g)
        ..setFloat(18, tintColor.b)
        ..setFloat(19, tintColor.a);
      return shader;
    } catch (error) {
      debugPrint('Luma: failed to configure glass shader: $error');
      return null;
    }
  }
}

/// Resolves the user preference plus device capability into a concrete level.
class GlassQualityResolver {
  const GlassQualityResolver({
    required this.preference,
    required this.shaderSupported,
    required this.sdkInt,
    required this.batterySaver,
  });

  final GlassQuality preference;
  final bool shaderSupported;
  final int sdkInt;
  final bool batterySaver;

  bool get usesShader => shaderSupported && resolved != GlassQuality.disabled;

  GlassQuality get resolved {
    if (!shaderSupported) return GlassQuality.disabled;
    if (preference != GlassQuality.auto) {
      if (batterySaver &&
          (preference == GlassQuality.high ||
              preference == GlassQuality.balanced)) {
        return GlassQuality.low;
      }
      return preference;
    }
    if (batterySaver) return GlassQuality.low;
    if (sdkInt >= 33) return GlassQuality.high;
    if (sdkInt >= 31) return GlassQuality.balanced;
    return GlassQuality.low;
  }

  /// Shader quality uniform: 0 low, 1 balanced, 2 high.
  double get shaderQuality => switch (resolved) {
        GlassQuality.high => 2,
        GlassQuality.balanced => 1,
        GlassQuality.low => 0,
        _ => 0,
      };

  int get tapCount => switch (resolved) {
        GlassQuality.high => 16,
        GlassQuality.balanced => 10,
        _ => 4,
      };
}

/// Cached device facts used by quality and performance decisions.
class DeviceProfile {
  const DeviceProfile({
    this.sdkInt = 29,
    this.totalRamMb = 4096,
    this.isLowRamDevice = false,
    this.model = 'Android',
    this.manufacturer = 'Android',
  });

  final int sdkInt;
  final int totalRamMb;
  final bool isLowRamDevice;
  final String model;
  final String manufacturer;

  static DeviceProfile? _cached;

  static DeviceProfile get current => _cached ?? const DeviceProfile();

  static Future<DeviceProfile> load() async {
    if (_cached != null) return _cached!;
    if (kIsWeb) return _cached = const DeviceProfile();
    try {
      final Map<Object?, Object?>? raw = await const MethodChannel(
        'com.luma.gallery/platform',
      ).invokeMapMethod<Object?, Object?>('getDeviceProfile');
      if (raw != null) {
        _cached = DeviceProfile(
          sdkInt: (raw['sdkInt'] as num?)?.toInt() ?? 29,
          totalRamMb: (raw['totalRamMb'] as num?)?.toInt() ?? 4096,
          isLowRamDevice: raw['isLowRamDevice'] == true,
          model: raw['model'] as String? ?? 'Android',
          manufacturer: raw['manufacturer'] as String? ?? 'Android',
        );
      }
    } catch (error) {
      debugPrint('Luma: device profile unavailable: $error');
    }
    return _cached ??= const DeviceProfile();
  }
}
