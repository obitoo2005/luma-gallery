import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'luma_colors.dart';

/// Builds the complete Luma theme. The Material surface is intentionally thin:
/// most surfaces are custom glass or flat neutral fills.
ThemeData buildLumaTheme({
  required Brightness brightness,
  required Color accent,
  required bool amoled,
  ColorScheme? dynamicScheme,
}) {
  final LumaColors base = amoled
      ? LumaColors.amoled
      : (brightness == Brightness.dark ? LumaColors.dark : LumaColors.light);
  final LumaColors luma = base.withAccent(accent);
  final Color background = luma.background;
  final Color surface = luma.surface;

  ColorScheme scheme = ColorScheme.fromSeed(
    seedColor: accent,
    brightness: brightness,
  );
  if (dynamicScheme != null) {
    scheme = dynamicScheme.copyWith(
      brightness: brightness,
      surface: surface,
      onSurface: luma.textPrimary,
      primary: accent,
      onPrimary: Colors.white,
    );
  } else {
    scheme = scheme.copyWith(
      brightness: brightness,
      surface: surface,
      onSurface: luma.textPrimary,
      primary: accent,
      onPrimary: Colors.white,
      surfaceContainerHighest: luma.surfaceElevated,
      error: luma.danger,
    );
  }

  final TextTheme textTheme = _textTheme(luma);
  final ThemeData data = ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: background,
    canvasColor: background,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    hoverColor: Colors.transparent,
    textTheme: textTheme,
    primaryTextTheme: textTheme,
    extensions: <ThemeExtension<dynamic>>[luma],
    visualDensity: VisualDensity.standard,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: <TargetPlatform, PageTransitionsBuilder>{
        TargetPlatform.android: LumaPageTransitionsBuilder(),
        TargetPlatform.iOS: LumaPageTransitionsBuilder(),
      },
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      toolbarHeight: 60,
      titleTextStyle: textTheme.titleLarge,
      iconTheme: IconThemeData(color: luma.textPrimary, size: 22),
      actionsIconTheme: IconThemeData(color: luma.textPrimary, size: 22),
      systemOverlayStyle: brightness == Brightness.dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
    ),
    iconTheme: IconThemeData(color: luma.textPrimary, size: 22),
    dividerTheme: DividerThemeData(color: luma.divider, thickness: 0.6, space: 1),
    dialogTheme: DialogThemeData(
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      titleTextStyle: textTheme.titleLarge,
      contentTextStyle: textTheme.bodyMedium,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      modalBackgroundColor: Colors.transparent,
      modalElevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: luma.isDark ? const Color(0xFF26262B) : const Color(0xFF1F1F24),
      contentTextStyle: textTheme.bodyMedium?.copyWith(color: Colors.white),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 0,
      insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: accent,
      inactiveTrackColor: luma.textSecondary.withValues(alpha: 0.22),
      thumbColor: Colors.white,
      overlayColor: accent.withValues(alpha: 0.12),
      trackHeight: 3,
      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8, elevation: 2),
      overlayShape: const RoundSliderOverlayShape(overlayRadius: 18),
      valueIndicatorColor: luma.isDark ? const Color(0xFF2A2A30) : Colors.white,
      valueIndicatorTextStyle: textTheme.labelMedium?.copyWith(
        color: luma.textPrimary,
      ),
      showValueIndicator: ShowValueIndicator.onlyForDiscrete,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((Set<WidgetState> states) =>
          states.contains(WidgetState.selected) ? Colors.white : Colors.white),
      trackColor: WidgetStateProperty.resolveWith((Set<WidgetState> states) =>
          states.contains(WidgetState.selected)
              ? accent
              : luma.textSecondary.withValues(alpha: 0.28)),
      trackOutlineColor: const WidgetStatePropertyAll<Color>(Colors.transparent),
      thumbIcon: const WidgetStatePropertyAll<Icon?>(null),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith((Set<WidgetState> states) =>
          states.contains(WidgetState.selected) ? accent : Colors.transparent),
      checkColor: const WidgetStatePropertyAll<Color>(Colors.white),
      side: BorderSide(color: luma.textSecondary.withValues(alpha: 0.5), width: 1.4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
    ),
    radioTheme: RadioThemeData(
      fillColor: WidgetStateProperty.resolveWith((Set<WidgetState> states) =>
          states.contains(WidgetState.selected)
              ? accent
              : luma.textSecondary.withValues(alpha: 0.5)),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: accent,
      linearTrackColor: luma.textSecondary.withValues(alpha: 0.16),
      circularTrackColor: luma.textSecondary.withValues(alpha: 0.16),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: luma.isDark ? const Color(0xFF1E1E23) : Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 12,
      shadowColor: Colors.black.withValues(alpha: 0.3),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      textStyle: textTheme.bodyMedium,
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: luma.isDark ? const Color(0xFF2A2A30) : const Color(0xFF1F1F24),
        borderRadius: BorderRadius.circular(10),
      ),
      textStyle: textTheme.labelSmall?.copyWith(color: Colors.white),
      waitDuration: const Duration(milliseconds: 500),
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: accent,
      selectionColor: accent.withValues(alpha: 0.28),
      selectionHandleColor: accent,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: luma.surfaceElevated,
      hintStyle: textTheme.bodyMedium?.copyWith(color: luma.textSecondary),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: accent, width: 1.4),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: accent,
        textStyle: textTheme.labelLarge,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        minimumSize: const Size(44, 44),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: accent,
        foregroundColor: Colors.white,
        textStyle: textTheme.labelLarge,
        minimumSize: const Size(44, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        elevation: 0,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: luma.textPrimary,
        textStyle: textTheme.labelLarge,
        minimumSize: const Size(44, 48),
        side: BorderSide(color: luma.divider),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: luma.textPrimary,
        minimumSize: const Size(44, 44),
      ),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: luma.textPrimary,
      textColor: luma.textPrimary,
      subtitleTextStyle: textTheme.bodySmall?.copyWith(color: luma.textSecondary),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
      minVerticalPadding: 12,
    ),
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor: Colors.transparent,
      elevation: 0,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.transparent,
      elevation: 0,
      indicatorColor: Colors.transparent,
    ),
  );
  return data;
}

