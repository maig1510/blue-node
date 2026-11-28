import 'package:flutter/material.dart';

import '../../core/widgets/status_chip.dart';

/// The water is running low, see [TankLevel.lowPercentThreshold].
///
/// There is no "plenty of water" counterpart: a tank that is fine says nothing,
/// so a chip on screen always means something wants a look.
StatusChip lowLevelChip() {
  return const StatusChip.warning(
    icon: Icons.warning_amber_rounded,
    label: 'Nízka hladina',
  );
}

/// No level to show: no sensor assigned, or nothing measured yet. Neutral - it
/// is not a fault, but it is not "fine" either.
StatusChip noReadingChip() {
  return const StatusChip.neutral(
    icon: Icons.help_outline,
    label: 'Bez merania',
  );
}
