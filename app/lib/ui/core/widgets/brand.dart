import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';

/// The blue-node mark: a water drop with a network node inside - a dot and
/// two arcs of signal rising from it. Water, measured over the air.
///
/// The Android launcher icon is the same mark, drawn from the same
/// proportions by `tool/launcher_icon.py`: change both together, then run it.
class BlueNodeLogo extends StatelessWidget {
  const BlueNodeLogo({super.key, this.size = 28, this.semanticLabel});

  final double size;

  /// Null when the mark sits next to the name and would only repeat it.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final logo = CustomPaint(
      size: Size.square(size),
      painter: _LogoPainter(color: context.colors.water.accent),
    );

    return semanticLabel == null
        ? ExcludeSemantics(child: logo)
        : Semantics(label: semanticLabel, image: true, child: logo);
  }
}

class _LogoPainter extends CustomPainter {
  _LogoPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final cx = size.width / 2;

    // The drop: a pointed top easing into a round bottom.
    final tipY = 0.04 * s;
    final bellyY = 0.62 * s;
    final r = 0.34 * s;
    final drop = Path()
      ..moveTo(cx, tipY)
      ..cubicTo(
        cx + 0.10 * s,
        0.20 * s,
        cx + r,
        bellyY - 0.30 * s,
        cx + r,
        bellyY,
      )
      ..arcToPoint(Offset(cx - r, bellyY), radius: Radius.circular(r))
      ..cubicTo(cx - r, bellyY - 0.30 * s, cx - 0.10 * s, 0.20 * s, cx, tipY)
      ..close();

    canvas.drawPath(
      drop,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color.lerp(color, Colors.white, 0.35)!, color],
        ).createShader(Offset.zero & size),
    );

    // The node, and its signal going up.
    final node = Offset(cx, 0.70 * s);
    final ink = Paint()..color = Colors.white;
    canvas.drawCircle(node, 0.075 * s, ink);

    final wave = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.055 * s
      ..strokeCap = StrokeCap.round;
    for (final radius in [0.15 * s, 0.25 * s]) {
      canvas.drawArc(
        Rect.fromCircle(center: node, radius: radius),
        -3 * math.pi / 4,
        math.pi / 2,
        false,
        wave,
      );
    }
  }

  @override
  bool shouldRepaint(_LogoPainter old) => old.color != color;
}

/// The mark and the name, for the top of the main screens: "blue" in the
/// water blue, "-node" in ink.
class BlueNodeWordmark extends StatelessWidget {
  const BlueNodeWordmark({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // 22 sp ExtraBold counts as large text, so the blue needs 3:1 on the
    // background; it has 4.2:1 (light) and 7.9:1 (dark).
    const style = TextStyle(
      fontFamily: 'Nunito',
      fontSize: 22,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.2,
    );

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const BlueNodeLogo(),
        const SizedBox(width: 8),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: 'blue',
                style: TextStyle(color: context.colors.water.accent),
              ),
              TextSpan(
                text: '-node',
                style: TextStyle(color: theme.colorScheme.onSurface),
              ),
            ],
          ),
          style: style,
        ),
      ],
    );
  }
}
