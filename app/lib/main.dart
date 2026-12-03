import 'package:flutter/material.dart';

import 'app.dart';
import 'config/app_providers.dart';
import 'data/services/settings_service.dart';

Future<void> main() async {
  // shared_preferences talks to the platform before the first frame.
  WidgetsFlutterBinding.ensureInitialized();
  // Loaded before anything is drawn, so the app starts in the chosen language
  // and the lists load from the chosen server - no flash of the defaults.
  final settings = await SettingsService.create();
  runApp(AppProviders(settings: settings, child: const BlueNodeApp()));
}
