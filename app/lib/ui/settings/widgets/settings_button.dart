import 'package:flutter/material.dart';

import '../../../l10n/l10n.dart';
import '../settings_screen.dart';

/// The gear at the right end of the home screen's app bar, after the refresh
/// button. Both tabs carry it, so the settings are one tap away from either.
class SettingsButton extends StatelessWidget {
  const SettingsButton({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: () => Navigator.of(
        context,
      ).push<void>(MaterialPageRoute(builder: (_) => const SettingsScreen())),
      icon: const Icon(Icons.settings),
      tooltip: context.l10n.settingsTitle,
    );
  }
}
