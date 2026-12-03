import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../core/widgets/status_chip.dart';

/// Whether a node is reporting. Shared by the device list, the device detail
/// and the sensor row on a tank, so all three say it the same way.
StatusChip deviceStatusChip(AppLocalizations l10n, bool isOnline) {
  return isOnline
      ? StatusChip.good(icon: Icons.wifi, label: l10n.deviceOnline)
      : StatusChip.warning(icon: Icons.wifi_off, label: l10n.deviceOffline);
}
