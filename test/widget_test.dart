import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:luma_gallery/app/luma_app.dart';
import 'package:luma_gallery/data/settings/app_settings.dart';
import 'package:luma_gallery/data/settings/settings_repository.dart';
import 'package:luma_gallery/design_system/components/glass_nav_bar.dart';
import 'package:luma_gallery/design_system/glass/glass_shader.dart';
import 'package:luma_gallery/design_system/glass/liquid_glass.dart';
import 'package:luma_gallery/design_system/theme/luma_colors.dart';
import 'package:luma_gallery/design_system/theme/luma_theme.dart';

void main() {
  group('Theme switching', () {
    test('builds light, dark, and pure-black AMOLED themes with custom accent', () {
      const Color accent = Color(0xFF34C759);
      final ThemeData light = buildLumaTheme(
        brightness: Brightness.light,
        accent: accent,
        amoled: false,
      );
      final ThemeData dark = buildLumaTheme(
        brightness: Brightness.dark,
        accent: accent,
        amoled: false,
      );
      final ThemeData amoled = buildLumaTheme(
        brightness: Brightness.dark,
        accent: accent,
        amoled: true,
      );

      expect(light.extension<LumaColors>()!.background, const Color(0xFFF8F9FB));
      expect(light.extension<LumaColors>()!.accent, accent);
      expect(dark.extension<LumaColors>()!.background, const Color(0xFF0B0B0D));
      expect(amoled.extension<LumaColors>()!.background, const Color(0xFF000000));
      expect(amoled.scaffoldBackgroundColor, const Color(0xFF000000));
    });
  });

  group('Liquid Glass quality & fallback', () {
    test('resolves quality safely based on shader support, SDK, and battery saver', () {
      const GlassQualityResolver unsupported = GlassQualityResolver(
        preference: GlassQuality.high,
        shaderSupported: false,
        sdkInt: 34,
        batterySaver: false,
      );
      expect(unsupported.usesShader, isFalse);
      expect(unsupported.resolved, GlassQuality.disabled);

      const GlassQualityResolver autoAndroid14 = GlassQualityResolver(
        preference: GlassQuality.auto,
        shaderSupported: true,
        sdkInt: 34,
        batterySaver: false,
      );
      expect(autoAndroid14.usesShader, isTrue);
      expect(autoAndroid14.resolved, GlassQuality.high);

      const GlassQualityResolver batterySaver = GlassQualityResolver(
        preference: GlassQuality.high,
        shaderSupported: true,
        sdkInt: 34,
        batterySaver: true,
      );
      expect(batterySaver.resolved, GlassQuality.low);
    });

    testWidgets('LiquidGlass and GlassBottomNavBar render cleanly in fallback mode',
        (WidgetTester tester) async {
      int selected = 0;
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: buildLumaTheme(
              brightness: Brightness.dark,
              accent: const Color(0xFF007AFF),
              amoled: false,
            ),
            home: Scaffold(
              body: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const LiquidGlass(
                      forceFallback: true,
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('Glass Surface'),
                      ),
                    ),
                    GlassBottomNavBar(
                      currentIndex: selected,
                      onSelect: (int i) => selected = i,
                      destinations: const <GlassNavDestination>[
                        GlassNavDestination(
                          label: 'Photos',
                          icon: Icons.photo_outlined,
                          activeIcon: Icons.photo_rounded,
                        ),
                        GlassNavDestination(
                          label: 'Albums',
                          icon: Icons.folder_outlined,
                          activeIcon: Icons.folder_rounded,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Glass Surface'), findsOneWidget);
      expect(find.text('Photos'), findsOneWidget);
      expect(find.text('Albums'), findsOneWidget);

      await tester.tap(find.text('Albums'));
      await tester.pump();
      expect(selected, 1);
    });
  });

  testWidgets('LumaApp boots with permission-denied UI on non-Android host',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          sharedPreferencesProvider.overrideWithValue(prefs),
          initialSettingsProvider.overrideWithValue(const AppSettings()),
        ],
        child: const LumaApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Photos'), findsOneWidget);
    expect(find.text('Albums'), findsOneWidget);
    expect(find.text('Search'), findsOneWidget);
    expect(find.text('Collections'), findsOneWidget);
    expect(find.text('Allow media access'), findsOneWidget);
  });
}
