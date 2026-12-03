import 'dart:ui';

import 'package:flutter/foundation.dart';

import '../../config/api_config.dart';
import '../services/settings_service.dart';

/// The user's settings, for the whole app: the language MaterialApp shows and
/// the server ApiClient talks to.
///
/// Changes apply at once - listeners rebuild before the value is written to
/// the phone - and stay across restarts. What a change implies beyond that
/// (the lists reloading from a new server) is up to the caller, see
/// SettingsScreen.
class SettingsStore extends ChangeNotifier {
  SettingsStore(this._service, {required List<Locale> supportedLocales})
    : _supportedLocales = List.unmodifiable(supportedLocales) {
    _storedLocale = _supported(_service.localeTag);
    _locale = _storedLocale;
    _apiBaseOverride = _service.apiBaseUrl;
  }

  final SettingsService _service;
  final List<Locale> _supportedLocales;

  /// The language on screen, and the one kept on the phone. They differ only
  /// while a choice is being tried out ([previewLocale]).
  Locale? _locale;
  Locale? _storedLocale;

  String? _apiBaseOverride;

  /// The languages the user can pick from, in the order the app lists them.
  List<Locale> get supportedLocales => _supportedLocales;

  /// The language the app shows; null to follow the phone. While a choice is
  /// being tried out, that one rather than the stored one.
  Locale? get locale => _locale;

  /// The server every request goes to.
  String get apiBaseUrl => _apiBaseOverride ?? defaultApiBase;

  /// True when no address was typed in and the built-in one is used.
  bool get usesDefaultApiBase => _apiBaseOverride == null;

  /// Show the app in [locale] without keeping it: the language dialog tries
  /// each choice out as it is tapped. [setLocale] keeps it,
  /// [discardLocalePreview] goes back to the stored language.
  void previewLocale(Locale? locale) {
    if (locale != null && !_supportedLocales.contains(locale)) {
      throw ArgumentError.value(locale, 'locale', 'not supported');
    }
    if (locale == _locale) return;
    _locale = locale;
    notifyListeners();
  }

  /// Pick a language for good, or null to follow the phone again.
  Future<void> setLocale(Locale? locale) async {
    previewLocale(locale);
    if (locale == _storedLocale) return;
    _storedLocale = locale;
    await _service.setLocaleTag(locale?.toLanguageTag());
  }

  /// Back to the stored language after [previewLocale] - the dialog was
  /// cancelled.
  void discardLocalePreview() => previewLocale(_storedLocale);

  /// Talk to [url] from now on, or to the built-in server when it is null.
  ///
  /// [url] must already be normalised (see `normalizeServerUrl`). Typing in
  /// the default itself counts as going back to it, so a later change of the
  /// default reaches this phone too.
  Future<void> setApiBaseUrl(String? url) async {
    final override = url == defaultApiBase ? null : url;
    if (override == _apiBaseOverride) return;
    _apiBaseOverride = override;
    notifyListeners();
    await _service.setApiBaseUrl(override);
  }

  /// [tag] as one of the supported locales. A language the app no longer
  /// ships reads as "follow the phone" rather than failing the start.
  Locale? _supported(String? tag) {
    if (tag == null) return null;
    for (final locale in _supportedLocales) {
      if (locale.toLanguageTag() == tag) return locale;
    }
    return null;
  }
}
