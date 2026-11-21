import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../api/api_client.dart';
import '../models/device.dart';
import '../models/tank_level.dart';
import '../state/device_store.dart';
import '../state/tank_store.dart';
import '../theme.dart';
import '../widgets/async_view.dart';
import '../widgets/polling.dart';
import '../widgets/status_chip.dart';

/// One node: what it is, what it last measured, and the three things a human
/// gets to decide about it.
class DeviceDetailScreen extends StatefulWidget {
  const DeviceDetailScreen({super.key, required this.deviceId});

  final int deviceId;

  @override
  State<DeviceDetailScreen> createState() => _DeviceDetailScreenState();
}

class _DeviceDetailScreenState extends State<DeviceDetailScreen>
    with PollingState<DeviceDetailScreen> {
  final _nameController = TextEditingController();
  final _offsetController = TextEditingController();

  Reading? _reading;

  /// Set when the device has registered but never reported a measurement.
  bool _noReadings = false;

  bool _saving = false;
  bool _initialised = false;

  @override
  void initState() {
    super.initState();
    final device = context.read<DeviceStore>().byId(widget.deviceId);
    if (device != null) _fillForm(device);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _offsetController.dispose();
    super.dispose();
  }

  void _fillForm(Device device) {
    _nameController.text = device.name ?? '';
    _offsetController.text = device.sensorOffsetMm.toString();
    _initialised = true;
  }

  @override
  Future<void> poll() async {
    try {
      final reading = await context.read<ApiClient>().deviceLatest(
        widget.deviceId,
      );
      if (!mounted) return;
      setState(() {
        _reading = reading;
        _noReadings = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      // 404 here means the node has registered but not measured anything yet.
      if (e.isNotFound) setState(() => _noReadings = true);
    }
  }

  Future<void> _save(Device device, int? tankId) async {
    final offset = int.tryParse(_offsetController.text.trim());
    if (offset == null || offset < 0) {
      showMessage(
        context,
        'Posun senzora musí byť celé číslo ≥ 0',
        isError: true,
      );
      return;
    }

    final name = _nameController.text.trim();
    final update = DeviceUpdate()
      // An empty field means "no name", which the API expresses as null - not
      // as an empty string, and not as leaving the field out.
      ..setName(name.isEmpty ? null : name)
      ..setTankId(tankId)
      ..setSensorOffsetMm(offset);

    setState(() => _saving = true);
    try {
      await context.read<DeviceStore>().update(device.id, update);
      if (!mounted) return;
      showMessage(context, 'Uložené');
    } on ApiException catch (e) {
      if (!mounted) return;
      // 409: devices.tank_id is unique - the tank got another sensor in the
      // meantime (the dropdown already greys out the ones it knows about).
      final message = e.statusCode == 409
          ? 'Táto nádrž už má iný senzor. Najprv ho z nej odober.'
          : e.message;
      showMessage(context, message, isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _confirmDelete(Device device) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Odstrániť zariadenie?'),
        content: Text(
          '„${device.label}" sa odstráni a vráti do továrenského nastavenia. '
          'Znova ho pridáš tlačidlom Pridať. História meraní nádrže zostane.'
          // The node learns it from a retained message, whenever it is next
          // online - worth saying, or "removed" looks like it did nothing.
          '${device.isOnline ? '' : '\n\nZariadenie je teraz offline - vymaže '
                    'sa, keď sa najbližšie pripojí.'}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Zrušiť'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Odstrániť'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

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
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (!_initialised) _fillForm(device);

        return Scaffold(
          appBar: AppBar(
            title: Text(device.label),
            actions: [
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
              _ReadingCard(reading: _reading, noReadings: _noReadings),
              const SizedBox(height: 24),

              Row(
                children: [
                  Text(
                    'Identita',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const Spacer(),
                  deviceStatusChip(device.isOnline),
                ],
              ),
              const SizedBox(height: 8),
              _row(context, 'Node ID', device.nodeId),
              _row(context, 'MAC', device.macAddress ?? 'zatiaľ neohlásená'),
              _row(context, 'Firmvér', device.firmware ?? '—'),
              _row(context, 'Naposledy', _formatDateTime(device.lastSeenAt)),
              _row(context, 'Registrované', _formatDateTime(device.createdAt)),

              const SizedBox(height: 24),
              Text('Nastavenia', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 12),

              TextField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Názov',
                  helperText: 'Prázdne pole zobrazí node ID',
                  border: OutlineInputBorder(),
                ),
                textCapitalization: TextCapitalization.sentences,
              ),
              const SizedBox(height: 16),

              DropdownButtonFormField<int?>(
                initialValue: device.tankId,
                decoration: const InputDecoration(
                  labelText: 'Nádrž',
                  border: OutlineInputBorder(),
                ),
                items: [
                  const DropdownMenuItem(value: null, child: Text('Žiadna')),
                  for (final tank in tankStore.tanks)
                    _tankItem(tank.id, tank.name, deviceStore, device),
                ],
                onChanged: (tankId) => _save(device, tankId),
              ),
              const SizedBox(height: 16),

              TextField(
                controller: _offsetController,
                decoration: const InputDecoration(
                  labelText: 'Posun senzora',
                  // This number decides whether the level is right at all, so
                  // it is worth spelling out rather than labelling "offset".
                  helperText:
                      'Koľko mm nad hornou hranou nádrže je čelo senzora',
                  helperMaxLines: 2,
                  suffixText: 'mm',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              ),
              const SizedBox(height: 24),

              FilledButton.icon(
                onPressed: _saving ? null : () => _save(device, device.tankId),
                icon: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_outlined),
                label: const Text('Uložiť'),
              ),
            ],
          ),
        );
      },
    );
  }

  /// A tank to pick, greyed out when another sensor already watches it: a
  /// tank has at most one (devices.tank_id is unique in the backend).
  DropdownMenuItem<int?> _tankItem(
    int tankId,
    String tankName,
    DeviceStore devices,
    Device device,
  ) {
    final holder = devices
        .forTank(tankId)
        .where((other) => other.id != device.id)
        .firstOrNull;
    return DropdownMenuItem(
      value: tankId,
      enabled: holder == null,
      child: Text(
        holder == null ? tankName : '$tankName (senzor ${holder.label})',
      ),
    );
  }

  Widget _row(BuildContext context, String label, String value) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.outline,
              ),
            ),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: theme.textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}

