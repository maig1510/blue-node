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
}
