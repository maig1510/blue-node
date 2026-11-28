import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/services/api_exception.dart';
import '../../data/stores/device_store.dart';
import '../../data/stores/tank_store.dart';
import '../../domain/models/device.dart';
import '../../domain/models/environment.dart';
import '../../domain/models/reading.dart';
import '../../utils/formatters.dart';
import '../../utils/time_format.dart';
import '../core/polling_state.dart';
import '../core/theme.dart';
import '../core/widgets/confirm_dialog.dart';
import '../core/widgets/gone_screen.dart';
import '../core/widgets/measured_title.dart';
import '../core/widgets/messages.dart';
import '../core/widgets/pastel_card.dart';
import '../core/widgets/status_chip.dart';
import 'device_form_screen.dart';
import 'widgets/device_chips.dart';

/// One node: what it last measured, how it is set up, and what it is.
///
/// Read-only, like the tank detail: the settings are changed in
/// DeviceFormScreen, behind the pencil in the app bar.
class DeviceDetailScreen extends StatefulWidget {
  const DeviceDetailScreen({super.key, required this.deviceId});

  final int deviceId;

  @override
  State<DeviceDetailScreen> createState() => _DeviceDetailScreenState();
}

class _DeviceDetailScreenState extends State<DeviceDetailScreen>
    with PollingState<DeviceDetailScreen> {
  Reading? _reading;

  /// Set when the device has registered but never reported a measurement.
  bool _noReadings = false;

  @override
  Future<void> poll() async {
    final devices = context.read<DeviceStore>();
    try {
      final reading = await devices.fetchLatest(widget.deviceId);
      if (!mounted) return;
      setState(() {
        _reading = reading;
        // No reading: the node has registered but not measured anything yet.
        _noReadings = reading == null;
      });
    } on ApiException catch (e) {
      // A failed poll keeps the last reading on screen; the next one retries.
      debugPrint('latest reading of device ${widget.deviceId}: $e');
    }
  }

  Future<void> _edit(Device device) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => DeviceFormScreen(device: device)),
    );
    // A new sensor offset changes nothing in the raw distance, but a fresh
    // poll costs nothing and keeps the screen honest.
    unawaited(pollNow());
  }

  Future<void> _confirmDelete(Device device) async {
    final confirmed = await confirmDestructive(
      context,
      title: 'Odstrániť zariadenie?',
      message:
          '„${device.label}" sa odstráni a vráti do továrenského nastavenia. '
          'Znova ho pridáš tlačidlom Pridať zariadenie. História meraní nádrže '
          'zostane.'
          // The node learns it from a retained message, whenever it is next
          // online - worth saying, or "removed" looks like it did nothing.
          '${device.isOnline ? '' : '\n\nZariadenie je teraz offline - vymaže '
                    'sa, keď sa najbližšie pripojí.'}',
      confirmLabel: 'Odstrániť',
    );
    if (!confirmed || !mounted) return;

    // Stop the timer first: the device is about to stop existing, and a poll
    // landing after the delete would show a spurious error.
    stopPolling();
    final devices = context.read<DeviceStore>();
    try {
      await devices.delete(device.id);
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
    return Consumer2<DeviceStore, TankStore>(
      builder: (context, deviceStore, tankStore, _) {
        final device = deviceStore.byId(widget.deviceId);
        if (device == null) {
          // The list is loaded and the device is not in it: removed elsewhere.
          // Before that, it simply has not arrived yet.
          return deviceStore.loaded
              ? const GoneScreen(title: 'Zariadenie už neexistuje')
              : const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                );
        }

        final colors = context.colors;
        final tank = device.tankId == null
            ? null
            : tankStore.byId(device.tankId!);

        return Scaffold(
          appBar: AppBar(
            title: MeasuredTitle(
              name: device.label,
              measuredAt: _reading?.time,
            ),
            actions: [
              IconButton(
                onPressed: () => _edit(device),
                icon: const Icon(Icons.edit_outlined),
                tooltip: 'Upraviť',
              ),
              IconButton(
                onPressed: () => _confirmDelete(device),
                icon: const Icon(Icons.delete_outline),
                tooltip: 'Odstrániť',
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const SizedBox(height: 8),
              _ReadingCard(reading: _reading, noReadings: _noReadings),
              const SizedBox(height: 12),
              PastelCard(
                tone: colors.yellow,
                title: 'Nastavenia',
                soft: true,
                child: Column(
                  children: [
                    InfoRow('Nádrž', tank?.name ?? 'žiadna'),
                    InfoRow('Posun senzora', formatMm(device.sensorOffsetMm)),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              PastelCard(
                tone: colors.blue,
                title: 'Zariadenie',
                soft: true,
                trailing: deviceStatusChip(device.isOnline),
                child: Column(
                  children: [
                    InfoRow('Node ID', device.nodeId),
                    InfoRow('MAC', device.macAddress ?? 'zatiaľ neohlásená'),
                    InfoRow('Firmvér', device.firmware ?? '—'),
                    InfoRow('Naposledy', formatDateTime(device.lastSeenAt)),
                    InfoRow('Registrované', formatDateTime(device.createdAt)),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// The raw distance reading and the air around the node, refreshed while the
/// screen is open.
///
/// Kept plain on purpose - one big number and one line - because this screen
/// is for setting a node up and checking it, not for watching the weather.
class _ReadingCard extends StatelessWidget {
  const _ReadingCard({required this.reading, required this.noReadings});

  final Reading? reading;
  final bool noReadings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final water = context.colors.water;
    final ink = water.onContainer;
    final reading = this.reading;
    final distance = reading?.distanceMm;

    return PastelCard(
      tone: water,
      title: 'Meranie',
      icon: Icons.straighten,
      child: Column(
        children: [
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: distance?.toString() ?? (noReadings ? '—' : '…'),
                  style: theme.textTheme.displayMedium?.copyWith(
                    color: ink,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (distance != null)
                  TextSpan(
                    text: ' mm',
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ),
          ),
          Text(
            noReadings ? 'Zatiaľ nič nenameralo' : 'vzdialenosť k hladine',
            style: theme.textTheme.bodySmall?.copyWith(color: ink),
          ),
          if (reading != null) ...[
            const SizedBox(height: 12),
            Divider(color: ink.withValues(alpha: 0.15), height: 1),
            const SizedBox(height: 12),
            _EnvironmentLine(environment: reading.environment),
          ],
        ],
      ),
    );
  }
}

/// The BME280 values of the newest reading. Shown while the node is being set
/// up, so a sensor that does not answer is noticed before the node is mounted.
class _EnvironmentLine extends StatelessWidget {
  const _EnvironmentLine({required this.environment});

  final Environment? environment;

  @override
  Widget build(BuildContext context) {
    final environment = this.environment;
    if (environment == null) {
      // Every node has a BME280, so its silence is a fault worth a warning.
      return const StatusChip.warning(
        icon: Icons.sensors_off_outlined,
        label: 'Senzor prostredia nehlási hodnoty',
      );
    }
    return Text(
      '${formatTemperature(environment.temperatureC)} · '
      '${formatHumidity(environment.humidityPct)} · '
      '${formatPressure(environment.pressureHpa)}',
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
        color: context.colors.water.onContainer,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}
