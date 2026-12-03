import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/stores/device_store.dart';
import '../../data/stores/settings_store.dart';
import '../../data/stores/tank_store.dart';
import '../../l10n/l10n.dart';
import '../core/widgets/icon_badge.dart';
import '../core/widgets/messages.dart';
import 'widgets/language_dialog.dart';
import 'widgets/server_dialog.dart';

/// The app's own settings: the language and the server it talks to.
///
/// Each row shows the current value and opens a dialog to change it; a change
/// applies at once and stays across restarts (SettingsStore).
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _editServer(BuildContext context) async {
    final settings = context.read<SettingsStore>();
    final tanks = context.read<TankStore>();
    final devices = context.read<DeviceStore>();
    final l10n = context.l10n;

    final url = await showServerDialog(context, current: settings.apiBaseUrl);
    if (url == null || url == settings.apiBaseUrl) return;

    await settings.setApiBaseUrl(url);
    // Everything in memory came from the old server: start the lists over
    // rather than show its tanks under the new address.
    unawaited(tanks.reload());
    unawaited(devices.reload());
    if (context.mounted) showMessage(context, l10n.settingsServerChanged);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final settings = context.watch<SettingsStore>();

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          ListTile(
            leading: const IconBadge(icon: Icons.translate),
            title: Text(l10n.settingsLanguage),
            subtitle: Text(languageLabel(l10n, settings.locale)),
            onTap: () => showLanguageDialog(context),
          ),
          ListTile(
            leading: const IconBadge(icon: Icons.dns_outlined),
            title: Text(l10n.settingsServer),
            subtitle: Text(
              settings.usesDefaultApiBase
                  ? l10n.settingsServerDefault(settings.apiBaseUrl)
                  : settings.apiBaseUrl,
            ),
            onTap: () => _editServer(context),
          ),
        ],
      ),
    );
  }
}
