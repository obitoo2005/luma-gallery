import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_settings.dart';

/// Loaded once during startup and provided synchronously to the app.
class SettingsRepository {
  SettingsRepository(this._prefs);

  static const String _key = 'luma.settings.v1';

  final SharedPreferences _prefs;

  AppSettings load() => AppSettings.decode(_prefs.getString(_key));

  Future<void> save(AppSettings settings) =>
      _prefs.setString(_key, settings.encode());
}

final Provider<SharedPreferences> sharedPreferencesProvider =
    Provider<SharedPreferences>((Ref ref) {
  throw UnimplementedError('SharedPreferences must be overridden at startup');
});

final Provider<SettingsRepository> settingsRepositoryProvider =
    Provider<SettingsRepository>((Ref ref) {
  return SettingsRepository(ref.watch(sharedPreferencesProvider));
});

final Provider<AppSettings> initialSettingsProvider =
    Provider<AppSettings>((Ref ref) => const AppSettings());

class SettingsController extends Notifier<AppSettings> {
  @override
  AppSettings build() => ref.read(initialSettingsProvider);

  void update(AppSettings Function(AppSettings) transform) {
    final AppSettings next = transform(state);
    if (next == state) return;
    state = next;
    ref.read(settingsRepositoryProvider).save(next);
  }

  void setThemeMode(LumaThemeMode mode) =>
      update((AppSettings s) => s.copyWith(themeMode: mode));

  void setAmoled(bool value) =>
      update((AppSettings s) => s.copyWith(amoled: value));

  void setDynamicColors(bool value) =>
      update((AppSettings s) => s.copyWith(dynamicColors: value));

  void setAccent(Color color) => update(
      (AppSettings s) => s.copyWith(accent: color.toARGB32()));

  void setGlassQuality(GlassQuality quality) =>
      update((AppSettings s) => s.copyWith(glassQuality: quality));

  void setAnimationIntensity(AnimationIntensity intensity) => update(
      (AppSettings s) => s.copyWith(animationIntensity: intensity));

  void setHaptics(bool value) =>
      update((AppSettings s) => s.copyWith(haptics: value));

  void setGridColumns(int columns) =>
      update((AppSettings s) => s.copyWith(gridColumns: columns.clamp(2, 6)));

  void setHideDateHeaders(bool value) =>
      update((AppSettings s) => s.copyWith(hideDateHeaders: value));

  void setSort(SortField field, bool ascending) => update(
      (AppSettings s) =>
          s.copyWith(sortField: field, sortAscending: ascending));

  void setInitialTab(int index) =>
      update((AppSettings s) => s.copyWith(initialTab: index.clamp(0, 3)));

  void setAutoplayVideos(bool value) =>
      update((AppSettings s) => s.copyWith(autoplayVideos: value));

  void setThumbnailQuality(int quality) => update(
      (AppSettings s) => s.copyWith(thumbnailQuality: quality.clamp(40, 100)));

  void setSlideshowSeconds(int seconds) => update(
      (AppSettings s) => s.copyWith(slideshowSeconds: seconds.clamp(2, 30)));

  void setCacheLimit(int mb) => update(
      (AppSettings s) => s.copyWith(cacheLimitMb: mb.clamp(64, 4096)));

  void setBatterySaver(bool value) =>
      update((AppSettings s) => s.copyWith(batterySaver: value));

  void setBackgroundScan(bool value) =>
      update((AppSettings s) => s.copyWith(backgroundScan: value));

  void setVaultBiometrics(bool value) =>
      update((AppSettings s) => s.copyWith(vaultBiometrics: value));

  void setVaultLockSeconds(int seconds) => update(
      (AppSettings s) => s.copyWith(vaultLockSeconds: seconds.clamp(0, 3600)));

  void hideAlbum(String albumId) => update((AppSettings s) {
        if (s.hideAlbums.contains(albumId)) return s;
        return s.copyWith(
            hideAlbums: <String>[...s.hideAlbums, albumId]);
      });

  void unhideAlbum(String albumId) => update((AppSettings s) => s.copyWith(
      hideAlbums:
          s.hideAlbums.where((String id) => id != albumId).toList()));

  void completeOnboarding() =>
      update((AppSettings s) => s.copyWith(onboardingDone: true));
}

final NotifierProvider<SettingsController, AppSettings> settingsProvider =
    NotifierProvider<SettingsController, AppSettings>(SettingsController.new);

/// Reduces motion when the platform asks for it or the user chooses it.
final Provider<bool> reducedMotionProvider = Provider<bool>((Ref ref) {
  final AppSettings settings = ref.watch(settingsProvider);
  if (settings.animationIntensity == AnimationIntensity.reduced) return true;
  final bool platformReduce = WidgetsBinding
      .instance.platformDispatcher.accessibilityFeatures.disableAnimations;
  return platformReduce;
});

/// Effective animation scale used by custom transitions.
final Provider<double> animationScaleProvider = Provider<double>((Ref ref) {
  final AppSettings settings = ref.watch(settingsProvider);
  final bool reduce = ref.watch(reducedMotionProvider);
  if (reduce) return 0.0;
  return switch (settings.animationIntensity) {
    AnimationIntensity.reduced => 0.0,
    AnimationIntensity.standard => 1.0,
    AnimationIntensity.expressive => 1.25,
  };
});

/// Convenience for non-widget code.
@visibleForTesting
AppSettings decodeSettings(String? raw) => AppSettings.decode(raw);
