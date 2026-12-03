import 'package:flutter/material.dart';

import '../../domain/models/device.dart';
import '../../l10n/l10n.dart';
import 'widgets/device_settings_fields.dart';

/// Edit the three things a human decides about a node: its name, the tank it
/// watches, and how far its sensor sits above the tank rim.
///
/// The counterpart of TankFormScreen, and saved the same way: nothing changes
/// until "Save changes", then one PATCH and back to the detail. The fields
/// themselves are shared with the add-device wizard.
class DeviceFormScreen extends StatefulWidget {
  const DeviceFormScreen({super.key, required this.device});

  final Device device;

  @override
  State<DeviceFormScreen> createState() => _DeviceFormScreenState();
}

class _DeviceFormScreenState extends State<DeviceFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _settings = DeviceSettings(widget.device);
  bool _saving = false;

  @override
  void dispose() {
    _settings.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    final saved = await saveDeviceSettings(context, widget.device, _settings);
    if (!mounted) return;
    if (saved) {
      Navigator.of(context).pop();
    } else {
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.deviceFormTitle)),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DeviceSettingsFields(device: widget.device, settings: _settings),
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
              label: Text(context.l10n.commonSaveChanges),
            ),
          ],
        ),
      ),
    );
  }
}
