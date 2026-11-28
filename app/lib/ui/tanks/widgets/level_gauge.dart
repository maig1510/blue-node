import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme.dart';

/// How full the tank is, as a ring that fills clockwise from the top.
///
/// The ring is always water blue: it shows water, not state. Whether the level
/// is low is said by the chip beside it. Whatever sits in the middle - the
/// percentage, usually - is passed in as [child], so the ring stays a plain
/// gauge and the card decides the typography.
///
/// A new value sweeps the arc over from the old one once and then stops. There
/// is no idle animation: a number that keeps moving reads as "still loading".
class LevelRing extends StatelessWidget {
  const LevelRing({
    super.key,
    required this.fraction,
    this.size = 156,
    this.strokeWidth = 14,
    this.child,
  });

  /// 0.0-1.0; clamped again here so a stray value cannot overdraw the ring.
  final double fraction;
  final double size;
  final double strokeWidth;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return TweenAnimationBuilder<double>(
      // begin is used only on the first build: the ring fills up from empty
      // when the screen opens, and from its last value on every new reading.
      tween: Tween(begin: 0, end: fraction.clamp(0.0, 1.0)),
      duration: const Duration(milliseconds: 800),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => CustomPaint(
        painter: _RingPainter(
          fraction: value,
          strokeWidth: strokeWidth,
          fill: colors.water.accent,
          track: colors.ringTrack,
        ),
        child: child,
      ),
      child: SizedBox.square(
        dimension: size,
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(strokeWidth + 4),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.fraction,
    required this.strokeWidth,
    required this.fill,
    required this.track,
  });

  final double fraction;
  final double strokeWidth;
  final Color fill;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(strokeWidth / 2);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    canvas.drawArc(rect, 0, 2 * math.pi, false, stroke..color = track);

    if (fraction <= 0) return;
    canvas.drawArc(
      rect,
      -math.pi / 2,
      2 * math.pi * fraction,
      false,
      stroke
        ..color = fill
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.fraction != fraction ||
      old.strokeWidth != strokeWidth ||
      old.fill != fill ||
      old.track != track;
}

/// A slim horizontal bar, for list rows where the ring is too much.
class LevelBar extends StatelessWidget {
  const LevelBar({super.key, required this.fraction});

  final double fraction;

  @override
  Widget build(BuildContext context) {
    final water = context.colors.water;

    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: LinearProgressIndicator(
        value: fraction,
        minHeight: 10,
        color: water.accent,
        backgroundColor: water.container,
      ),
    );
  }
}
