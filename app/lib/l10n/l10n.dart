/// The app's texts, in the language the user picked.
///
/// Every text on screen comes from `lib/l10n/app_<language>.arb` through the
/// generated [AppLocalizations]; widgets reach it as `context.l10n`. Numbers
/// and times are formatted through extensions on the same object
/// (`utils/formatters.dart`, `utils/time_format.dart`), so the language and
/// the decimal separator can never disagree.
library;

import 'package:flutter/widgets.dart';

import 'app_localizations.dart';

export 'app_localizations.dart';

extension AppLocalizationsContext on BuildContext {
  /// The texts for this context's locale. Reading it makes the widget rebuild
  /// when the language changes.
  AppLocalizations get l10n => AppLocalizations.of(this);
}
