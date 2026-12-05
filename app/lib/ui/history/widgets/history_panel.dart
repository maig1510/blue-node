import 'package:flutter/material.dart';

import '../../../domain/models/history_metric.dart';
import '../../../domain/models/tank_history.dart';
import '../../../l10n/l10n.dart';
import '../../core/theme.dart';
import '../../core/widgets/icon_badge.dart';
import '../chart_series.dart';
import '../history_text.dart';
import 'history_chart.dart';

/// One metric of the history: its name, its lowest and highest value over
/// the period, and its chart. The level's panel also switches between
/// percent and litres.
///
/// On the soft wash of the metric's tone, like the sections of the tank
/// screen, with everything on it in the tone's ink - so the four panels read
/// as four colours down the page. The hue is decoration: each panel is
/// still titled.
class HistoryPanel extends StatelessWidget {
  const HistoryPanel({
    super.key,
    required this.metric,
    required this.unit,
    required this.history,
    required this.timeAxis,
    this.selectedX,
    this.onSelect,
    this.onUnitChanged,
  });

  final HistoryMetric metric;

  /// The level's unit; ignored by the other metrics.
  final LevelUnit unit;

  final TankHistory history;
  final TimeAxis timeAxis;
  final double? selectedX;
  final ValueChanged<double>? onSelect;
  final ValueChanged<LevelUnit>? onUnitChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final colors = context.colors;
    final style = historyMetricStyle(colors, metric);
    final tone = style.tone;
    final ink = tone.onContainer;
    final muted = ink.withValues(alpha: 0.8);
    final background = tone.soft(colors.background);
    final series = ChartSeries.of(history.points, metric, unit, history.bucket);
    final onUnitChanged = this.onUnitChanged;

    return Material(
      color: background,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                // A white disc: the tone's own container would vanish into
                // the wash around it.
                IconBadge(
                  icon: style.icon,
                  tone: Tone(
                    accent: tone.accent,
                    container: colors.card,
                    onContainer: ink,
                  ),
                  size: 32,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // "Tlak · hPa": the numbers in the chart carry no
                      // unit of their own.
                      Text.rich(
                        TextSpan(
                          text: l10n.historyMetricName(metric),
                          children: [
                            TextSpan(
                              text:
                                  ' · ${l10n.historyMetricUnit(metric, unit)}',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: muted,
                              ),
                            ),
                          ],
                        ),
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: ink,
                        ),
                      ),
                      if (series case ChartSeries(
                        :final lowest?,
                        :final highest?,
                      ))
                        Text(
                          l10n.historyMinMax(
                            l10n.formatMetric(metric, unit, lowest),
                            l10n.formatMetric(metric, unit, highest),
                          ),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: muted,
                          ),
                        ),
                    ],
                  ),
                ),
                if (metric == HistoryMetric.level && onUnitChanged != null)
                  SegmentedButton<LevelUnit>(
                    segments: [
                      for (final unit in LevelUnit.values)
                        ButtonSegment(
                          value: unit,
                          label: Text(l10n.historyUnitSymbol(unit)),
                          tooltip: l10n.historyUnitLabel(unit),
                        ),
                    ],
                    selected: {unit},
                    showSelectedIcon: false,
                    // In the panel's ink, the chosen unit on a white pill,
                    // rather than the app's green selection on blue.
                    style: SegmentedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      foregroundColor: ink,
                      selectedForegroundColor: ink,
                      selectedBackgroundColor: colors.card,
                      side: BorderSide(color: ink.withValues(alpha: 0.3)),
                    ),
                    onSelectionChanged: (selected) =>
                        onUnitChanged(selected.single),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (series.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Text(
                  l10n.historyMetricEmpty,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(color: muted),
                ),
              )
            else
              SizedBox(
                height: 180,
                child: HistoryChart(
                  series: series,
                  from: history.from,
                  to: history.to,
                  valueAxis: series.axis(
                    fixed: fixedAxis(
                      metric,
                      unit,
                      capacityL: history.capacityL,
                    ),
                  ),
                  tone: tone,
                  background: background,
                  timeAxis: timeAxis,
                  selectedX: selectedX,
                  onSelect: onSelect,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
