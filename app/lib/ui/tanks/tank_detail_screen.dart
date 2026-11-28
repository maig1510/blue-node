import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/services/api_exception.dart';
import '../../data/stores/device_store.dart';
import '../../data/stores/tank_store.dart';
import '../../domain/models/tank.dart';
import '../../domain/models/tank_level.dart';
import '../../utils/formatters.dart';
import '../core/polling_state.dart';
import '../core/theme.dart';
import '../core/widgets/confirm_dialog.dart';
import '../core/widgets/gone_screen.dart';
import '../core/widgets/icon_badge.dart';
import '../core/widgets/measured_title.dart';
import '../core/widgets/messages.dart';
import '../core/widgets/pastel_card.dart';
import '../devices/device_detail_screen.dart';
import '../devices/widgets/device_chips.dart';
import 'tank_form_screen.dart';
import 'widgets/water_card.dart';
import 'widgets/weather_card.dart';

/// One tank, with its level refreshed while the screen is open.
class TankDetailScreen extends StatefulWidget {
  const TankDetailScreen({super.key, required this.tankId});

  final int tankId;

  @override
  State<TankDetailScreen> createState() => _TankDetailScreenState();
}

class _TankDetailScreenState extends State<TankDetailScreen>
    with PollingState<TankDetailScreen> {
  /// Set once the first poll has answered, so "nothing measured" can be told
  /// apart from "still loading". The level itself lives in TankStore, which
  /// the list shows too.
  bool _polled = false;

  String? _error;

  @override
  Future<void> poll() async {
    final tanks = context.read<TankStore>();
    try {
      await tanks.fetchLevel(widget.tankId);
      if (!mounted) return;
      setState(() {
        _polled = true;
        _error = null;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    }
  }

  Future<void> _edit(Tank tank) async {
    await Navigator.of(
      context,
    ).push<void>(MaterialPageRoute(builder: (_) => TankFormScreen(tank: tank)));
    unawaited(pollNow());
  }

  Future<void> _confirmDelete(Tank tank) async {
    final confirmed = await confirmDestructive(
      context,
      title: 'Zmazať nádrž?',
      message:
          '„${tank.name}" sa zmaže natrvalo aj s históriou meraní. '
          'Priradený senzor zostane, len sa uvoľní.',
      confirmLabel: 'Zmazať',
    );
    if (!confirmed || !mounted) return;

    // Stop the timer first: the tank is about to stop existing, and a poll
    // landing after the delete would show a spurious error.
    stopPolling();
    // Both looked up before the await: after it the screen may be gone.
    final tanks = context.read<TankStore>();
    final devices = context.read<DeviceStore>();
    try {
      await tanks.delete(tank.id);
      // The backend clears devices.tank_id itself; mirror that in memory.
      devices.forgetTank(tank.id);
      if (!mounted) return;
      Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (!mounted) return;
      showMessage(context, e.message, isError: true);
      startPolling();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<TankStore, DeviceStore>(
      builder: (context, tankStore, deviceStore, _) {
        final tank = tankStore.byId(widget.tankId);
        if (tank == null) {
          // The list is loaded and the tank is not in it: deleted elsewhere.
          // Before that, it simply has not arrived yet.
          return tankStore.loaded
              ? const GoneScreen(title: 'Nádrž už neexistuje')
              : const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                );
        }

        final devices = deviceStore.forTank(tank.id);
        final colors = context.colors;
        final level = tankStore.levels[tank.id];

        return Scaffold(
          appBar: AppBar(
            title: MeasuredTitle(name: tank.name, measuredAt: level?.time),
            actions: [
              IconButton(
                onPressed: () => _edit(tank),
                icon: const Icon(Icons.edit_outlined),
                tooltip: 'Upraviť',
              ),
              IconButton(
                onPressed: () => _confirmDelete(tank),
                icon: const Icon(Icons.delete_outline),
                tooltip: 'Zmazať',
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (_error != null)
                Card(
                  color: Theme.of(context).colorScheme.errorContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(_error!),
                  ),
                ),
              const SizedBox(height: 8),
              _buildWater(level, hasSensor: devices.isNotEmpty),
              // The weather comes from the same reading as the level; with no
              // reading there is nothing to show, not even a fault.
              if (level != null) ...[
                const SizedBox(height: 12),
                WeatherCard(environment: level.environment),
              ],
              const SizedBox(height: 12),
              PastelCard(
                tone: colors.yellow,
                title: 'Nádrž',
                soft: true,
                child: Column(
                  children: [
                    InfoRow('Tvar', tank.shapeInfo.label),
                    InfoRow('Výška', formatCm(tank.heightCm)),
                    for (final field in tank.shapeInfo.fields)
                      InfoRow(
                        field.label,
                        formatCm(tank.dimensions[field.key] ?? 0),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              PastelCard(
                tone: colors.blue,
                title: 'Senzory',
                soft: true,
                child: Column(
                  children: [
                    if (devices.isEmpty)
                      const ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.sensors_off_outlined),
                        title: Text('Žiadny senzor'),
                        subtitle: Text('Prirad ho v záložke Zariadenia.'),
                      )
                    else
                      for (final device in devices)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const IconBadge(icon: Icons.sensors),
                          title: Text(device.label),
                          subtitle: Text(
                            'Posun senzora ${formatMm(device.sensorOffsetMm)}',
                          ),
                          trailing: deviceStatusChip(device.isOnline),
                          onTap: () => Navigator.of(context).push<void>(
                            MaterialPageRoute(
                              builder: (_) =>
                                  DeviceDetailScreen(deviceId: device.id),
                            ),
                          ),
                        ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildWater(TankLevel? level, {required bool hasSensor}) {
    if (level != null) return WaterCard(level: level);
    if (!_polled) return const WaterCard.empty(emptyTitle: 'Načítavam…');

    // The API says 404 for both; which one it is, the device list knows.
    return WaterCard.empty(
      emptyTitle: 'Bez merania',
      emptyMessage: hasSensor
          ? 'Senzor zatiaľ nič nenameral.'
          : 'Nádrž nemá priradený senzor.',
    );
  }
}
