import 'dart:ui';

import 'package:flutter/foundation.dart';

import '../../config/api_config.dart';
import '../../domain/models/history_metric.dart';
import '../../domain/models/history_range.dart';
import '../services/settings_service.dart';

/// The user's settings, for the whole app: the language MaterialApp shows,
/// the server ApiClient talks to, and how the history charts were last set
/// up - which metrics, the level in percent or litres, which period.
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
    _historyMetrics = _knownNames(
      _service.historyMetrics,
      HistoryMetric.values,
    );
    if (_historyMetrics.isEmpty) _historyMetrics = defaultHistoryMetrics;
    _historyLevelUnit =
        _byName(_service.historyLevelUnit, LevelUnit.values) ??
        LevelUnit.percent;
    _historyPreset =
        _byName(_service.historyPreset, HistoryPreset.values) ??
        HistoryPreset.day;
  }

  /// The metrics a history screen shows until the user picks others: the
  /// water and the temperature, the two a tank owner watches most.
  static const defaultHistoryMetrics = {
    HistoryMetric.level,
    HistoryMetric.temperature,
  };

  final SettingsService _service;
  final List<Locale> _supportedLocales;

  /// The language on screen, and the one kept on the phone. They differ only
  /// while a choice is being tried out ([previewLocale]).
  Locale? _locale;
  Locale? _storedLocale;

  String? _apiBaseOverride;

  late Set<HistoryMetric> _historyMetrics;
  late LevelUnit _historyLevelUnit;
  late HistoryPreset _historyPreset;

  /// The languages the user can pick from, in the order the app lists them.
  List<Locale> get supportedLocales => _supportedLocales;

  /// The language the app shows; null to follow the phone. While a choice is
  /// being tried out, that one rather than the stored one.
  Locale? get locale => _locale;

  /// The server every request goes to.
  String get apiBaseUrl => _apiBaseOverride ?? defaultApiBase;

  /// True when no address was typed in and the built-in one is used.
  bool get usesDefaultApiBase => _apiBaseOverride == null;

  /// The metrics the history screen shows; never empty.
  Set<HistoryMetric> get historyMetrics => Set.unmodifiable(_historyMetrics);

  /// The level chart in percent or in litres.
  LevelUnit get historyLevelUnit => _historyLevelUnit;

  /// The preset period the history screen opens with.
  HistoryPreset get historyPreset => _historyPreset;

  /// Show [metrics] in the history from now on. A chart screen without any
  /// chart has nothing to show, so an empty set is refused.
  Future<void> setHistoryMetrics(Set<HistoryMetric> metrics) async {
    if (metrics.isEmpty) {
      throw ArgumentError.value(metrics, 'metrics', 'must not be empty');
    }
    if (setEquals(metrics, _historyMetrics)) return;
    _historyMetrics = Set.of(metrics);
    notifyListeners();
    // Stored in the enum's order, so the same choice is always the same list.
    await _service.setHistoryMetrics([
      for (final metric in HistoryMetric.values)
        if (metrics.contains(metric)) metric.name,
    ]);
  }

  Future<void> setHistoryLevelUnit(LevelUnit unit) async {
    if (unit == _historyLevelUnit) return;
    _historyLevelUnit = unit;
    notifyListeners();
    await _service.setHistoryLevelUnit(unit.name);
  }

  Future<void> setHistoryPreset(HistoryPreset preset) async {
    if (preset == _historyPreset) return;
    _historyPreset = preset;
    notifyListeners();
    await _service.setHistoryPreset(preset.name);
  }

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

  /// The stored [name] as one of [values], or null when it is missing or
  /// names a value this version no longer has.
  static T? _byName<T extends Enum>(String? name, List<T> values) =>
      name == null ? null : values.asNameMap()[name];

  /// The stored [names] that are still known, in a set.
  static Set<T> _knownNames<T extends Enum>(
    List<String>? names,
    List<T> values,
  ) => {for (final name in names ?? const <String>[]) ?_byName(name, values)};
}
