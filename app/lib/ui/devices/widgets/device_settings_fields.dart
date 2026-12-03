import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../data/services/api_exception.dart';
import '../../../data/stores/device_store.dart';
import '../../../data/stores/tank_store.dart';
import '../../../domain/models/device.dart';
import '../../../l10n/l10n.dart';
import '../../core/api_error_text.dart';
import '../../core/widgets/messages.dart';

/// The values of [DeviceSettingsFields] while they are being edited.
///
/// Owned by the screen that shows the fields (it creates and disposes it), so
/// the screen can save them with [saveDeviceSettings].
class DeviceSettings {
  DeviceSettings(Device device)
    : name = TextEditingController(text: device.name ?? ''),
      offset = TextEditingController(text: '${device.sensorOffsetMm}'),
      tankId = device.tankId;

  final TextEditingController name;
  final TextEditingController offset;
  int? tankId;

  /// The PATCH body. Call only after the form validated: the offset is
  /// parsed without a fallback.
  DeviceUpdate toUpdate() {
    final trimmed = name.text.trim();
    return DeviceUpdate()
      // An empty field means "no name", which the API expresses as null - not
      // as an empty string, and not as leaving the field out.
      ..setName(trimmed.isEmpty ? null : trimmed)
      ..setTankId(tankId)
      ..setSensorOffsetMm(int.parse(offset.text.trim()));
  }

  void dispose() {
    name.dispose();
    offset.dispose();
  }
}

/// The three things a human decides about a node: its name, the tank it
/// watches, and how far its sensor sits above the tank rim.
///
/// One widget for the edit form and the last step of the add-device wizard,
/// so both ask the same way and refuse the same things: a tank that another
/// sensor already watches cannot be picked, and the offset is checked by the
/// form. Put it inside a [Form].
class DeviceSettingsFields extends StatefulWidget {
  const DeviceSettingsFields({
    super.key,
    required this.device,
    required this.settings,
  });

  final Device device;
  final DeviceSettings settings;

  @override
  State<DeviceSettingsFields> createState() => _DeviceSettingsFieldsState();
}

class _DeviceSettingsFieldsState extends State<DeviceSettingsFields> {
  @override
  Widget build(BuildContext context) {
    // watch: if a list is still loading when the fields appear, the dropdown
    // fills in once it arrives.
    final tanks = context.watch<TankStore>().tanks;
    final devices = context.watch<DeviceStore>();
    final l10n = context.l10n;
    final settings = widget.settings;
    final tankId = settings.tankId;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          controller: settings.name,
          decoration: InputDecoration(
            labelText: l10n.commonName,
            helperText: l10n.deviceFormNameHint(widget.device.nodeId),
          ),
          textCapitalization: TextCapitalization.sentences,
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<int?>(
          initialValue: tankId,
          // Full width, so a long "(senzor …)" label is cut with an ellipsis
          // instead of overflowing the field.
          isExpanded: true,
          decoration: InputDecoration(
            labelText: l10n.deviceTank,
            helperText: l10n.deviceFormTankHint,
          ),
          items: [
            DropdownMenuItem(value: null, child: Text(l10n.deviceFormNoTank)),
            for (final tank in tanks)
              _tankItem(l10n, tank.id, tank.name, devices),
            // The current tank before the tank list has arrived: the dropdown
            // insists its value is one of the items, so stand in for it until
            // the real one is there.
            if (tankId != null && !tanks.any((t) => t.id == tankId))
              DropdownMenuItem(value: tankId, child: Text(l10n.commonLoading)),
          ],
          onChanged: (value) => setState(() => settings.tankId = value),
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: settings.offset,
          decoration: InputDecoration(
            labelText: l10n.deviceSensorOffset,
            // This number decides whether the level is right at all, so it is
            // worth spelling out rather than labelling "offset".
            helperText: l10n.deviceFormOffsetHint,
            helperMaxLines: 2,
            suffixText: 'mm',
          ),
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          validator: (value) {
            final offset = int.tryParse(value?.trim() ?? '');
            return offset == null || offset < 0
                ? l10n.deviceFormOffsetInvalid
                : null;
          },
        ),
      ],
    );
  }

  /// A tank to pick, greyed out when another sensor already watches it: a
  /// tank has at most one (devices.tank_id is unique in the backend).
  DropdownMenuItem<int?> _tankItem(
    AppLocalizations l10n,
    int tankId,
    String tankName,
    DeviceStore devices,
  ) {
    final holder = devices
        .forTank(tankId)
        .where((other) => other.id != widget.device.id)
        .firstOrNull;
    return DropdownMenuItem(
      value: tankId,
      enabled: holder == null,
      child: Text(
        holder == null
            ? tankName
            : l10n.deviceFormTankTaken(tankName, holder.label),
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

/// Save [settings] for [device]. True when saved; on failure the reason is
/// shown and the result is false, so the caller only decides whether to leave.
Future<bool> saveDeviceSettings(
  BuildContext context,
  Device device,
  DeviceSettings settings,
) async {
  final devices = context.read<DeviceStore>();
  final l10n = context.l10n;
  try {
    await devices.update(device.id, settings.toUpdate());
    return true;
  } on ApiException catch (e) {
    if (context.mounted) {
      // 409: devices.tank_id is unique - the tank got another sensor in the
      // meantime (the dropdown already greys out the ones it knows about).
      showMessage(
        context,
        e.isConflict ? l10n.deviceFormTankHasSensor : l10n.apiError(e),
        isError: true,
      );
    }
    return false;
  }
}
