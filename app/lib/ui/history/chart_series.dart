/// What a history chart draws, worked out from the points without any
/// widget: the x of a time, the three lines (average, lowest, highest) with
/// their gaps, the value axis and its numbers, and where the time axis gets
/// its labels.
library;

import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';

import '../../domain/models/history_metric.dart';
import '../../domain/models/tank_history.dart';
import '../../l10n/l10n.dart';

/// The x of [time] on a chart: hours of local wall-clock time since the
/// epoch.
///
/// Wall-clock rather than real hours because fl_chart puts the axis labels
/// at whole multiples of their interval: in these units a multiple of 6 is
/// 00:00, 06:00, 12:00 or 18:00 on the phone's clock, and a multiple of 24
/// is a local midnight. The price is the night the clocks go back, when two
/// real hours share one wall-clock hour and a line doubles back for a
/// moment once a year.
double chartX(DateTime time) {
  final t = time.toLocal();
  return DateTime.utc(
        t.year,
        t.month,
        t.day,
        t.hour,
        t.minute,
        t.second,
        t.millisecond,
      ).millisecondsSinceEpoch /
      Duration.millisecondsPerHour;
}

/// The wall-clock time at [x], as a UTC DateTime whose fields read as the
/// local clock - for formatting axis labels, never for arithmetic.
DateTime wallClockAt(double x) => DateTime.fromMillisecondsSinceEpoch(
  (x * Duration.millisecondsPerHour).round(),
  isUtc: true,
);

/// Where a point is drawn: in the middle of its bucket, which is where its
/// average belongs.
double pointX(HistoryPoint point, Duration bucket) =>
    chartX(point.time.add(bucket ~/ 2));

/// The point drawn nearest to [x], or null when there are none.
HistoryPoint? nearestPoint(
  List<HistoryPoint> points,
  Duration bucket,
  double x,
) {
  HistoryPoint? nearest;
  var best = double.infinity;
  for (final point in points) {
    final distance = (pointX(point, bucket) - x).abs();
    if (distance < best) {
      best = distance;
      nearest = point;
    }
  }
  return nearest;
}

/// One metric of a history, as three lines that break at the same gaps.
class ChartSeries {
  const ChartSeries({
    required this.values,
    required this.lows,
    required this.highs,
    required this.isolated,
    required this.lowest,
    required this.highest,
  });

  /// The bucket averages: the line itself.
  final List<FlSpot> values;

  /// The lowest and highest value of each bucket, the band around the line.
  /// [FlSpot.nullSpot] sits at the same places in all three lists - fl_chart
  /// refuses to fill between lines that break differently.
  final List<FlSpot> lows;
  final List<FlSpot> highs;

  /// The x of each point with no neighbour on either side. A line through
  /// one point draws nothing, so these get a dot.
  final Set<double> isolated;

  /// The extremes over the whole period, for the value axis and the
  /// "min · max" line; null when there are no values.
  final double? lowest;
  final double? highest;

  bool get isEmpty => values.isEmpty;

  /// The series of [metric] in [points], the level in [unit].
  ///
  /// The line breaks where readings are missing: when two neighbouring
  /// points lie more than [gapFactor] times the usual spacing apart. The
  /// usual spacing is the bucket - or, when the node measures less often
  /// than the buckets are long, the spacing of the points themselves, so a
  /// node measuring once a minute does not turn a 30-second chart into dots.
  factory ChartSeries.of(
    List<HistoryPoint> points,
    HistoryMetric metric,
    LevelUnit unit,
    Duration bucket,
  ) {
    final present = [
      for (final point in points)
        if (point.valueOf(metric, unit) case final value?) (point.time, value),
    ];
    if (present.isEmpty) {
      return const ChartSeries(
        values: [],
        lows: [],
        highs: [],
        isolated: {},
        lowest: null,
        highest: null,
      );
    }

    final gap =
        _usualSpacing(present.map((p) => p.$1).toList(), bucket) * gapFactor;

    final values = <FlSpot>[];
    final lows = <FlSpot>[];
    final highs = <FlSpot>[];
    final isolated = <double>{};
    var lowest = double.infinity;
    var highest = double.negativeInfinity;

    for (var i = 0; i < present.length; i++) {
      final (time, value) = present[i];
      final brokenBefore = i == 0 || time.difference(present[i - 1].$1) > gap;
      final brokenAfter =
          i == present.length - 1 || present[i + 1].$1.difference(time) > gap;

      if (brokenBefore && i > 0) {
        values.add(FlSpot.nullSpot);
        lows.add(FlSpot.nullSpot);
        highs.add(FlSpot.nullSpot);
      }

      final x = chartX(time.add(bucket ~/ 2));
      values.add(FlSpot(x, value.value));
      lows.add(FlSpot(x, value.min));
      highs.add(FlSpot(x, value.max));
      if (brokenBefore && brokenAfter) isolated.add(x);

      lowest = math.min(lowest, value.min);
      highest = math.max(highest, value.max);
    }

    return ChartSeries(
      values: values,
      lows: lows,
      highs: highs,
      isolated: isolated,
      lowest: lowest,
      highest: highest,
    );
  }

  /// How many usual spacings apart two points may be and still be joined:
  /// one missing bucket is joined over, two are a gap.
  static const gapFactor = 2.5;

  /// The value axis: [fixed] when the metric has one, else the data with a
  /// margin, so the line does not run along the chart's edge.
  ({double min, double max}) axis({({double min, double max})? fixed}) {
    if (fixed != null) return fixed;
    final low = lowest ?? 0;
    final high = highest ?? 1;
    final spread = high - low;
    final margin = spread > 0 ? spread * 0.15 : math.max(1, high.abs() * 0.01);
    return (min: low - margin, max: high + margin);
  }

