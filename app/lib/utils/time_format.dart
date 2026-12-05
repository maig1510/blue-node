/// How the app says when something happened. One place, so the tank and the
/// device screens put times the same way, in the current language.
///
/// The clock is 24-hour in every language; the date takes the language's own
/// order ("20. 11." in Slovak, "Nov 20" in English).
library;

import 'package:intl/intl.dart';

import '../l10n/app_localizations.dart';

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

extension TimeFormatting on AppLocalizations {
  /// "Namerané o 14:02:11" for a reading from today, in local time, and
  /// "Namerané 20. 11. o 14:02" for an older one - seconds only matter while
  /// the readings are still coming in.
  String measuredLabel(DateTime time, {required DateTime now}) {
    final local = time.toLocal();

    return _sameDay(local, now.toLocal())
        ? timeMeasuredToday(DateFormat.Hms(localeName).format(local))
        : timeMeasuredOn(
            DateFormat.MMMd(localeName).format(local),
            DateFormat.Hm(localeName).format(local),
          );
  }

  /// "pred 5 min" - how long ago a device was last heard from. Coarser the
  /// older it is: minutes matter for a node that just dropped off, not for one
  /// that has been gone for days.
  String agoLabel(DateTime? time, {required DateTime now}) {
    if (time == null) return timeNeverSeen;

    final elapsed = now.difference(time);
    if (elapsed.inMinutes < 1) return timeJustNow;
    if (elapsed.inMinutes < 60) return timeMinutesAgo(elapsed.inMinutes);
    if (elapsed.inHours < 24) return timeHoursAgo(elapsed.inHours);
    return timeDaysAgo(elapsed.inDays);
  }

  /// "22. 11. 14:02" in local time, or a dash when there is no time.
  String formatDateTime(DateTime? time) {
    if (time == null) return '—';
    return DateFormat.MMMd(localeName).add_Hm().format(time.toLocal());
  }

  /// A span of whole days: "6. 12. – 10. 12. 2026" in Slovak, "Dec 6 –
  /// Dec 10, 2026" in English. The year is said once when both days share it,
  /// and a single day is just that day.
  String formatDayRange(DateTime firstDay, DateTime lastDay) {
    final first = firstDay.toLocal();
    final last = lastDay.toLocal();
    final full = DateFormat.yMMMd(localeName);
    if (_sameDay(first, last)) return full.format(first);

    final start = first.year == last.year
        ? DateFormat.MMMd(localeName).format(first)
        : full.format(first);
    return '$start – ${full.format(last)}';
  }

  /// How long one point of a history chart stands for: "30 s", "15 min",
  /// "2 h", "1 deň". The short units are the same in every language, like
  /// the ones in formatters.dart; a day is a word.
  String formatBucket(Duration bucket) {
    if (bucket.inDays >= 1) return historyBucketDays(bucket.inDays);
    if (bucket.inHours >= 1) return '${bucket.inHours} h';
    if (bucket.inMinutes >= 1) return '${bucket.inMinutes} min';
    return '${bucket.inSeconds} s';
  }

  /// When a point of a history chart was measured: its day for a daily
  /// point ("6. 12. 2026"), its day and time otherwise ("6. 12. 14:05").
  String formatPointTime(DateTime time, Duration bucket) {
    final local = time.toLocal();
    return bucket.inDays >= 1
        ? DateFormat.yMMMd(localeName).format(local)
        : DateFormat.MMMd(localeName).add_Hm().format(local);
  }
}
