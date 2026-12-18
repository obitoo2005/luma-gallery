import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photo_manager/photo_manager.dart';

import '../data/settings/app_settings.dart';
import '../data/settings/settings_repository.dart';
import '../design_system/components/luma_haptics.dart';
import '../design_system/theme/luma_theme.dart';
import '../services/library/library_providers.dart';
import '../services/media/thumbnail_cache.dart';
import '../services/vault/vault_service.dart';
import 'router.dart';

class LumaApp extends ConsumerStatefulWidget {
  const LumaApp({super.key});

  @override
  ConsumerState<LumaApp> createState() => _LumaAppState();
}

class _LumaAppState extends ConsumerState<LumaApp> with WidgetsBindingObserver {
  bool _observingMedia = false;
  Color? _dynamicAccent;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future<void>.microtask(_setupMediaObserver);
    Future<void>.microtask(_loadDynamicAccent);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_observingMedia) {
      PhotoManager.removeChangeCallback(_onMediaChanged);
      PhotoManager.stopChangeNotify();
    }
    super.dispose();
  }

  Future<void> _loadDynamicAccent() async {
    try {
      final Color? accent = await DynamicColorPlugin.getAccentColor();
      if (accent != null && mounted) {
        setState(() => _dynamicAccent = Color(accent.toARGB32()));
      }
    } catch (_) {
      // Dynamic color is optional and unavailable on older Android / tests.
    }
  }

  Future<void> _setupMediaObserver() async {
    try {
      if (!ref.read(mediaRepositoryProvider).isSupported) return;
      PhotoManager.addChangeCallback(_onMediaChanged);
      await PhotoManager.startChangeNotify();
      _observingMedia = true;
    } catch (_) {
      // Non-Android / test environments safely skip MediaStore observation.
    }
  }

  void _onMediaChanged(MethodCall _) {
    ref.read(mediaRepositoryProvider).clearCache();
    ref.read(libraryRevisionProvider.notifier).state++;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(mediaAccessProvider.notifier).refreshQuietly();
      final int limit = ref.read(settingsProvider).vaultLockSeconds;
      ref.read(vaultServiceProvider).lockIfIdle(limit);
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      final int limit = ref.read(settingsProvider).vaultLockSeconds;
      if (limit <= 15) {
        ref.read(vaultServiceProvider).lock();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppSettings settings = ref.watch(settingsProvider);
    final router = ref.watch(routerProvider);

    LumaHaptics.enabled = settings.haptics;
    ref.read(thumbnailCacheProvider).configure(
          quality: settings.thumbnailQuality,
          maxBytes: settings.cacheLimitMb * 1024 * 1024,
        );

    final Color accent =
        settings.dynamicColors && _dynamicAccent != null
            ? _dynamicAccent!
            : settings.accentColor;

    final ThemeData lightTheme = buildLumaTheme(
      brightness: Brightness.light,
      accent: accent,
      amoled: false,
    );
    final ThemeData darkTheme = buildLumaTheme(
      brightness: Brightness.dark,
      accent: accent,
      amoled: settings.amoled || settings.themeMode == LumaThemeMode.amoled,
    );

    return MaterialApp.router(
      title: 'Luma Gallery',
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      themeMode: settings.materialThemeMode,
      theme: lightTheme,
      darkTheme: darkTheme,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const <Locale>[
        Locale('en'),
      ],
    );
  }
}
