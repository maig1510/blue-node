import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../domain/models/history_metric.dart';
import '../../../l10n/l10n.dart';
import '../../../utils/formatters.dart';
import '../../core/theme.dart';
import '../chart_series.dart';

/// The icon and the tone a metric is drawn in, wherever it appears: the
/// chip, the panel and its badge, the line.
///
/// Four different hues, so the panels tell apart at a glance down the page:
/// the water blue, warm orange, green and yellow. Not the ice tone for the
/// humidity - its pastel is so pale that a panel washed with it vanished
/// into the light page. The hue is decoration, never meaning on its own:
/// every panel is titled, and the readout names each value by its icon.
({IconData icon, Tone tone}) historyMetricStyle(
  BlueNodeColors colors,
  HistoryMetric metric,
) => switch (metric) {
  HistoryMetric.level => (icon: Icons.water, tone: colors.water),
  HistoryMetric.temperature => (icon: Icons.thermostat, tone: colors.heat),
  HistoryMetric.humidity => (
    icon: Icons.water_drop_outlined,
    tone: colors.green,
  ),
  HistoryMetric.pressure => (icon: Icons.speed, tone: colors.yellow),
};

/// One metric over a period: the line of bucket averages, a band from each
/// bucket's lowest to its highest value, and a dashed line at the point being
/// read.
///
/// Everything in the metric's hue, on the panel's wash of it ([background]):
/// the line is the tone's accent, darkened only as far as it needs to stand
/// out at 3.5:1 ([Tone.markOn]) - the light accents alone are too faint for
/// a line that carries data. Under it, the same hue fades out downwards; the
/// band of each bucket's extremes and the grid are washes of it too. They
/// only back the line.
///
/// The numbers of the value axis stand inside the chart, small, on their
/// grid lines, instead of in a column beside it: a column of fixed width cut
/// off "1012,5" hPa or a big tank's "10000" l, and one the phone's larger
/// font did not fit. Inside, the chart keeps the card's full width and a
/// number has all of it. The unit is in the panel's title.
///
/// [compact] leaves out the axes, the grid and touch, for the small chart on
/// the tank screen.
class HistoryChart extends StatelessWidget {
  const HistoryChart({
    super.key,
    required this.series,
    required this.from,
    required this.to,
    required this.valueAxis,
    required this.tone,
    required this.background,
    this.timeAxis,
    this.selectedX,
    this.onSelect,
    this.compact = false,
  });

  final ChartSeries series;

  /// The period: the chart's x range, whatever the data covers.
  final DateTime from;
  final DateTime to;

  final ({double min, double max}) valueAxis;
  final Tone tone;

  /// What the chart is drawn on: the panel's colour, which the line is
  /// measured against and the numbers are backed with.
  final Color background;

  /// Where the time labels go; required unless [compact].
  final TimeAxis? timeAxis;

  /// The x of the point being read, or null.
  final double? selectedX;

  /// Called with the x the user touched or dragged to.
  final ValueChanged<double>? onSelect;

