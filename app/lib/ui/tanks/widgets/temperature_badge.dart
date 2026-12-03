import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../domain/models/environment.dart';
import '../../../l10n/l10n.dart';
import '../../core/theme.dart';
import '../../core/widgets/icon_badge.dart';

/// The round badge beside the temperature on the tank card.
///
/// Mild weather gets the plain yellow thermometer badge. At the frost mark it
/// turns into an icy disc with a snowflake and twinkling sparkles; at the heat
/// mark into a little sun with slowly turning rays and a pulsing glow.
///
/// The badge is the only place frost and heat are shown, so it does not rely
/// on colour: the snowflake and the rays are shapes, and screen readers get
/// "Mráz" / "Horúco" as the badge's label.
///
/// The badge occupies [size] in layout whatever its look: the sparkles and rays
/// are painted outside that box, so the temperature next to it never moves
/// when the weather turns. The rays reach about 0.3 x [size] past the box:
/// leave that much (14 px at the default size) before the text.
class TemperatureBadge extends StatefulWidget {
  const TemperatureBadge({
    super.key,
    required this.environment,
    this.size = 36,
    this.mildTone,
  });

  final Environment environment;
  final double size;

  /// The plain badge between the marks; the yellow tone when null. Set it
  /// when the badge sits on a surface its default would vanish into.
  final Tone? mildTone;

  /// On the effect layer of each look, for tests.
  static const frostKey = ValueKey('temperature-badge-frost');
  static const heatKey = ValueKey('temperature-badge-heat');

  @override
  State<TemperatureBadge> createState() => _TemperatureBadgeState();
}

enum _Look { mild, frost, heat }

/// One loop of every effect. Long enough that the motion stays in the corner
/// of the eye rather than pulling at it; see [_twinkle] for the faster parts.
const _period = Duration(milliseconds: 4800);

/// Where a still badge rests when motion is reduced: sparkles at their
/// brightest, glow at its widest.
const _restPhase = 0.125;

/// 0..1, twice per [_period] - the twinkle and the glow pulse, 2.4 s each.
double _twinkle(double t, double offset) =>
    0.5 + 0.5 * math.sin(2 * math.pi * (2 * t + offset));

class _TemperatureBadgeState extends State<TemperatureBadge>
    with SingleTickerProviderStateMixin {
  /// Created on the first frost or heat and kept: the mixin allows one ticker
  /// per state, so it is stopped and restarted, never replaced.
  AnimationController? _controller;

  _Look get _look {
    final env = widget.environment;
    if (env.isFreezing) return _Look.frost;
    if (env.isHot) return _Look.heat;
    return _Look.mild;
  }

  bool get _animate =>
      _look != _Look.mild &&
      !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Here rather than in initState: "reduce motion" lives in MediaQuery, and
    // switching it on should stop the badge right away.
    _syncAnimation();
  }

  @override
  void didUpdateWidget(TemperatureBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncAnimation();
  }

  void _syncAnimation() {
    if (_animate) {
      final controller = _controller ??= AnimationController(
        vsync: this,
        duration: _period,
      );
      if (!controller.isAnimating) controller.repeat();
    } else {
      _controller?.stop();
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final size = widget.size;

    final Animation<double> phase = _animate
        ? _controller!
        : const AlwaysStoppedAnimation(_restPhase);

    return switch (_look) {
      _Look.mild => IconBadge(
        icon: Icons.thermostat,
        tone: widget.mildTone ?? colors.yellow,
        size: size,
      ),
      _Look.frost => Semantics(
        label: context.l10n.weatherFrost,
        child: CustomPaint(
          key: TemperatureBadge.frostKey,
          foregroundPainter: _FrostPainter(
            phase: phase,
            color: colors.ice.accent,
          ),
          child: _Disc(
            tone: colors.ice,
            icon: Icons.ac_unit,
            size: size,
            // A hint of the accent at the rim reads as rime on the disc.
            rimMix: 0.35,
            rim: colors.ice.accent,
          ),
        ),
      ),
      _Look.heat => Semantics(
        label: context.l10n.weatherHeat,
        child: CustomPaint(
          key: TemperatureBadge.heatKey,
          painter: _HeatPainter(phase: phase, color: colors.heat.accent),
          child: _Disc(
            tone: colors.heat,
            icon: Icons.thermostat,
            size: size,
            rimMix: 0.5,
          ),
        ),
      ),
    };
  }
}