TextTheme _textTheme(LumaColors luma) {
  final Color primary = luma.textPrimary;
  final Color secondary = luma.textSecondary;
  return TextTheme(
    displayLarge: TextStyle(
        fontSize: 34, fontWeight: FontWeight.w600, letterSpacing: -0.9, color: primary, height: 1.12),
    displayMedium: TextStyle(
        fontSize: 30, fontWeight: FontWeight.w600, letterSpacing: -0.7, color: primary, height: 1.14),
    displaySmall: TextStyle(
        fontSize: 26, fontWeight: FontWeight.w600, letterSpacing: -0.5, color: primary, height: 1.16),
    headlineLarge: TextStyle(
        fontSize: 24, fontWeight: FontWeight.w600, letterSpacing: -0.4, color: primary, height: 1.2),
    headlineMedium: TextStyle(
        fontSize: 20, fontWeight: FontWeight.w600, letterSpacing: -0.3, color: primary, height: 1.22),
    headlineSmall: TextStyle(
        fontSize: 17, fontWeight: FontWeight.w600, letterSpacing: -0.2, color: primary, height: 1.25),
    titleLarge: TextStyle(
        fontSize: 22, fontWeight: FontWeight.w600, letterSpacing: -0.3, color: primary),
    titleMedium: TextStyle(
        fontSize: 16.5, fontWeight: FontWeight.w600, letterSpacing: -0.1, color: primary),
    titleSmall: TextStyle(
        fontSize: 14.5, fontWeight: FontWeight.w600, letterSpacing: 0, color: primary),
    bodyLarge: TextStyle(fontSize: 16, fontWeight: FontWeight.w400, height: 1.4, color: primary),
    bodyMedium: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w400, height: 1.4, color: primary),
    bodySmall: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w400, height: 1.35, color: secondary),
    labelLarge: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, letterSpacing: 0.1, color: primary),
    labelMedium: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, letterSpacing: 0.1, color: primary),
    labelSmall: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, letterSpacing: 0.2, color: secondary),
  );
}

/// A restrained fade-and-rise transition. Interruptible and quick.
class LumaPageTransitionsBuilder extends PageTransitionsBuilder {
  const LumaPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final bool reduce =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce) return child;
    final Animation<double> curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.025),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}
