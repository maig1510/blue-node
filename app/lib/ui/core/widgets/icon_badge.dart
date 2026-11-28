import 'package:flutter/material.dart';

import '../theme.dart';

/// An icon inside a pastel round badge, for list leading slots, empty states
/// and the readings on the tank card.
class IconBadge extends StatelessWidget {
  const IconBadge({super.key, required this.icon, this.tone, this.size = 40});

  final IconData icon;

  /// Defaults to the water blue - the app's own colour.
  final Tone? tone;
  final double size;

  @override
  Widget build(BuildContext context) {
    // The container with its own ink rather than an accent on a wash of
    // itself: the light yellow accent would sit at 1.4:1 on its background.
    final tone = this.tone ?? context.colors.water;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: tone.container, shape: BoxShape.circle),
      child: Icon(icon, size: size * 0.5, color: tone.onContainer),
    );
  }
}
