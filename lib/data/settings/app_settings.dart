import 'dart:convert';
import 'dart:ui' show Color;

import 'package:flutter/foundation.dart' show immutable;
import 'package:material_ui/material_ui.dart' show Brightness, ThemeMode, WidgetsBinding;

/// The four visual modes supported by Luma.
enum LumaThemeMode { system, light, dark, amoled }

/// Shader quality for the Liquid Glass renderer.
enum GlassQuality { auto, high, balanced, low, disabled }

enum SortField { date, name, size, type }

enum AnimationIntensity { reduced, standard, expressive }

enum GridDensity { compact, comfortable, large }

/// Immutable, serializable user settings. Stored as a single JSON blob in
/// SharedPreferences so migrations are explicit and cheap.
@immutable
class AppSettings {
  const AppSettings({
    this.themeMode = LumaThemeMode.system,
    this.amoled = false,
    this.dynamicColors = false,
    this.accent = 0xFF007AFF,
    this.glassQuality = GlassQuality.auto,
    this.animationIntensity = AnimationIntensity.standard,
    this.haptics = true,
    this.gridColumns = 4,
    this.hideDateHeaders = false,
    this.sortField = SortField.date,
    this.sortAscending = false,
    this.initialTab = 0,
    this.autoplayVideos = false,
    this.thumbnailQuality = 80,
    this.slideshowSeconds = 5,
    this.cacheLimitMb = 512,
    this.batterySaver = false,
    this.backgroundScan = true,
    this.vaultBiometrics = true,
    this.vaultLockSeconds = 60,
    this.hideAlbums = const <String>[],
    this.onboardingDone = false,
  });

  final LumaThemeMode themeMode;
  final bool amoled;
  final bool dynamicColors;
  final int accent;
  final GlassQuality glassQuality;
  final AnimationIntensity animationIntensity;
  final bool haptics;
  final int gridColumns;
  final bool hideDateHeaders;
  final SortField sortField;
  final bool sortAscending;
  final int initialTab;
  final bool autoplayVideos;
  final int thumbnailQuality;
  final int slideshowSeconds;
  final int cacheLimitMb;
  final bool batterySaver;
  final bool backgroundScan;
  final bool vaultBiometrics;
  final int vaultLockSeconds;
  final List<String> hideAlbums;
  final bool onboardingDone;

  ThemeMode get materialThemeMode => switch (themeMode) {
        LumaThemeMode.system => ThemeMode.system,
        LumaThemeMode.light => ThemeMode.light,
        _ => ThemeMode.dark,
      };

  bool get isDark =>
      themeMode == LumaThemeMode.dark ||
      themeMode == LumaThemeMode.amoled ||
      (themeMode == LumaThemeMode.system &&
          WidgetsBinding.instance.platformDispatcher.platformBrightness ==
              Brightness.dark);

  Color get accentColor => Color(accent);

