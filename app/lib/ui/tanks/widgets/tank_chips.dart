import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../core/widgets/status_chip.dart';

/// The water is running low, see [TankLevel.lowPercentThreshold].
///
/// There is no "plenty of water" counterpart: a tank that is fine says nothing,
/// so a chip on screen always means something wants a look.
StatusChip lowLevelChip(AppLocalizations l10n) {
  return StatusChip.warning(
    icon: Icons.warning_amber_rounded,
    label: l10n.tankLowLevel,
  );
}

/// No level to show: no sensor assigned, or nothing measured yet. Neutral - it
/// is not a fault, but it is not "fine" either.
StatusChip noReadingChip(AppLocalizations l10n) {
  return StatusChip.neutral(
    icon: Icons.help_outline,
    label: l10n.tankNoReading,
  );
}