  final bool compact;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => _build(context, constraints.maxHeight),
  );

  Widget _build(BuildContext context, double height) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final ink = tone.onContainer;
    final line = tone.markOn(background);
    final grid = ink.withValues(alpha: 0.12);
    final labelStyle = theme.textTheme.labelSmall?.copyWith(
      color: ink.withValues(alpha: 0.8),
    );
    final scaler = MediaQuery.textScalerOf(context);
    final timeAxis = this.timeAxis;
    final onSelect = this.onSelect;
    final selectedX = this.selectedX;
    final valueStep = niceStep((valueAxis.max - valueAxis.min) / 4);
    final showAxes = !compact && timeAxis != null;

    // fl_chart lays out the numbers on the lines without the phone's text
    // scale, so they get it here, as a font size. The panel's colour under
    // the digits keeps the data line from striking through them.
    final numberStyle = labelStyle?.copyWith(
      fontSize: scaler.scale(labelStyle.fontSize ?? 11),
      backgroundColor: background.withValues(alpha: 0.85),
    );
    const numberPadding = EdgeInsets.fromLTRB(2, 2, 2, 2);

    // The time labels' row: as tall as their text at the phone's text size,
    // plus the gap SideTitleWidget leaves above them. A fixed height cut
    // their lower half off once the text grew.
    final timeRowHeight = _textHeight(labelStyle, scaler) + _sideTitleSpace + 2;
    final plotHeight = height - (showAxes ? timeRowHeight : 0);
    final numberHeight =
        _textHeight(numberStyle, TextScaler.noScaling) + numberPadding.bottom;

    // An invisible line under each edge of the band: fl_chart fills between
    // two lines, it does not draw a band of its own.
    LineChartBarData edge(List<FlSpot> spots) => LineChartBarData(
      spots: spots,
      color: Colors.transparent,
      barWidth: 0,
      dotData: const FlDotData(show: false),
    );

    return LineChart(
      // Switching periods should replace the chart, not morph one period's
      // line into another's.
      duration: Duration.zero,
      LineChartData(
        minX: chartX(from),
        maxX: chartX(to),
        minY: valueAxis.min,
        maxY: valueAxis.max,
        clipData: const FlClipData.all(),
        lineBarsData: [
          edge(series.lows),
          edge(series.highs),
          LineChartBarData(
            spots: series.values,
            color: line,
            barWidth: compact ? 2 : 1.8,
            isStrokeCapRound: true,
            isStrokeJoinRound: true,
            // The hue fading out under the line, down to the axis.
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  line.withValues(alpha: compact ? 0.3 : 0.25),
                  line.withValues(alpha: 0),
                ],
              ),
            ),
            dotData: FlDotData(
              checkToShowDot: (spot, _) => series.isolated.contains(spot.x),
              getDotPainter: (_, _, _, _) =>
                  FlDotCirclePainter(radius: 2.5, color: line, strokeWidth: 0),
            ),
          ),
        ],
        betweenBarsData: [
          BetweenBarsData(
            fromIndex: 0,
            toIndex: 1,
            color: line.withValues(alpha: 0.2),
          ),
        ],
        extraLinesData: ExtraLinesData(
          // Drawn over the data, so a number is never under the line. The
          // lines themselves are invisible; the grid below draws them.
          horizontalLines: [
            if (showAxes)
              for (final value in valueTicks(valueAxis, valueStep))
                if (numberFitsAbove(
                  value,
                  valueAxis,
                  plotHeight: plotHeight,
                  labelHeight: numberHeight,
                ))
                  HorizontalLine(
                    y: value,
                    color: Colors.transparent,
                    label: HorizontalLineLabel(
                      show: true,
                      alignment: Alignment.topLeft,
                      padding: numberPadding,
                      style: numberStyle,
                      labelResolver: (_) => l10n.formatNumber(value),
                    ),
                  ),
          ],
          verticalLines: [
            if (selectedX != null)
              VerticalLine(
                x: selectedX,
                color: ink,
                strokeWidth: 1,
                dashArray: const [4, 3],
              ),
          ],
        ),
        gridData: FlGridData(
          show: !compact,
          horizontalInterval: valueStep,
          verticalInterval: timeAxis?.interval,
          checkToShowVerticalLine: (x) => timeAxis?.isTick(x) ?? false,
          getDrawingHorizontalLine: (_) => FlLine(color: grid, strokeWidth: 1),
          getDrawingVerticalLine: (_) => FlLine(color: grid, strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        titlesData: !showAxes
            ? const FlTitlesData(show: false)
            : FlTitlesData(
                topTitles: const AxisTitles(),
                rightTitles: const AxisTitles(),
                // The value axis numbers its lines inside the chart instead.
                leftTitles: const AxisTitles(),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: timeRowHeight,
                    interval: timeAxis.interval,
                    // Only the ticks: not wherever the period happens to
                    // begin and end.
                    minIncluded: false,
                    maxIncluded: false,
                    getTitlesWidget: (x, meta) => timeAxis.isTick(x)
                        ? SideTitleWidget(
                            meta: meta,
                            // A tick near either end is moved inward rather
                            // than cut in half.
                            fitInside: SideTitleFitInsideData.fromTitleMeta(
                              meta,
                            ),
                            child: Text(
                              timeAxis.label(l10n, x),
                              style: labelStyle,
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                ),
              ),
        lineTouchData: LineTouchData(
          enabled: onSelect != null,
          // No tooltip: the readout above the panels shows every metric at
          // the touched time at once.
          handleBuiltInTouches: false,
          touchCallback: (event, response) {
            if (onSelect == null || response == null) return;
            if (!event.isInterestedForInteractions) return;
            onSelect(response.touchChartCoordinate.dx);
          },
        ),
      ),
    );
  }
}

/// The gap SideTitleWidget leaves between the chart and a title, by default.
const _sideTitleSpace = 8.0;

/// How tall one line of [style] is, at [scaler].
double _textHeight(TextStyle? style, TextScaler scaler) {
  final painter = TextPainter(
    text: TextSpan(text: '0', style: style),
    textScaler: scaler,
    textDirection: TextDirection.ltr,
  )..layout();
  final height = painter.height;
  painter.dispose();
  return height;
}
