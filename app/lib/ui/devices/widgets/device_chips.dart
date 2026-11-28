import 'package:flutter/material.dart';

import '../../core/widgets/status_chip.dart';

/// Whether a node is reporting. Shared by the device list, the device detail
/// and the sensor row on a tank, so all three say it the same way.
StatusChip deviceStatusChip(bool isOnline) {
  return isOnline
      ? const StatusChip.good(icon: Icons.wifi, label: 'Online')
      : const StatusChip.warning(icon: Icons.wifi_off, label: 'Offline');
}
