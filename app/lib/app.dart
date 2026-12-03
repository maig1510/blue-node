import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'data/stores/settings_store.dart';
import 'l10n/app_localizations.dart';
import 'ui/core/theme.dart';
import 'ui/home/home_shell.dart';

/// The app itself: theme, language and the home screen. The providers above
/// it are set up in main.dart (config/app_providers.dart), so tests can wrap
/// it in their own.
class BlueNodeApp extends StatelessWidget {
  const BlueNodeApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Null follows the phone; a phone in a language the app does not speak
    // gets the first supported locale, English (l10n.yaml).
    final locale = context.select<SettingsStore, Locale?>((s) => s.locale);

    return MaterialApp(
      // The brand, the same in every language.
      title: 'blue-node',
      theme: lightTheme,
      darkTheme: darkTheme,
      // Follows the phone; both modes were checked against their own surface
      // rather than one being an automatic flip of the other.
      themeMode: ThemeMode.system,
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const HomeShell(),
    );
  }
}
