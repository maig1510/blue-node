/// How the history screen words its types: metric names, the presets, the
/// level units, and a metric's values with their units.
library;

import '../../domain/models/history_metric.dart';
import '../../domain/models/history_range.dart';
import '../../l10n/l10n.dart';
import '../../utils/formatters.dart';
import '../../utils/time_format.dart';

extension HistoryText on AppLocalizations {
  String historyMetricName(HistoryMetric metric) => switch (metric) {
    HistoryMetric.level => historyMetricLevel,
    HistoryMetric.temperature => historyMetricTemperature,
    HistoryMetric.humidity => historyMetricHumidity,
    HistoryMetric.pressure => historyMetricPressure,
  };

  /// The preset as its chip says it: "24 h", "7 d".
  String historyPresetChip(HistoryPreset preset) => switch (preset) {
    HistoryPreset.day => historyPresetDay,
    HistoryPreset.week => historyPresetWeek,
    HistoryPreset.month => historyPresetMonth,
    HistoryPreset.year => historyPresetYear,
  };

  /// The preset spelled out, above the charts: "Posledných 7 dní".
  String historyPresetPeriod(HistoryPreset preset) => switch (preset) {
    HistoryPreset.day => historyPeriodDay,
    HistoryPreset.week => historyPeriodWeek,
    HistoryPreset.month => historyPeriodMonth,
    HistoryPreset.year => historyPeriodYear,
  };

  /// The period above the charts: the preset spelled out, or the days.
  String historyRangeLabel(HistoryRange range) => switch (range) {
    PresetRange(:final preset) => historyPresetPeriod(preset),
    CustomRange(:final firstDay, :final lastDay) => formatDayRange(
      firstDay,
      lastDay,
    ),
  };

  String historyUnitSymbol(LevelUnit unit) => switch (unit) {
    LevelUnit.percent => historyUnitPercent,
    LevelUnit.litres => historyUnitLitres,
  };

  String historyUnitLabel(LevelUnit unit) => switch (unit) {
    LevelUnit.percent => historyUnitPercentLabel,
    LevelUnit.litres => historyUnitLitresLabel,
  };

  /// The unit a chart's numbers are in, for the panel's title: "%" or "l"
  /// for the level, "°C", "%", "hPa". Symbols the same in every language,
  /// like the units in formatters.dart.
  String historyMetricUnit(HistoryMetric metric, LevelUnit unit) =>
      switch (metric) {
        HistoryMetric.level => historyUnitSymbol(unit),
        HistoryMetric.temperature => '°C',
        HistoryMetric.humidity => '%',
        HistoryMetric.pressure => 'hPa',
      };

  /// One value with its unit, the way the rest of the app writes it:
  /// "63,1 %", "1260 l", "12,4 °C", "71 %", "1013 hPa".
  String formatMetric(HistoryMetric metric, LevelUnit unit, double value) =>
      switch (metric) {
        HistoryMetric.level => switch (unit) {
          LevelUnit.percent => formatPercent(value),
          LevelUnit.litres => formatLitres(value),
        },
        HistoryMetric.temperature => formatTemperature(value),
        HistoryMetric.humidity => formatHumidity(value),
        HistoryMetric.pressure => formatPressure(value),
      };
}