/// The raw distance reading, refreshed while the screen is open.
class _ReadingCard extends StatelessWidget {
  const _ReadingCard({required this.reading, required this.noReadings});

  final Reading? reading;
  final bool noReadings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Center(
          child: Column(
            children: [
              Text(
                reading?.distanceMm?.toString() ?? (noReadings ? '—' : '…'),
                style: theme.textTheme.displayMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  // The water blue: this is a distance to a water surface, and
                  // it is the one number this screen exists for.
                  color: context.colors.water,
                ),
              ),
              Text('mm', style: theme.textTheme.bodyMedium),
              const SizedBox(height: 8),
              Text(
                noReadings
                    ? 'Zatiaľ nič nenameralo'
                    : _formatDateTime(reading?.time),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.outline,
                ),
              ),
              if (reading != null) ...[
                const SizedBox(height: 16),
                _EnvironmentLine(environment: reading!.environment),
              ],
            ],
          ),
        ),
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
      '${environment.temperatureLabel} · ${environment.humidityLabel} · '
      '${environment.pressureLabel}',
      style: Theme.of(context).textTheme.bodyMedium,
    );
  }
}

String _formatDateTime(DateTime? time) {
  if (time == null) return '—';
  final local = time.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(local.day)}.${two(local.month)}. '
      '${two(local.hour)}:${two(local.minute)}:${two(local.second)}';
}