  /// The spacing of the points when no reading is missing: the lower
  /// quartile of the distances between neighbours, not the median - a
  /// short period with a few outages can be half gaps, and the median would
  /// then be a gap itself and hide them all.
  static Duration _usualSpacing(List<DateTime> times, Duration bucket) {
    if (times.length < 2) return bucket;
    final spacings = [
      for (var i = 1; i < times.length; i++) times[i].difference(times[i - 1]),
    ]..sort();
    final usual = spacings[spacings.length ~/ 4];
    return usual > bucket ? usual : bucket;
  }
}

/// Where the time axis of a period gets its labels and grid lines, and how
/// they read.
///
/// fl_chart offers every whole multiple of [interval] (one hour, or one
/// day); [isTick] keeps the ones worth a label - every sixth hour for a day,
/// Mondays for a month, the first of each month for a year - so the labels
/// fall on times that mean something instead of wherever the period began.
class TimeAxis {
  TimeAxis._(this.interval, this._isTick, this._format);

  factory TimeAxis.forSpan(Duration span) {
    final hours = span.inMinutes / 60;
    if (hours <= 6) return TimeAxis._(1, (_) => true, _hours);
    if (hours <= 12) return TimeAxis._(1, (t) => t.hour % 2 == 0, _hours);
    if (hours <= 30) return TimeAxis._(1, (t) => t.hour % 6 == 0, _hours);
    if (hours <= 54) return TimeAxis._(1, (t) => t.hour % 12 == 0, _hours);

    final days = hours / 24;
    if (days <= 5) return TimeAxis._(24, (_) => true, _days);
    if (days <= 10) return TimeAxis._(24, (t) => t.day.isOdd, _days);
    if (days <= 45) {
      return TimeAxis._(24, (t) => t.weekday == DateTime.monday, _days);
    }
    if (days <= 100) {
      return TimeAxis._(24, (t) => t.day == 1 || t.day == 15, _days);
    }
    if (days <= 400) return TimeAxis._(24, (t) => t.day == 1, _months);
    return TimeAxis._(
      24,
      (t) => t.day == 1 && (t.month == 1 || t.month == 7),
      _monthsWithYear,
    );
  }

  /// The step fl_chart walks the axis in, in hours.
  final double interval;

  final bool Function(DateTime wallClock) _isTick;
  final String Function(String locale, DateTime wallClock) _format;

  bool isTick(double x) => _isTick(wallClockAt(x));

  String label(AppLocalizations l10n, double x) =>
      _format(l10n.localeName, wallClockAt(x));

  static String _hours(String locale, DateTime t) =>
      DateFormat.Hm(locale).format(t);

  static String _days(String locale, DateTime t) =>
      DateFormat.MMMd(locale).format(t);

  static String _months(String locale, DateTime t) =>
      DateFormat.MMM(locale).format(t);

  static String _monthsWithYear(String locale, DateTime t) =>
      DateFormat.yMMM(locale).format(t);
}

/// A round step close to [rough]: 1, 2, 2.5 or 5 times a power of ten, so
/// the value axis reads 0, 25, 50 or 0, 500, 1000 rather than wherever
/// fl_chart's own guess lands.
double niceStep(double rough) {
  if (rough <= 0 || !rough.isFinite) return 1;
  final magnitude = math
      .pow(10, (math.log(rough) / math.ln10).floor())
      .toDouble();
  final fraction = rough / magnitude;
  final nice = fraction <= 1
      ? 1.0
      : fraction <= 2
      ? 2.0
      : fraction <= 2.5
      ? 2.5
      : fraction <= 5
      ? 5.0
      : 10.0;
  return nice * magnitude;
}

/// Whether [value] is a whole multiple of [step], allowing for the float
/// error of a step like 0.1.
bool isMultipleOf(double value, double step) {
  final ratio = value / step;
  return (ratio - ratio.round()).abs() < 1e-9;
}

/// The values a chart's value axis is numbered at, bottom up: the multiples
/// of [step] within [axis]. The ends only when they are round themselves -
/// 0 and 100 % are, a capacity of 1570.8 l or a margin under the data is not.
///
/// The same multiples fl_chart draws its grid lines at, so every number sits
/// on a line.
List<double> valueTicks(({double min, double max}) axis, double step) {
  // A hair of tolerance: 0.3 / 0.1 is 2.9999999999999996, and the 0.3 at
  // the top would be lost to floor().
  final first = (axis.min / step - 1e-9).ceil();
  final last = (axis.max / step + 1e-9).floor();
  return [
    for (var i = first; i <= last; i++)
      // i * step rather than adding up steps: no drift, and 0.1 * 3 prints
      // as 0,3.
      double.parse((i * step).toStringAsPrecision(12)),
  ];
}

/// Whether the number of the line at [value] fits above it, inside the
/// chart: not when the line runs so close to the top that a number of
/// [labelHeight] pixels would stick out over the panel's title. Such a line
/// stays unnumbered - its neighbours below make the scale plain, and a
/// number squeezed under the line would crowd the next one down.
/// [plotHeight] is the drawing area's height in pixels.
bool numberFitsAbove(
  double value,
  ({double min, double max}) axis, {
  required double plotHeight,
  required double labelHeight,
}) {
  final span = axis.max - axis.min;
  if (span <= 0) return false;
  final fromTop = (axis.max - value) / span * plotHeight;
  return fromTop >= labelHeight;
}
