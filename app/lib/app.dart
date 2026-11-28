import 'package:flutter/material.dart';

import 'ui/core/theme.dart';
import 'ui/home/home_shell.dart';

/// The app itself: theme and the home screen. The providers above it are set
/// up in main.dart (config/app_providers.dart), so tests can wrap it in their
/// own.
class BlueNodeApp extends StatelessWidget {
  const BlueNodeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'blue-node',
      theme: lightTheme,
      darkTheme: darkTheme,
      // Follows the phone; both modes were checked against their own surface
      // rather than one being an automatic flip of the other.
      themeMode: ThemeMode.system,
      home: const HomeShell(),
    );
  }
}