/// The disc under the icon: flat [Tone.container] in the middle, where the
/// icon sits, warming or frosting towards the edge.
///
/// The icon's contrast is measured against the flat middle only; the edge goes
/// at most halfway to the accent, which no icon pixel reaches.
class _Disc extends StatelessWidget {
  const _Disc({
    required this.tone,
    required this.icon,
    required this.size,
    required this.rimMix,
    this.rim,
  });

  final Tone tone;
  final IconData icon;
  final double size;
  final double rimMix;
  final Color? rim;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: rim == null ? null : Border.all(color: rim!, width: 1.5),
        gradient: RadialGradient(
          colors: [
            tone.container,
            tone.container,
            Color.lerp(tone.container, tone.accent, rimMix)!,
          ],
          stops: const [0, 0.55, 1],
        ),
      ),
      child: Icon(icon, size: size * 0.5, color: tone.onContainer),
    );
  }
}

/// Three four-pointed sparkles around the icy disc, each twinkling in its own
/// time. All on the side away from the text: up-left, up, and left.
class _FrostPainter extends CustomPainter {
  _FrostPainter({required this.phase, required this.color})
    : super(repaint: phase);

  final Animation<double> phase;
  final Color color;

  /// Direction in degrees (0 = right, clockwise), distance in disc radii,
  /// sparkle size as a share of the badge, and twinkle offset.
  static const _sparkles = [
    (-135.0, 1.32, 0.22, 0.0),
    (-75.0, 1.40, 0.15, 1 / 3),
    (160.0, 1.30, 0.17, 2 / 3),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;

    for (final (degrees, distance, share, offset) in _sparkles) {
      final glint = _twinkle(phase.value, offset);
      final angle = degrees * math.pi / 180;
      final at =
          center + Offset(math.cos(angle), math.sin(angle)) * radius * distance;
      final half = size.shortestSide * share * (0.6 + 0.4 * glint) / 2;

      canvas.drawPath(
        _star(at, half),
        Paint()..color = color.withValues(alpha: 0.35 + 0.65 * glint),
      );
    }
  }

  /// A four-pointed star with curved, pinched sides.
  static Path _star(Offset c, double half) {
    final waist = half * 0.16;
    return Path()
      ..moveTo(c.dx, c.dy - half)
      ..quadraticBezierTo(c.dx + waist, c.dy - waist, c.dx + half, c.dy)
      ..quadraticBezierTo(c.dx + waist, c.dy + waist, c.dx, c.dy + half)
      ..quadraticBezierTo(c.dx - waist, c.dy + waist, c.dx - half, c.dy)
      ..quadraticBezierTo(c.dx - waist, c.dy - waist, c.dx, c.dy - half)
      ..close();
  }

  @override
  bool shouldRepaint(_FrostPainter old) =>
      old.phase != phase || old.color != color;
}

/// A pulsing glow behind the sun disc and eight rays around it, long and
/// short in turn, turning a quarter per [_period].
class _HeatPainter extends CustomPainter {
  _HeatPainter({required this.phase, required this.color})
    : super(repaint: phase);

  final Animation<double> phase;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    final t = phase.value;
    final pulse = _twinkle(t, 0);

    canvas.drawCircle(
      center,
      radius * 1.05,
      Paint()
        ..color = color.withValues(alpha: 0.30 + 0.25 * pulse)
        ..maskFilter = MaskFilter.blur(
          BlurStyle.normal,
          radius * (0.25 + 0.2 * pulse),
        ),
    );

    final ray = Paint()
      ..color = color
      ..strokeWidth = size.shortestSide * 0.08
      ..strokeCap = StrokeCap.round;

    canvas
      ..save()
      ..translate(center.dx, center.dy)
      // A quarter turn per loop: with long and short rays alternating, the
      // pattern repeats every 90 degrees, so the loop has no seam.
      ..rotate(t * math.pi / 2);
    for (var i = 0; i < 8; i++) {
      final angle = i * math.pi / 4;
      final direction = Offset(math.cos(angle), math.sin(angle));
      final outer = i.isEven ? 1.50 : 1.36;
      canvas.drawLine(
        direction * radius * 1.18,
        direction * radius * outer,
        ray,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_HeatPainter old) =>
      old.phase != phase || old.color != color;
}
