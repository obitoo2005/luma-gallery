import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../core/utils/formatters.dart';
import '../../data/settings/app_settings.dart';
import '../../data/settings/settings_repository.dart';
import '../../design_system/components/glass_controls.dart';
import '../../design_system/glass/glass_shader.dart';
import '../../design_system/theme/luma_colors.dart';
import '../../services/library/library_providers.dart';
import '../../services/media/thumbnail_cache.dart';
import '../../services/rust/rust_engine.dart';

const List<Color> _accentSwatches = <Color>[
  Color(0xFF007AFF),
  Color(0xFF5E5CE6),
  Color(0xFF34C759),
  Color(0xFFFF9F0A),
  Color(0xFFFF375F),
  Color(0xFF64D2FF),
];

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  PackageInfo? _info;

  @override
  void initState() {
    super.initState();
    PackageInfo.fromPlatform().then((PackageInfo info) {
      if (mounted) setState(() => _info = info);
    }).catchError((_) {});
  }

  @override
  Widget build(BuildContext context) {
    final AppSettings s = ref.watch(settingsProvider);
    final SettingsController ctrl = ref.read(settingsProvider.notifier);
    final ThumbnailCache cache = ref.watch(thumbnailCacheProvider);
    final RustEngine rust = ref.watch(rustEngineProvider);
    final LumaColors luma = context.lumaColors;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 40),
        children: <Widget>[
          const LumaSectionTitle('Appearance'),
          LumaCard(
            margin: const EdgeInsets.symmetric(horizontal: 12),
            child: Column(
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Theme',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 10),
                      GlassSegmented<LumaThemeMode>(
                        segments: LumaThemeMode.values,
                        selected: s.themeMode,
                        labelBuilder: (LumaThemeMode m) => switch (m) {
                          LumaThemeMode.system => 'System',
                          LumaThemeMode.light => 'Light',
                          LumaThemeMode.dark => 'Dark',
                          LumaThemeMode.amoled => 'AMOLED',
                        },
                        onChanged: (LumaThemeMode m) {
                          ctrl.setThemeMode(m);
                          if (m == LumaThemeMode.amoled) ctrl.setAmoled(true);
                        },
                      ),
                    ],
                  ),
                ),
                SwitchListTile(
                  title: const Text('Pure black AMOLED background'),
                  value: s.amoled,
                  onChanged: ctrl.setAmoled,
                ),
                SwitchListTile(
                  title: const Text('Material You dynamic colors'),
                  subtitle: const Text('Adapt palette from Android wallpaper'),
                  value: s.dynamicColors,
                  onChanged: ctrl.setDynamicColors,
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
                  child: Row(
                    children: <Widget>[
                      const Expanded(child: Text('Accent color')),
                      for (final Color c in _accentSwatches)
                        GestureDetector(
                          onTap: () => ctrl.setAccent(c),
                          child: Container(
                            width: 26,
                            height: 26,
                            margin: const EdgeInsets.only(left: 8),
                            decoration: BoxDecoration(
                              color: c,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: s.accent == c.toARGB32()
                                    ? luma.textPrimary
                                    : Colors.transparent,
                                width: 2.2,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          const Text('Liquid Glass quality'),
                          Text(
                            ShaderLibrary.glassAvailable
                                ? s.glassQuality.name
                                : 'Fallback active',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      GlassSegmented<GlassQuality>(
                        segments: GlassQuality.values,
                        selected: s.glassQuality,
                        labelBuilder: (GlassQuality q) => switch (q) {
                          GlassQuality.auto => 'Auto',
                          GlassQuality.high => 'High',
                          GlassQuality.balanced => 'Bal.',
                          GlassQuality.low => 'Low',
                          GlassQuality.disabled => 'Off',
                        },
                        onChanged: ctrl.setGlassQuality,
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Text('Motion & animations'),
                      const SizedBox(height: 8),
                      GlassSegmented<AnimationIntensity>(
                        segments: AnimationIntensity.values,
                        selected: s.animationIntensity,
                        labelBuilder: (AnimationIntensity a) => switch (a) {
                          AnimationIntensity.reduced => 'Reduced',
                          AnimationIntensity.standard => 'Standard',
                          AnimationIntensity.expressive => 'Expressive',
                        },
                        onChanged: ctrl.setAnimationIntensity,
                      ),
                    ],
                  ),
                ),
                SwitchListTile(
                  title: const Text('Haptic feedback'),
                  value: s.haptics,
                  onChanged: ctrl.setHaptics,
                ),
              ],
            ),
          ),

          const LumaSectionTitle('Gallery'),
          LumaCard(
            margin: const EdgeInsets.symmetric(horizontal: 12),
            child: Column(
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Text('Default opening tab'),
                      const SizedBox(height: 8),
                      GlassSegmented<int>(
                        segments: const <int>[0, 1, 2, 3],
                        selected: s.initialTab,
                        labelBuilder: (int i) => const <String>[
                          'Photos',
                          'Albums',
                          'Search',
                          'Collect.',
                        ][i],
                        onChanged: ctrl.setInitialTab,
                      ),
                    ],
                  ),
                ),
                ListTile(
                  title: const Text('Grid columns'),
                  subtitle: Text('${s.gridColumns} columns'),
                  trailing: SizedBox(
                    width: 170,
                    child: Slider(
                      value: s.gridColumns.toDouble(),
                      min: 2,
                      max: 6,
                      divisions: 4,
                      onChanged: (double v) => ctrl.setGridColumns(v.round()),
                    ),
                  ),
                ),
                SwitchListTile(
                  title: const Text('Hide date headers'),
                  value: s.hideDateHeaders,
                  onChanged: ctrl.setHideDateHeaders,
                ),
                SwitchListTile(
                  title: const Text('Autoplay videos'),
                  value: s.autoplayVideos,
                  onChanged: ctrl.setAutoplayVideos,
                ),
                ListTile(
                  title: const Text('Thumbnail quality'),
                  subtitle: Text('${s.thumbnailQuality}%'),
                  trailing: SizedBox(
                    width: 160,
                    child: Slider(
                      value: s.thumbnailQuality.toDouble(),
                      min: 40,
                      max: 100,
                      divisions: 6,
                      onChanged: (double v) {
                        ctrl.setThumbnailQuality(v.round());
                        cache.configure(quality: v.round());
                      },
                    ),
                  ),
                ),
                ListTile(
                  title: const Text('Slideshow interval'),
                  subtitle: Text('${s.slideshowSeconds} seconds'),
                  trailing: SizedBox(
                    width: 160,
                    child: Slider(
                      value: s.slideshowSeconds.toDouble(),
                      min: 2,
                      max: 30,
                      divisions: 14,
                      onChanged: (double v) =>
                          ctrl.setSlideshowSeconds(v.round()),
                    ),
                  ),
                ),
                if (s.hideAlbums.isNotEmpty)
                  LumaListRow(
                    title: 'Hidden albums (${s.hideAlbums.length})',
                    subtitle: 'Tap to unhide all',
                    divider: false,
                    onTap: () {
                      for (final String id in List<String>.from(s.hideAlbums)) {
                        ctrl.unhideAlbum(id);
                      }
                      showLumaSnack(context, 'All hidden albums restored.');
                    },
                  ),
              ],
            ),
          ),

          const LumaSectionTitle('Privacy & Security'),
          LumaCard(
            margin: const EdgeInsets.symmetric(horizontal: 12),
            child: Column(
              children: <Widget>[
                LumaListRow(
                  title: 'Private Vault',
                  subtitle: 'AES-256-GCM encrypted media storage',
                  leading: const Icon(Icons.lock_outline_rounded),
                  onTap: () => context.push('/vault'),
                ),
                SwitchListTile(
                  title: const Text('Biometric vault unlock'),
                  value: s.vaultBiometrics,
                  onChanged: ctrl.setVaultBiometrics,
                ),
                ListTile(
                  title: const Text('Vault auto-lock timeout'),
                  subtitle: Text('${s.vaultLockSeconds}s of inactivity'),
                  trailing: SizedBox(
                    width: 160,
                    child: Slider(
                      value: s.vaultLockSeconds.toDouble().clamp(15, 300),
                      min: 15,
                      max: 300,
                      divisions: 19,
                      onChanged: (double v) =>
                          ctrl.setVaultLockSeconds(v.round()),
                    ),
                  ),
                ),
                LumaListRow(
                  title: 'Manage system permissions',
                  subtitle: 'Android media & storage permissions',
                  divider: false,
                  leading: const Icon(Icons.admin_panel_settings_outlined),
                  onTap: () =>
                      ref.read(mediaAccessProvider.notifier).openSettings(),
                ),
              ],
            ),
          ),

          const LumaSectionTitle('Performance'),
          LumaCard(
            margin: const EdgeInsets.symmetric(horizontal: 12),
            child: Column(
              children: <Widget>[
                ListTile(
                  title: const Text('Thumbnail cache limit'),
                  subtitle: Text(
                    'Using ${formatBytes(cache.bytes)} of ${s.cacheLimitMb} MB',
                  ),
                  trailing: SizedBox(
                    width: 150,
                    child: Slider(
                      value: s.cacheLimitMb.toDouble().clamp(64, 2048),
                      min: 64,
                      max: 2048,
                      divisions: 16,
                      onChanged: (double v) {
                        final int mb = v.round();
                        ctrl.setCacheLimit(mb);
                        cache.configure(maxBytes: mb * 1024 * 1024);
                      },
                    ),
                  ),
                ),
                LumaListRow(
                  title: 'Clear thumbnail cache',
                  subtitle: '${cache.length} cached tiles (${formatBytes(cache.bytes)})',
                  leading: const Icon(Icons.cleaning_services_outlined),
                  onTap: () {
                    cache.clear();
                    setState(() {});
                    showLumaSnack(context, 'Thumbnail cache cleared.');
                  },
                ),
                SwitchListTile(
                  title: const Text('Background media scanning'),
                  value: s.backgroundScan,
                  onChanged: ctrl.setBackgroundScan,
                ),
                SwitchListTile(
                  title: const Text('Battery saver mode'),
                  subtitle: const Text('Reduces shader cost and scan frequency'),
                  value: s.batterySaver,
                  onChanged: ctrl.setBatterySaver,
                ),
              ],
            ),
          ),

          const LumaSectionTitle('About'),
          LumaCard(
            margin: const EdgeInsets.symmetric(horizontal: 12),
            child: Column(
              children: <Widget>[
                LumaListRow(
                  title: 'Luma Gallery',
                  subtitle: _info != null
                      ? 'Version ${_info!.version} (${_info!.buildNumber})'
                      : 'Version 1.0.0',
                  leading: const Icon(Icons.camera_outlined),
                ),
                LumaListRow(
                  title: 'Rust processing engine',
                  subtitle: rust.isReady
                      ? 'Active (image, EXIF, blake3, dHash, AES-256-GCM)'
                      : 'Not loaded in this environment',
                  leading: const Icon(Icons.memory_rounded),
                ),
                const LumaListRow(
                  title: 'Offline-first privacy',
                  subtitle:
                      'Zero ads, zero analytics, zero cloud uploads. Everything runs on-device.',
                  leading: Icon(Icons.verified_user_outlined),
                ),
                LumaListRow(
                  title: 'Open-source licenses',
                  divider: false,
                  leading: const Icon(Icons.description_outlined),
                  onTap: () => showLicensePage(
                    context: context,
                    applicationName: 'Luma Gallery',
                    applicationVersion: _info?.version ?? '1.0.0',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
