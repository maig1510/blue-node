import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/services/api_exception.dart';
import '../../data/stores/tank_store.dart';
import '../../domain/models/history_range.dart';
import '../../domain/models/tank_history.dart';

/// The state of one history screen: which period it shows, what came back
/// for it, and which point the user is reading.
///
/// What is shown of it - which metrics, percent or litres - is the user's
/// lasting choice and lives in SettingsStore instead; this is only what
/// belongs to the screen while it is open.
class HistoryController extends ChangeNotifier {
  HistoryController(
    this._tanks,
    this.tankId,
    HistoryRange range, {
    DateTime Function()? clock,
  }) : _range = range,
       _clock = clock ?? DateTime.now;

  final TankStore _tanks;
  final int tankId;
  final DateTime Function() _clock;

  HistoryRange _range;
  TankHistory? _history;
  ApiException? _error;
  DateTime? _selected;

  /// Bumped by every period change; an answer for an older period that
  /// arrives late is dropped instead of drawn under the new one's title.
  int _run = 0;

  /// The load in flight for the current period, which a second [load] joins.
  Future<void>? _pending;

  bool _disposed = false;

  HistoryRange get range => _range;

  /// The history of [range], or null until it has arrived. After a failed
  /// refresh it is still the last one that arrived, with [error] set.
  TankHistory? get history => _history;

  /// The last load failed. Cleared by the next one that succeeds.
  ApiException? get error => _error;

  /// Nothing to show yet for this period, and nothing has failed either.
  bool get loading => _history == null && _error == null;

  /// The period still runs up to now: new readings keep arriving.
  bool get isLive => _range.isLive(_clock());

  /// The start of the bucket the user touched, or null.
  DateTime? get selected => _selected;

  /// Show [range] instead. What was loaded belongs to the old period and is
  /// dropped at once; call [load] for the new one.
  void setRange(HistoryRange range) {
    if (range == _range) return;
    _range = range;
    _history = null;
    _error = null;
    _selected = null;
    _run++;
    _pending = null;
    notifyListeners();
  }

  /// Read the point starting at [time] in every chart; null to stop.
  void select(DateTime? time) {
    if (time == _selected) return;
    _selected = time;
    notifyListeners();
  }

  /// Fetch the current period. A call while one is already running for the
  /// same period joins it rather than asking twice - the screen loads when
  /// the period changes and its timer refreshes, and the two can meet.
  Future<void> load() {
    final pending = _pending;
    if (pending != null) return pending;

    late final Future<void> future;
    future = _load().whenComplete(() {
      if (identical(_pending, future)) _pending = null;
    });
    return _pending = future;
  }

  Future<void> _load() async {
    final run = _run;
    // Resolved now, not when the period was chosen: "the last 24 hours"
    // moves on with every refresh.
    final period = _range.resolve(_clock());
    try {
      final history = await _tanks.fetchHistory(
        tankId,
        from: period.from,
        to: period.to,
      );
      if (run != _run || _disposed) return;
      _history = history;
      _error = null;
      // A live period slides on; the point being read may have slid out.
      if (_selected case final selected?
          when !history.points.any((p) => p.time == selected)) {
        _selected = null;
      }
    } on ApiException catch (e) {
      if (run != _run || _disposed) return;
      // The old chart stays: a refresh that failed has not made it wrong.
      _error = e;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
