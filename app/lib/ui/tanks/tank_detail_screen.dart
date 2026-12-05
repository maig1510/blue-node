import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/services/api_exception.dart';
import '../../data/stores/device_store.dart';
import '../../data/stores/tank_store.dart';
import '../../domain/models/tank.dart';
import '../../domain/models/tank_level.dart';
import '../../l10n/l10n.dart';
import '../../utils/formatters.dart';
import '../core/api_error_text.dart';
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
import '../history/widgets/history_entry_card.dart';
import 'tank_form_screen.dart';
import 'tank_shape_text.dart';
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

  /// The last poll failed; worded in build, so a language change rewords it.
  ApiException? _error;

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
      setState(() => _error = e);
    }
  }

  Future<void> _edit(Tank tank) async {
    await Navigator.of(
      context,
    ).push<void>(MaterialPageRoute(builder: (_) => TankFormScreen(tank: tank)));
    unawaited(pollNow());
  }

  Future<void> _confirmDelete(Tank tank) async {
    final l10n = context.l10n;
    final confirmed = await confirmDestructive(
      context,
      title: l10n.tankDeleteTitle,
      message: l10n.tankDeleteMessage(tank.name),
      confirmLabel: l10n.commonDelete,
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
      showMessage(context, l10n.apiError(e), isError: true);
      startPolling();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<TankStore, DeviceStore>(
      builder: (context, tankStore, deviceStore, _) {
        final l10n = context.l10n;
        final tank = tankStore.byId(widget.tankId);
        if (tank == null) {
          // The list is loaded and the tank is not in it: deleted elsewhere.
          // Before that, it simply has not arrived yet.
          return tankStore.loaded
              ? GoneScreen(title: l10n.tankGone)
              : const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                );
        }

        final devices = deviceStore.forTank(tank.id);
        final colors = context.colors;
        final level = tankStore.levels[tank.id];
        final error = _error;

        return Scaffold(
          appBar: AppBar(
            title: MeasuredTitle(name: tank.name, measuredAt: level?.time),
            actions: [
              IconButton(
                onPressed: () => _edit(tank),
                icon: const Icon(Icons.edit_outlined),
                tooltip: l10n.commonEdit,
              ),
              IconButton(
                onPressed: () => _confirmDelete(tank),
                icon: const Icon(Icons.delete_outline),
                tooltip: l10n.commonDelete,
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (error != null)
                Card(
                  color: Theme.of(context).colorScheme.errorContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(l10n.apiError(error)),
                  ),
                ),
              const SizedBox(height: 8),
              _buildWater(l10n, level, hasSensor: devices.isNotEmpty),
              // The weather comes from the same reading as the level; with no
              // reading there is nothing to show, not even a fault.
              if (level != null) ...[
                const SizedBox(height: 12),
                WeatherCard(environment: level.environment),
              ],
              // Also without a level now: a tank whose sensor was removed
              // still has its history.
              const SizedBox(height: 12),
              HistoryEntryCard(tankId: tank.id),
              const SizedBox(height: 12),
              PastelCard(
                tone: colors.yellow,
                title: l10n.tankInfo,
                soft: true,
                child: Column(
                  children: [
                    InfoRow(l10n.tankShape, l10n.tankShapeName(tank.shapeInfo)),
                    InfoRow(l10n.tankHeight, l10n.formatCm(tank.heightCm)),
                    for (final dimension in tank.shapeInfo.dimensions)
                      InfoRow(
                        l10n.tankDimensionName(dimension),
                        l10n.formatCm(tank.dimensions[dimension.key] ?? 0),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              PastelCard(
                tone: colors.blue,
                title: l10n.tankSensors,
                soft: true,
                child: Column(
                  children: [
                    if (devices.isEmpty)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.sensors_off_outlined),
                        title: Text(l10n.tankNoSensor),
                        subtitle: Text(l10n.tankNoSensorHint),
                      )
                    else
                      for (final device in devices)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const IconBadge(icon: Icons.sensors),
                          title: Text(device.label),
                          subtitle: Text(
                            l10n.tankSensorOffset(
                              l10n.formatMm(device.sensorOffsetMm),
                            ),
                          ),
                          trailing: deviceStatusChip(l10n, device.isOnline),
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

  Widget _buildWater(
    AppLocalizations l10n,
    TankLevel? level, {
    required bool hasSensor,
  }) {
    if (level != null) return WaterCard(level: level);
    if (!_polled) return WaterCard.empty(emptyTitle: l10n.commonLoading);

    // The API says 404 for both; which one it is, the device list knows.
    return WaterCard.empty(
      emptyTitle: l10n.tankNoReading,
      emptyMessage: hasSensor
          ? l10n.tankNothingMeasured
          : l10n.tankNoSensorAssigned,
    );
  }
}
