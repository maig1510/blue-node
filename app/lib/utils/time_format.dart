/// How the app says when something happened. One place, so the tank and the
/// device screens put times the same way.
library;

String _two(int n) => n.toString().padLeft(2, '0');

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// "Namerané o 14:02:11" for a reading from today, in local time, and
/// "Namerané 20. 11. o 14:02" for an older one - seconds only matter while
/// the readings are still coming in.
String measuredLabel(DateTime time, {required DateTime now}) {
  final local = time.toLocal();
  final clock = '${_two(local.hour)}:${_two(local.minute)}';

  return _sameDay(local, now.toLocal())
      ? 'Namerané o $clock:${_two(local.second)}'
      : 'Namerané ${local.day}. ${local.month}. o $clock';
}

/// "pred 5 min" - how long ago a device was last heard from. Coarser the older
/// it is: minutes matter for a node that just dropped off, not for one that
/// has been gone for days.
String agoLabel(DateTime? time, {required DateTime now}) {
  if (time == null) return 'ešte sa neozvalo';

  final elapsed = now.difference(time);
  if (elapsed.inMinutes < 1) return 'práve teraz';
  if (elapsed.inMinutes < 60) return 'pred ${elapsed.inMinutes} min';
  if (elapsed.inHours < 24) return 'pred ${elapsed.inHours} h';
  // Slovak: "pred 1 dňom", but "pred 2 dňami".
  final days = elapsed.inDays;
  return days == 1 ? 'pred 1 dňom' : 'pred $days dňami';
}

/// "22.11. 14:02" in local time, or a dash when there is no time.
String formatDateTime(DateTime? time) {
  if (time == null) return '—';
  final local = time.toLocal();
  return '${_two(local.day)}.${_two(local.month)}. '
      '${_two(local.hour)}:${_two(local.minute)}';
}
