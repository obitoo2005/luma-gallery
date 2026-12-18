import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/luma_app.dart';
import 'data/settings/app_settings.dart';
import 'data/settings/settings_repository.dart';
import 'design_system/glass/glass_shader.dart';
import 'services/rust/rust_engine.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  final SharedPreferences prefs = await SharedPreferences.getInstance();
  final AppSettings initialSettings = SettingsRepository(prefs).load();

  await Future.wait<void>(<Future<void>>[
    DeviceProfile.load().then((_) {}),
    ShaderLibrary.load(),
  ]);

  final RustEngine rustEngine = RustEngine();
  // Warm up Rust asynchronously without delaying first frame.
  rustEngine.ensureInitialized();

  runApp(
    ProviderScope(
      overrides: <Override>[
        sharedPreferencesProvider.overrideWithValue(prefs),
        initialSettingsProvider.overrideWithValue(initialSettings),
        rustEngineProvider.overrideWithValue(rustEngine),
      ],
      child: const LumaApp(),
    ),
  );
}
