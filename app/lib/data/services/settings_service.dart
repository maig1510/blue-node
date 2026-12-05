import 'package:shared_preferences/shared_preferences.dart';

/// The user's settings on the phone: the language, the server address and
/// how the history charts were last set up.
///
/// A typed wrapper over shared_preferences, so the keys and their meaning live
/// in one place. Reads are synchronous - [create] loads everything up front,
/// before the first frame, so the app never starts in the wrong language or
/// against the wrong server. SettingsStore is what the rest of the app talks
/// to; tests replace this class with an in-memory fake.
class SettingsService {
  SettingsService._(this._prefs);

  static const _localeKey = 'locale';
  static const _apiBaseUrlKey = 'api_base_url';
  static const _historyMetricsKey = 'history_metrics';
  static const _historyLevelUnitKey = 'history_level_unit';
  static const _historyPresetKey = 'history_preset';

  /// Load the stored settings. Call once, before runApp.
  static Future<SettingsService> create() async => SettingsService._(
    await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(
        // Only these keys are loaded and may be written: a new setting has to
        // be added here, or reading it fails.
        allowList: {
          _localeKey,
          _apiBaseUrlKey,
          _historyMetricsKey,
          _historyLevelUnitKey,
          _historyPresetKey,
        },
      ),
    ),
  );

  final SharedPreferencesWithCache _prefs;

  /// The chosen language as a BCP 47 tag ("sk", "en"); null to follow the
  /// phone.
  String? get localeTag => _prefs.getString(_localeKey);

  Future<void> setLocaleTag(String? tag) => _put(_localeKey, tag);

  /// The server address the user typed in; null to use the built-in default.
  String? get apiBaseUrl => _prefs.getString(_apiBaseUrlKey);

  Future<void> setApiBaseUrl(String? url) => _put(_apiBaseUrlKey, url);

  /// The metrics the history screen shows, by name; null when never chosen.
  List<String>? get historyMetrics => _prefs.getStringList(_historyMetricsKey);

  Future<void> setHistoryMetrics(List<String> names) =>
      _prefs.setStringList(_historyMetricsKey, names);

  /// The unit of the history's level chart, by name.
  String? get historyLevelUnit => _prefs.getString(_historyLevelUnitKey);

  Future<void> setHistoryLevelUnit(String unit) =>
      _put(_historyLevelUnitKey, unit);

  /// The preset period the history screen opens with, by name.
  String? get historyPreset => _prefs.getString(_historyPresetKey);

  Future<void> setHistoryPreset(String preset) =>
      _put(_historyPresetKey, preset);

  /// Null removes the key: "not set" and "set to the default" are the same
  /// thing, and a removed key follows a changed default.
  Future<void> _put(String key, String? value) =>
      value == null ? _prefs.remove(key) : _prefs.setString(key, value);
}
