import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../data/stores/settings_store.dart';
import '../../../l10n/l10n.dart';

/// What [locale] is called on screen: the phone's choice in the current
/// language, every other language by its own name - someone looking for
/// "Slovenčina" will not be reading English.
String languageLabel(AppLocalizations l10n, Locale? locale) => locale == null
    ? l10n.settingsLanguageSystem
    : lookupAppLocalizations(locale).languageName;

/// Pick the app's language.
///
/// A tapped language is tried out at once - the whole app, this dialog
/// included, switches to it - but only OK keeps it. Cancel, the back button
/// or a tap outside the dialog go back to the language from before.
Future<void> showLanguageDialog(BuildContext context) async {
  final settings = context.read<SettingsStore>();
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (_) => const _LanguageDialog(),
  );
  if (confirmed != true) settings.discardLocalePreview();
}

class _LanguageDialog extends StatefulWidget {
  const _LanguageDialog();

  @override
  State<_LanguageDialog> createState() => _LanguageDialogState();
}

class _LanguageDialogState extends State<_LanguageDialog> {
  /// The language ticked in the list; null is "follow the phone".
  late Locale? _selected = context.read<SettingsStore>().locale;

  void _select(Locale? locale) {
    setState(() => _selected = locale);
    context.read<SettingsStore>().previewLocale(locale);
  }

  void _confirm() {
    unawaited(context.read<SettingsStore>().setLocale(_selected));
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final supported = context.read<SettingsStore>().supportedLocales;

    return AlertDialog(
      title: Text(l10n.settingsLanguage),
      contentPadding: const EdgeInsets.symmetric(vertical: 16),
      // null is "follow the phone"; every other value one supported language,
      // so a language added to lib/l10n shows up here without a change.
      content: RadioGroup<Locale?>(
        groupValue: _selected,
        onChanged: _select,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final locale in <Locale?>[null, ...supported])
                RadioListTile<Locale?>(
                  value: locale,
                  title: Text(languageLabel(l10n, locale)),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(onPressed: _confirm, child: Text(l10n.commonOk)),
      ],
    );
  }
}
