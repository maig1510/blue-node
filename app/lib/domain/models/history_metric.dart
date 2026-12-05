import 'tank_history.dart';

/// What a history chart can show. The order is the order of the panels.
///
/// Types only: the UI names them (`ui/history/history_text.dart`).
enum HistoryMetric { level, temperature, humidity, pressure }

/// How the level is shown: how full, or how much.
enum LevelUnit { percent, litres }

/// One bucket's value of one metric, with the spread inside the bucket.
typedef MetricValue = ({double value, double min, double max});

extension HistoryPointValues on HistoryPoint {
  /// The value of [metric] in this bucket, or null when it has none - for the
  /// level in [unit].
  MetricValue? valueOf(HistoryMetric metric, LevelUnit unit) =>
      switch (metric) {
        HistoryMetric.level => switch (unit) {
          LevelUnit.percent => _value(percent, percentMin, percentMax),
          LevelUnit.litres => _value(volumeL, volumeMinL, volumeMaxL),
        },
        HistoryMetric.temperature => _value(
          temperatureC,
          temperatureMinC,
          temperatureMaxC,
        ),
        HistoryMetric.humidity => _value(
          humidityPct,
          humidityMinPct,
          humidityMaxPct,
        ),
        HistoryMetric.pressure => _value(
          pressureHpa,
          pressureMinHpa,
          pressureMaxHpa,
        ),
      };
}

/// The extremes travel with the average; one missing is read as no spread
/// rather than dropping the value.
MetricValue? _value(double? value, double? min, double? max) =>
    value == null ? null : (value: value, min: min ?? value, max: max ?? value);

/// The value axis a chart of [metric] keeps whatever the data: the level runs
/// from empty to full, so a nearly constant level does not look like a
/// cliff. Null for the others, which are scaled to their data.
({double min, double max})? fixedAxis(
  HistoryMetric metric,
  LevelUnit unit, {
  required double capacityL,
}) => switch (metric) {
  HistoryMetric.level => switch (unit) {
    LevelUnit.percent => (min: 0, max: 100),
    LevelUnit.litres => (min: 0, max: capacityL),
  },
  _ => null,
};