  AppSettings copyWith({
    LumaThemeMode? themeMode,
    bool? amoled,
    bool? dynamicColors,
    int? accent,
    GlassQuality? glassQuality,
    AnimationIntensity? animationIntensity,
    bool? haptics,
    int? gridColumns,
    bool? hideDateHeaders,
    SortField? sortField,
    bool? sortAscending,
    int? initialTab,
    bool? autoplayVideos,
    int? thumbnailQuality,
    int? slideshowSeconds,
    int? cacheLimitMb,
    bool? batterySaver,
    bool? backgroundScan,
    bool? vaultBiometrics,
    int? vaultLockSeconds,
    List<String>? hideAlbums,
    bool? onboardingDone,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      amoled: amoled ?? this.amoled,
      dynamicColors: dynamicColors ?? this.dynamicColors,
      accent: accent ?? this.accent,
      glassQuality: glassQuality ?? this.glassQuality,
      animationIntensity: animationIntensity ?? this.animationIntensity,
      haptics: haptics ?? this.haptics,
      gridColumns: gridColumns ?? this.gridColumns,
      hideDateHeaders: hideDateHeaders ?? this.hideDateHeaders,
      sortField: sortField ?? this.sortField,
      sortAscending: sortAscending ?? this.sortAscending,
      initialTab: initialTab ?? this.initialTab,
      autoplayVideos: autoplayVideos ?? this.autoplayVideos,
      thumbnailQuality: thumbnailQuality ?? this.thumbnailQuality,
      slideshowSeconds: slideshowSeconds ?? this.slideshowSeconds,
      cacheLimitMb: cacheLimitMb ?? this.cacheLimitMb,
      batterySaver: batterySaver ?? this.batterySaver,
      backgroundScan: backgroundScan ?? this.backgroundScan,
      vaultBiometrics: vaultBiometrics ?? this.vaultBiometrics,
      vaultLockSeconds: vaultLockSeconds ?? this.vaultLockSeconds,
      hideAlbums: hideAlbums ?? this.hideAlbums,
      onboardingDone: onboardingDone ?? this.onboardingDone,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
        'themeMode': themeMode.name,
        'amoled': amoled,
        'dynamicColors': dynamicColors,
        'accent': accent,
        'glassQuality': glassQuality.name,
        'animationIntensity': animationIntensity.name,
        'haptics': haptics,
        'gridColumns': gridColumns,
        'hideDateHeaders': hideDateHeaders,
        'sortField': sortField.name,
        'sortAscending': sortAscending,
        'initialTab': initialTab,
        'autoplayVideos': autoplayVideos,
        'thumbnailQuality': thumbnailQuality,
        'slideshowSeconds': slideshowSeconds,
        'cacheLimitMb': cacheLimitMb,
        'batterySaver': batterySaver,
        'backgroundScan': backgroundScan,
        'vaultBiometrics': vaultBiometrics,
        'vaultLockSeconds': vaultLockSeconds,
        'hideAlbums': hideAlbums,
        'onboardingDone': onboardingDone,
      };

  static AppSettings fromJson(Map<String, Object?> json) {
    T enumOf<T extends Enum>(List<T> values, Object? raw, T fallback) {
      if (raw is! String) return fallback;
      for (final T value in values) {
        if (value.name == raw) return value;
      }
      return fallback;
    }

    int intOf(Object? raw, int fallback) =>
        raw is int ? raw : (raw is num ? raw.toInt() : fallback);

    return AppSettings(
      themeMode: enumOf(LumaThemeMode.values, json['themeMode'],
          LumaThemeMode.system),
      amoled: json['amoled'] == true,
      dynamicColors: json['dynamicColors'] == true,
      accent: intOf(json['accent'], 0xFF007AFF),
      glassQuality: enumOf(
          GlassQuality.values, json['glassQuality'], GlassQuality.auto),
      animationIntensity: enumOf(AnimationIntensity.values,
          json['animationIntensity'], AnimationIntensity.standard),
      haptics: json['haptics'] != false,
      gridColumns: intOf(json['gridColumns'], 4).clamp(2, 6),
      hideDateHeaders: json['hideDateHeaders'] == true,
      sortField: enumOf(SortField.values, json['sortField'], SortField.date),
      sortAscending: json['sortAscending'] == true,
      initialTab: intOf(json['initialTab'], 0).clamp(0, 3),
      autoplayVideos: json['autoplayVideos'] == true,
      thumbnailQuality: intOf(json['thumbnailQuality'], 80).clamp(40, 100),
      slideshowSeconds: intOf(json['slideshowSeconds'], 5).clamp(2, 30),
      cacheLimitMb: intOf(json['cacheLimitMb'], 512).clamp(64, 4096),
      batterySaver: json['batterySaver'] == true,
      backgroundScan: json['backgroundScan'] != false,
      vaultBiometrics: json['vaultBiometrics'] != false,
      vaultLockSeconds: intOf(json['vaultLockSeconds'], 60).clamp(0, 3600),
      hideAlbums: (json['hideAlbums'] as List<Object?>? ?? const [])
          .whereType<String>()
          .toList(growable: false),
      onboardingDone: json['onboardingDone'] == true,
    );
  }

  String encode() => jsonEncode(toJson());

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AppSettings && other.encode() == encode();
  }

  @override
  int get hashCode => encode().hashCode;

  static AppSettings decode(String? raw) {
    if (raw == null || raw.isEmpty) return const AppSettings();
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is Map<String, Object?>) return fromJson(decoded);
      if (decoded is Map) return fromJson(decoded.cast<String, Object?>());
    } catch (_) {
      // Corrupt settings should never brick the app.
    }
    return const AppSettings();
  }
}
