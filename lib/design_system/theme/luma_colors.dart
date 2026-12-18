import 'package:material_ui/material_ui.dart';

/// Design tokens for Luma Gallery. A restrained neutral palette with one
/// accent, an 8pt spacing grid and rounded geometry throughout.
@immutable
class LumaColors extends ThemeExtension<LumaColors> {
  const LumaColors({
    required this.background,
    required this.surface,
    required this.surfaceElevated,
    required this.textPrimary,
    required this.textSecondary,
    required this.divider,
    required this.accent,
    required this.danger,
    required this.glassTint,
    required this.glassBorder,
    required this.glassHighlight,
    required this.scrim,
    required this.isDark,
  });

  final Color background;
  final Color surface;
  final Color surfaceElevated;
  final Color textPrimary;
  final Color textSecondary;
  final Color divider;
  final Color accent;
  final Color danger;
  final Color glassTint;
  final Color glassBorder;
  final Color glassHighlight;
  final Color scrim;
  final bool isDark;

  static const LumaColors light = LumaColors(
    background: Color(0xFFF8F9FB),
    surface: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFFFFFFF),
    textPrimary: Color(0xFF171719),
    textSecondary: Color(0xFF74747D),
    divider: Color(0x14000000),
    accent: Color(0xFF007AFF),
    danger: Color(0xFFE5484D),
    glassTint: Color(0x66FFFFFF),
    glassBorder: Color(0x66FFFFFF),
    glassHighlight: Color(0xCCFFFFFF),
    scrim: Color(0x66000000),
    isDark: false,
  );

  static const LumaColors dark = LumaColors(
    background: Color(0xFF0B0B0D),
    surface: Color(0xFF17171A),
    surfaceElevated: Color(0xFF1F1F23),
    textPrimary: Color(0xFFF5F5F7),
    textSecondary: Color(0xFF929299),
    divider: Color(0x1FFFFFFF),
    accent: Color(0xFF0A84FF),
    danger: Color(0xFFFF6369),
    glassTint: Color(0x4D000000),
    glassBorder: Color(0x33FFFFFF),
    glassHighlight: Color(0x80FFFFFF),
    scrim: Color(0x99000000),
    isDark: true,
  );

  static const LumaColors amoled = LumaColors(
    background: Color(0xFF000000),
    surface: Color(0xFF101010),
    surfaceElevated: Color(0xFF171717),
    textPrimary: Color(0xFFFFFFFF),
    textSecondary: Color(0xFF9A9AA0),
    divider: Color(0x1FFFFFFF),
    accent: Color(0xFF0A84FF),
    danger: Color(0xFFFF6369),
    glassTint: Color(0x59000000),
    glassBorder: Color(0x2EFFFFFF),
    glassHighlight: Color(0x80FFFFFF),
    scrim: Color(0xCC000000),
    isDark: true,
  );

  LumaColors withAccent(Color color) => copyWith(accent: color);

  @override
  LumaColors copyWith({
    Color? background,
    Color? surface,
    Color? surfaceElevated,
    Color? textPrimary,
    Color? textSecondary,
    Color? divider,
    Color? accent,
    Color? danger,
    Color? glassTint,
    Color? glassBorder,
    Color? glassHighlight,
    Color? scrim,
    bool? isDark,
  }) {
    return LumaColors(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      divider: divider ?? this.divider,
      accent: accent ?? this.accent,
      danger: danger ?? this.danger,
      glassTint: glassTint ?? this.glassTint,
      glassBorder: glassBorder ?? this.glassBorder,
      glassHighlight: glassHighlight ?? this.glassHighlight,
      scrim: scrim ?? this.scrim,
      isDark: isDark ?? this.isDark,
    );
  }

  @override
  LumaColors lerp(ThemeExtension<LumaColors>? other, double t) {
    if (other is! LumaColors) return this;
    return LumaColors(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      glassTint: Color.lerp(glassTint, other.glassTint, t)!,
      glassBorder: Color.lerp(glassBorder, other.glassBorder, t)!,
      glassHighlight: Color.lerp(glassHighlight, other.glassHighlight, t)!,
      scrim: Color.lerp(scrim, other.scrim, t)!,
      isDark: t < 0.5 ? isDark : other.isDark,
    );
  }
}

extension LumaColorsX on BuildContext {
  LumaColors get lumaColors => Theme.of(this).extension<LumaColors>()!;
}

/// Spacing on an 8pt grid (with a 4pt half-step for optical alignment).
abstract final class LumaSpace {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 48;
}

abstract final class LumaRadius {
  static const double xs = 10;
  static const double sm = 14;
  static const double md = 20;
  static const double lg = 28;
  static const double xl = 36;
  static const double pill = 999;
}

/// Accent swatches shown in Appearance settings.
const List<Color> kAccentSwatches = <Color>[
  Color(0xFF007AFF),
  Color(0xFF34C759),
  Color(0xFF30B0C7),
  Color(0xFF5E5CE6),
  Color(0xFFAF52DE),
  Color(0xFFFF2D55),
  Color(0xFFFF9500),
  Color(0xFFFFCC00),
  Color(0xFF8E8E93),
];
