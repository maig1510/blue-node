import 'dart:async';

import 'package:flutter/widgets.dart';

/// Re-runs [poll] on a timer while the screen is actually being looked at.
///
/// The detail screens all want the same thing: fetch now, fetch again every
/// few seconds, stop on dispose, and never call setState after the widget is
/// gone. A request can still be in flight when the user navigates away, so
/// [poll] must check `mounted` before touching state - the timer stopping is
/// not enough on its own.
///
/// A tick does nothing
///  * while the previous poll is still running (a slow answer would otherwise
///    pile up requests - the API timeout is longer than [pollInterval]),
///  * while another screen covers this one (a form pushed on top),
///  * while the app is hidden: the timer stops, and the screen polls again
///    the moment it comes back.
mixin PollingState<T extends StatefulWidget> on State<T> {
  Timer? _timer;
  bool _inFlight = false;

  /// Polling was stopped on purpose ([stopPolling]); coming back to the app
  /// must not restart it.
  bool _stopped = false;

  ModalRoute<Object?>? _route;
  AppLifecycleListener? _lifecycle;

  /// How often to re-run [poll].
  Duration get pollInterval => const Duration(seconds: 3);

  /// Fetch and apply. Called immediately, then once per [pollInterval].
  Future<void> poll();

  /// Poll now and keep polling. Also undoes [stopPolling].
  void startPolling() {
    _stopped = false;
    unawaited(_tick());
    _timer ??= Timer.periodic(pollInterval, (_) => unawaited(_tick()));
  }

  /// Poll once now, outside the timer - e.g. after returning from a form -
  /// under the same rules as a tick.
  Future<void> pollNow() => _tick();

  void stopPolling() {
    _stopped = true;
    _cancelTimer();
  }

  Future<void> _tick() async {
    if (_inFlight || !mounted) return;
    // Covered by another route: nothing on screen would show the result.
    if (!(_route?.isCurrent ?? true)) return;

    _inFlight = true;
    try {
      await poll();
    } finally {
      _inFlight = false;
    }
  }

  void _cancelTimer() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: _cancelTimer,
      onShow: () {
        if (!_stopped) startPolling();
      },
    );
    startPolling();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Looked up here, not in the timer: inherited widgets are read during the
    // widget's own lifecycle, not from a callback.
    _route = ModalRoute.of(context);
  }

  @override
  void dispose() {
    _lifecycle?.dispose();
    _cancelTimer();
    super.dispose();
  }
}
