/// Which period a history chart shows: one of the presets reaching back from
/// now, or whole days the user picked.
///
/// Days are local calendar days, from local midnight to local midnight, and
/// all day arithmetic goes through the calendar (`DateTime(y, m, d + n)`)
/// rather than through 24-hour durations: the day the clocks change is 23 or
/// 25 hours long, and "the next day" must still start at midnight.
library;

/// The fixed periods, each reaching back from now.
enum HistoryPreset {
  day(1),
  week(7),
  month(30),
  year(365);

  const HistoryPreset(this.days);

  /// How many days back from now it reaches.
  final int days;
}

/// Midnight starting the local calendar day [time] falls on.
DateTime _dayOf(DateTime time) {
  final local = time.toLocal();
  return DateTime(local.year, local.month, local.day);
}

DateTime _addDays(DateTime day, int days) =>
    DateTime(day.year, day.month, day.day + days);

/// A day as a plain count, for differences that a DST change must not skew.
int _dayNumber(DateTime day) =>
    DateTime.utc(day.year, day.month, day.day).millisecondsSinceEpoch ~/
    Duration.millisecondsPerDay;

sealed class HistoryRange {
  const HistoryRange();

  /// The period this stands for at [now]: [from] included, [to] excluded,
  /// and never past [now] - there is nothing measured there yet.
  ({DateTime from, DateTime to}) resolve(DateTime now);

  /// Whether the period reaches up to now, so new readings keep arriving in
  /// it and the chart should keep refreshing.
  bool isLive(DateTime now);

  /// The period [steps] of its own lengths later (positive) or earlier
  /// (negative), as whole days - what the ‹ › arrows move to.
  CustomRange shifted(int steps, DateTime now);

  /// Whether a later period exists: one that does not start after today.
  bool canShiftForward(DateTime now);
}

/// One of the presets, always ending now.
final class PresetRange extends HistoryRange {
  const PresetRange(this.preset);

  final HistoryPreset preset;

  @override
  ({DateTime from, DateTime to}) resolve(DateTime now) =>
      (from: now.subtract(Duration(days: preset.days)), to: now);

  @override
  bool isLive(DateTime now) => true;

  /// The preset ends now, in the middle of a day, so there is no exact
  /// "previous seven days" of it in whole days. It moves as [asDays] - the
  /// same number of days up to today - so "7 d" and ‹ give the seven days
  /// before the last seven.
  @override
  CustomRange shifted(int steps, DateTime now) =>
      asDays(now).shifted(steps, now);

  /// The same number of whole days, ending today.
  CustomRange asDays(DateTime now) {
    final today = _dayOf(now);
    return CustomRange(_addDays(today, 1 - preset.days), today);
  }

  @override
  bool canShiftForward(DateTime now) => false;

  @override
  bool operator ==(Object other) =>
      other is PresetRange && other.preset == preset;

  @override
  int get hashCode => preset.hashCode;

  @override
  String toString() => 'PresetRange(${preset.name})';
}

/// Whole days, [firstDay] to [lastDay], both included.
final class CustomRange extends HistoryRange {
  /// Any time on the first and on the last day will do; they are cut to
  /// their days. [lastDay] must not come before [firstDay].
  CustomRange(DateTime firstDay, DateTime lastDay)
    : firstDay = _dayOf(firstDay),
      lastDay = _dayOf(lastDay) {
    if (this.lastDay.isBefore(this.firstDay)) {
      throw ArgumentError.value(lastDay, 'lastDay', 'is before firstDay');
    }
  }

  /// Midnight starting the first day, local time.
  final DateTime firstDay;

  /// Midnight starting the last day, local time.
  final DateTime lastDay;

  /// How many calendar days it covers, both ends included.
  int get days => _dayNumber(lastDay) - _dayNumber(firstDay) + 1;

  /// Midnight ending the last day.
  DateTime get _end => _addDays(lastDay, 1);

  @override
  ({DateTime from, DateTime to}) resolve(DateTime now) =>
      (from: firstDay, to: _end.isAfter(now) ? now : _end);

  @override
  bool isLive(DateTime now) => _end.isAfter(now);

  @override
  CustomRange shifted(int steps, DateTime now) => CustomRange(
    _addDays(firstDay, steps * days),
    _addDays(lastDay, steps * days),
  );

  @override
  bool canShiftForward(DateTime now) => lastDay.isBefore(_dayOf(now));

  @override
  bool operator ==(Object other) =>
      other is CustomRange &&
      other.firstDay == firstDay &&
      other.lastDay == lastDay;

  @override
  int get hashCode => Object.hash(firstDay, lastDay);

  @override
  String toString() => 'CustomRange($firstDay, $lastDay)';
}
