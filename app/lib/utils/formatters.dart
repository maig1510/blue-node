/// How the app writes numbers. One place, so every screen says "1448 l" the
/// same way - and so that the locale-aware version, when the app becomes
/// multilingual, is a change to this file rather than a hunt through widgets.
library;

/// 200.0 as "200", 200.5 as "200.5": whole numbers without a trailing ".0".
String trimNumber(double value) => value == value.roundToDouble()
    ? value.toStringAsFixed(0)
    : value.toStringAsFixed(1);

/// A tank measurement: "150 cm", "72.5 cm".
String formatCm(double cm) => '${trimNumber(cm)} cm';

/// A whole number of millimetres: "30 mm".
String formatMm(int mm) => '$mm mm';

/// A fill level without its unit, for when the "%" is set apart: "72.4".
String formatPercentValue(double percent) => percent.toStringAsFixed(1);

/// A fill level: "72.4 %".
String formatPercent(double percent) => '${formatPercentValue(percent)} %';

/// A volume in whole litres: "1448 l".
String formatLitres(double litres) => '${litres.toStringAsFixed(0)} l';

/// How much is in a tank of how much: "1448 / 2000 l".
String formatVolumeOfCapacity(double volume, double capacity) =>
    '${volume.toStringAsFixed(0)} / ${capacity.toStringAsFixed(0)} l';

/// Air temperature to a tenth of a degree: "18.4 °C".
String formatTemperature(double celsius) => '${celsius.toStringAsFixed(1)} °C';

/// Relative humidity, whole percent: "64 %".
String formatHumidity(double percent) => '${percent.toStringAsFixed(0)} %';

/// Air pressure, whole hectopascals: "1013 hPa".
String formatPressure(double hpa) => '${hpa.toStringAsFixed(0)} hPa';
