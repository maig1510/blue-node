import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../data/services/api_exception.dart';
import '../../data/stores/device_store.dart';
import '../../data/stores/tank_store.dart';
import '../../domain/models/device.dart';
import '../../domain/models/tank.dart';
import '../../domain/models/tank_shape.dart';
import '../../l10n/l10n.dart';
import '../../utils/formatters.dart';
import '../core/api_error_text.dart';
import '../core/widgets/messages.dart';
import 'tank_shape_text.dart';

/// Create or edit a tank.
///
/// One screen for both: the fields are identical, and the only difference is
/// whether saving POSTs or PATCHes. Pass [tank] to edit.
class TankFormScreen extends StatefulWidget {
  const TankFormScreen({super.key, this.tank});

  final Tank? tank;

  @override
  State<TankFormScreen> createState() => _TankFormScreenState();
}

class _TankFormScreenState extends State<TankFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _heightController = TextEditingController();

  /// One controller per dimension key. Kept across shape changes so that
  /// flipping to another shape and back does not lose what was typed.
  final Map<String, TextEditingController> _dimensions = {};

  late TankShape _shape;

  /// Which device should watch this tank. The backend models the assignment on
  /// the device (devices.tank_id), so this becomes a second request after the
  /// tank itself is saved.
  int? _deviceId;

  bool _saving = false;
  bool _numbersFilled = false;

  bool get _isEdit => widget.tank != null;

  @override
  void initState() {
    super.initState();

    final tank = widget.tank;
    _shape = tank == null ? TankShape.values.first : tank.shapeInfo;

    if (tank != null) {
      _nameController.text = tank.name;
      _deviceId = context.read<DeviceStore>().forTank(tank.id).firstOrNull?.id;
    }
  }

  /// The numbers are filled in here rather than in initState: they are
  /// written in the language's decimal separator, and the language is an
  /// inherited dependency initState cannot read. Once ([_numbersFilled]) - a
  /// later language change must not overwrite what the user typed.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final tank = widget.tank;
    if (_numbersFilled || tank == null) return;
    _numbersFilled = true;

    // The fields accept both separators, so either way it parses back.
    final l10n = context.l10n;
    _heightController.text = l10n.formatNumber(tank.heightCm);
    tank.dimensions.forEach((key, value) {
      _controllerFor(key).text = l10n.formatNumber(value);
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _heightController.dispose();
    for (final controller in _dimensions.values) {
      controller.dispose();
    }
    super.dispose();
  }

  TextEditingController _controllerFor(String key) =>
      _dimensions.putIfAbsent(key, TextEditingController.new);

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    // Looked up before the first await: after it the screen may be gone.
    final tanks = context.read<TankStore>();
    final devices = context.read<DeviceStore>();
    final l10n = context.l10n;

    // Only the fields of the selected shape: a leftover diameter_cm on a box
    // would be rejected by the API, which forbids unknown keys.
    final dimensions = {
      for (final dimension in _shape.dimensions)
        dimension.key: _parseNumber(_controllerFor(dimension.key).text)!,
    };

    final tank = Tank(
      id: widget.tank?.id ?? 0,
      name: _nameController.text.trim(),
      shape: _shape.value,
      heightCm: _parseNumber(_heightController.text)!,
      dimensions: dimensions,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    try {
      final saved = _isEdit
          ? await tanks.update(widget.tank!.id, tank)
          : await tanks.create(tank);

      await _applyDeviceAssignment(devices, saved.id, l10n);

      if (!mounted) return;
      Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showMessage(context, l10n.apiError(e), isError: true);
    }
  }

  /// Point the chosen device at this tank, and release the previous one.
  ///
  /// Saved separately from the tank, so this is the one place a half-success
  /// is possible: the tank exists but the sensor is not attached. That has to
  /// be said out loud rather than swallowed, hence its own try/catch.
  Future<void> _applyDeviceAssignment(
    DeviceStore devices,
    int tankId,
    AppLocalizations l10n,
  ) async {
    final previous = devices.forTank(tankId).firstOrNull?.id;
    if (previous == _deviceId) return;

    try {
      if (previous != null) {
        await devices.assignToTank(previous, null);
      }
      if (_deviceId != null) {
        await devices.assignToTank(_deviceId!, tankId);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      showMessage(
        context,
        l10n.tankFormAssignFailed(l10n.apiError(e)),
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // watch: if the device list is still loading when the form opens, the
    // sensor dropdown fills in once it arrives.
    final devices = context.watch<DeviceStore>().devices;
    final tanks = context.watch<TankStore>();
    final l10n = context.l10n;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? l10n.tankFormEditTitle : l10n.tanksAdd),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _nameController,
              decoration: InputDecoration(
                labelText: l10n.commonName,
                border: const OutlineInputBorder(),
              ),
              textCapitalization: TextCapitalization.sentences,
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? l10n.tankFormNameRequired
                  : null,
            ),
            const SizedBox(height: 16),

            DropdownButtonFormField<TankShape>(
              initialValue: _shape,
              decoration: InputDecoration(
                labelText: l10n.tankShape,
                border: const OutlineInputBorder(),
              ),
              items: [
                for (final shape in TankShape.values)
                  DropdownMenuItem(
                    value: shape,
                    child: Text(l10n.tankShapeName(shape)),
                  ),
              ],
              onChanged: (shape) {
                if (shape != null) setState(() => _shape = shape);
              },
            ),
            const SizedBox(height: 16),

            // Rebuilt whenever the shape changes - this is the whole reason
            // TankShape carries its dimension list.
            for (final dimension in _shape.dimensions) ...[
              _NumberField(
                controller: _controllerFor(dimension.key),
                label: l10n.tankDimensionName(dimension),
                helper: l10n.tankDimensionHint(dimension),
              ),
              const SizedBox(height: 16),
            ],

            _NumberField(
              controller: _heightController,
              label: l10n.tankFormHeight,
              helper: l10n.tankFormHeightHint,
            ),
            const SizedBox(height: 16),

            DropdownButtonFormField<int?>(
              initialValue: _deviceId,
              // Full width, so a long "(meria …)" label is cut with an
              // ellipsis instead of overflowing the field.
              isExpanded: true,
              decoration: InputDecoration(
                labelText: l10n.tankFormSensor,
                border: const OutlineInputBorder(),
                helperText: l10n.tankFormSensorHint,
              ),
              items: [
                DropdownMenuItem(
                  value: null,
                  child: Text(l10n.tankFormNoSensor),
                ),
                for (final device in devices) _deviceItem(l10n, device, tanks),
              ],
              onChanged: (id) => setState(() => _deviceId = id),
            ),
            const SizedBox(height: 32),

            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(_isEdit ? l10n.commonSaveChanges : l10n.tanksAdd),
            ),
          ],
        ),
      ),
    );
  }

  /// A sensor to pick, greyed out when it already watches another tank.
  ///
  /// Picking it would move it over without a word, and the other tank would
  /// quietly lose its level. Free it on that tank (or on the device) first.
  DropdownMenuItem<int?> _deviceItem(
    AppLocalizations l10n,
    Device device,
    TankStore tanks,
  ) {
    final otherTankId = device.tankId;
    final watchesOther = otherTankId != null && otherTankId != widget.tank?.id;
    final otherName = watchesOther ? tanks.byId(otherTankId)?.name : null;
    return DropdownMenuItem(
      value: device.id,
      enabled: !watchesOther,
      child: Text(
        watchesOther
            ? l10n.tankFormSensorElsewhere(
                device.label,
                otherName ?? l10n.tankFormOtherTank,
              )
            : device.label,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

/// A number as typed into the form: with a decimal point or a comma, whichever
/// the keyboard offers - the Slovak one has only the comma.
double? _parseNumber(String text) =>
    double.tryParse(text.trim().replaceAll(',', '.'));

/// A centimetre measurement. Everything a tank is made of is a positive number
/// of centimetres, so the validation is the same every time.
class _NumberField extends StatelessWidget {
  const _NumberField({
    required this.controller,
    required this.label,
    this.helper,
  });

  final TextEditingController controller;
  final String label;
  final String? helper;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        helperText: helper,
        helperMaxLines: 2,
        suffixText: 'cm',
        border: const OutlineInputBorder(),
      ),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
      validator: (value) {
        final number = _parseNumber(value ?? '');
        if (number == null) return context.l10n.tankFormNumberRequired;
        if (number <= 0) return context.l10n.tankFormMustBePositive;
        return null;
      },
    );
  }
}
