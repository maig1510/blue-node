import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/stores/device_store.dart';
import '../../data/stores/tank_store.dart';
import '../../domain/models/device.dart';
import '../core/theme.dart';
import '../core/widgets/async_view.dart';
import '../core/widgets/brand.dart';
import '../core/widgets/icon_badge.dart';
import '../core/widgets/list_card.dart';
import '../core/widgets/time_ago.dart';
import '../onboarding/add_device_screen.dart';
import 'device_detail_screen.dart';
import 'widgets/device_chips.dart';

/// Every registered node.
///
/// Nodes are added through the onboarding wizard (the "Pridať zariadenie" button): it
/// pairs with the node over BLE, gives it WiFi and registers it. A node that
/// skipped onboarding never shows up here - ingest drops its data.
class DevicesScreen extends StatelessWidget {
  const DevicesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        // The screen's name is on the navigation bar; the top carries the brand.
        title: const BlueNodeWordmark(),
        actions: [
          IconButton(
            onPressed: () => context.read<DeviceStore>().refresh(),
            icon: const Icon(Icons.refresh),
            tooltip: 'Obnoviť',
          ),
        ],
      ),
      // Listens to the tanks too, so a tank rename shows up in the subtitle
      // without a reload.
      body: Consumer2<DeviceStore, TankStore>(
        builder: (context, store, tanks, _) {
          return AsyncView(
            loading: store.loading,
            loaded: store.loaded,
            error: store.error,
            isEmpty: store.devices.isEmpty,
            emptyMessage:
                'Žiadne zariadenia.\nPridaj prvé tlačidlom Pridať zariadenie - '
                'spáruješ ho cez Bluetooth a nastavíš mu WiFi.',
            onRetry: store.refresh,
            child: RefreshIndicator(
              onRefresh: store.refresh,
              child: ListView.builder(
                // Room under the last card for the "Pridať zariadenie" button.
                padding: const EdgeInsets.only(bottom: 88),
                itemCount: store.devices.length,
                itemBuilder: (context, index) {
                  final device = store.devices[index];
                  final tank = device.tankId == null
                      ? null
                      : tanks.byId(device.tankId!);

                  return _DeviceTile(
                    device: device,
                    tankName: tank?.name,
                    onTap: () => Navigator.of(context).push<void>(
                      MaterialPageRoute(
                        builder: (_) => DeviceDetailScreen(deviceId: device.id),
                      ),
                    ),
                  );
                },
              ),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        // Both tabs live in one IndexedStack, i.e. one route, and the tanks
        // tab has a FAB of its own: two default hero tags would collide on
        // every navigation.
        heroTag: 'add-device',
        onPressed: () => Navigator.of(context).push<void>(
          MaterialPageRoute(builder: (_) => const AddDeviceScreen()),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Pridať zariadenie'),
      ),
    );
  }
}

/// One node as a card, the way the tank list shows tanks: what it is and
/// whether it is reporting on top, which tank it watches and when it was last
/// heard from underneath.
class _DeviceTile extends StatelessWidget {
  const _DeviceTile({
    required this.device,
    required this.tankName,
    required this.onTap,
  });

  final Device device;
  final String? tankName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tankName = this.tankName;

    return ListCard(
      leading: const IconBadge(icon: Icons.sensors),
      title: device.label,
      // The node id whenever the title is a name: it is what appears in the
      // MQTT topic and in the logs, so it is what you search for when
      // something is wrong. An unnamed node already shows it as its title.
      subtitle: _details(device),
      // The chip, not a coloured dot: the offline yellow is unreadable at dot
      // size on a light surface, and colour on its own never says what it
      // means.
      trailing: deviceStatusChip(device.isOnline),
      // Where a tank card has its level bar, a plain rule - same slot, same
      // height, so the two lists line up.
      bar: Center(
        child: Divider(height: 1, color: theme.colorScheme.outlineVariant),
      ),
      footerStart: Row(
        children: [
          Icon(
            Icons.water_drop_outlined,
            size: 16,
            color: tankName == null
                ? theme.colorScheme.onSurfaceVariant
                : context.colors.water.accent,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              tankName ?? 'bez nádrže',
              overflow: TextOverflow.ellipsis,
              // Same size as a tank name, so the row keeps its height; only
              // quieter.
              style: tankName == null
                  ? TextStyle(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w400,
                    )
                  : null,
            ),
          ),
        ],
      ),
      footerEnd: TimeAgo(device.lastSeenAt),
      onTap: onTap,
    );
  }
}

/// "A4C1F82B70C8 · fw 0.1.0" under a named device's title; null when there is
/// nothing the title does not already say.
String? _details(Device device) {
  final parts = [
    if (device.name != null && device.name!.isNotEmpty) device.nodeId,
    if (device.firmware != null) 'fw ${device.firmware}',
  ];
  return parts.isEmpty ? null : parts.join(' · ');
}
