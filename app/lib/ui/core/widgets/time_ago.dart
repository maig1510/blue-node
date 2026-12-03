import 'dart:async';

import 'package:flutter/material.dart';

import '../../../l10n/l10n.dart';
import '../../../utils/time_format.dart';

/// [agoLabel] that stays true: it re-reads the clock every 30 seconds, so a
/// list that is not refreshed does not go on saying "2 min ago" for an hour.
class TimeAgo extends StatefulWidget {
  const TimeAgo(this.time, {super.key, this.style});

  final DateTime? time;
  final TextStyle? style;

  @override
  State<TimeAgo> createState() => _TimeAgoState();
}

class _TimeAgoState extends State<TimeAgo> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => setState(() {}),
    );
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Text(
      context.l10n.agoLabel(widget.time, now: DateTime.now()),
      style: widget.style,
    );
  }
}
