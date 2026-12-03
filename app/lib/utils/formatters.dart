/// How the app writes numbers. One place, so every screen says "1448 l" the
/// same way, with the decimal separator of the current language: "72,4 %" in
/// Slovak, "72.4 %" in English.
///
/// The units are the same in every language. Grouping is off on purpose: a
/// tank holds a few thousand litres at most, and "1 448 l" would only make the
/// figures wider.
library;

import 'package:intl/intl.dart';

import '../l10n/app_localizations.dart';

/// Formats per locale and pattern, built once: a list rebuilds every row on
/// every store change.
final Map<(String, String), NumberFormat> _formats = {};

NumberFormat _format(String locale, String pattern) => _formats.putIfAbsent((
  locale,
  pattern,
), () => NumberFormat(pattern, locale));

extension NumberFormatting on AppLocalizations {
  String _fixed1(double value) => _format(localeName, '0.0').format(value);

  String _whole(num value) => _format(localeName, '0').format(value);

  /// 200.0 as "200", 200.5 as "200,5" / "200.5": whole numbers without a
  /// trailing zero. Also what the tank form fills its fields with.
  String formatNumber(double value) => _format(localeName, '0.#').format(value);

  /// A tank measurement: "150 cm", "72,5 cm".
  String formatCm(double cm) => '${formatNumber(cm)} cm';

  /// A whole number of millimetres: "30 mm".
  String formatMm(int mm) => '${_whole(mm)} mm';

  /// A fill level without its unit, for when the "%" is set apart: "72,4".
  String formatPercentValue(double percent) => _fixed1(percent);

  /// A fill level: "72,4 %".
  String formatPercent(double percent) => '${formatPercentValue(percent)} %';

  /// A volume in whole litres: "1448 l".
  String formatLitres(double litres) => '${_whole(litres)} l';

  /// How much is in a tank of how much: "1448 / 2000 l".
  String formatVolumeOfCapacity(double volume, double capacity) =>
      '${_whole(volume)} / ${_whole(capacity)} l';

  /// Air temperature to a tenth of a degree: "18,4 °C".
  String formatTemperature(double celsius) => '${_fixed1(celsius)} °C';

  /// Relative humidity, whole percent: "64 %".
  String formatHumidity(double percent) => '${_whole(percent)} %';

  /// Air pressure, whole hectopascals: "1013 hPa".
  String formatPressure(double hpa) => '${_whole(hpa)} hPa';
}
