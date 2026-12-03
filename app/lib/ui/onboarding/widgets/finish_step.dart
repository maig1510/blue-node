import 'package:flutter/material.dart';

import '../../../domain/models/device.dart';
import '../../../l10n/l10n.dart';
import '../../core/theme.dart';
import '../../devices/widgets/device_settings_fields.dart';
import '../onboarding_controller.dart';
import 'step_layout.dart';

/// Last step: the node is registered. Name it, put it on a tank, and set how
/// high above the rim it hangs - the same three fields the device screen has,
/// asked here so a new node is useful the moment the wizard closes.
class FinishStep extends StatefulWidget {
  const FinishStep({super.key, required this.controller});

  final OnboardingController controller;

  @override
  State<FinishStep> createState() => _FinishStepState();
}

class _FinishStepState extends State<FinishStep> {
  final _formKey = GlobalKey<FormState>();
  late final Device _device = widget.controller.device!;
  late final _settings = DeviceSettings(_device);
  bool _saving = false;

  @override
  void dispose() {
    _settings.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    final saved = await saveDeviceSettings(context, _device, _settings);
    if (!mounted) return;
    if (saved) {
      Navigator.of(context).pop();
    } else {
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final l10n = context.l10n;

    final String title;
    final String message;
    if (controller.online) {
      title = l10n.onboardingDoneOnline;
      message = controller.created
          ? l10n.onboardingDoneNew
          : l10n.onboardingDoneKnown;
    } else if (controller.handoverUncertain) {
      title = l10n.onboardingDoneAdded;
      message = l10n.onboardingDoneUncertain;
    } else {
      title = l10n.onboardingDoneAdded;
      message = l10n.onboardingDoneSilent;
    }

    return StepLayout(
      icon: controller.online ? Icons.check_circle_outline : Icons.schedule,
      iconTone: controller.online ? context.colors.good : null,
      title: title,
      message: message,
      // The same fields as the device's edit form, so a new node is set up
      // under the same rules: no tank that another sensor already watches.
      content: Form(
        key: _formKey,
        child: DeviceSettingsFields(device: _device, settings: _settings),
      ),
      actions: [
        FilledButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(l10n.onboardingDoneSave),
        ),
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.onboardingDoneLater),
        ),
      ],
    );
  }
}
