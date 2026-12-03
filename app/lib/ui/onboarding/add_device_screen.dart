import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/services/provisioning/provisioning_transport.dart';
import '../../data/stores/device_store.dart';
import '../../l10n/l10n.dart';
import '../core/theme.dart';
import 'onboarding_controller.dart';
import 'onboarding_failure_text.dart';
import 'widgets/finish_step.dart';
import 'widgets/scan_step.dart';
import 'widgets/step_layout.dart';
import 'widgets/wifi_step.dart';

/// The add-device wizard: one screen whose body follows
/// [OnboardingController.step].
///
/// A single route rather than one per step, because the steps are not places
/// to navigate between: the node and the BLE session dictate the order, and
/// "back" means "give up on this pairing", which closing the screen does.
class AddDeviceScreen extends StatefulWidget {
  const AddDeviceScreen({super.key, this.timings = const OnboardingTimings()});

  /// Tests shorten the waits.
  final OnboardingTimings timings;

  @override
  State<AddDeviceScreen> createState() => _AddDeviceScreenState();
}

class _AddDeviceScreenState extends State<AddDeviceScreen> {
  late final OnboardingController _controller = OnboardingController(
    transport: context.read<ProvisioningTransport>(),
    devices: context.read<DeviceStore>(),
    timings: widget.timings,
  );

  @override
  void initState() {
    super.initState();
    _controller.start();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.devicesAdd)),
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) => _body(context),
      ),
    );
  }

  Widget _body(BuildContext context) {
    final c = _controller;
    final l10n = context.l10n;
    final nodeName = c.selected?.name;
    final failure = c.failure;

    return switch (c.step) {
      OnboardingStep.preparing => StepLayout(
        icon: Icons.bluetooth,
        title: l10n.onboardingPreparing,
        busy: true,
      ),
      OnboardingStep.blocked => _blocked(l10n, c.readiness),
      OnboardingStep.scanning => ScanStep(controller: c),
      OnboardingStep.connecting => StepLayout(
        icon: Icons.bluetooth_connected,
        title: nodeName == null
            ? l10n.onboardingConnectingUnnamed
            : l10n.onboardingConnecting(nodeName),
        busy: true,
      ),
      OnboardingStep.awaitingConfirm => StepLayout(
        icon: Icons.touch_app_outlined,
        title: l10n.onboardingConfirmTitle,
        message: l10n.onboardingConfirmMessage,
        busy: true,
        actions: [
          TextButton(onPressed: c.backToScan, child: Text(l10n.commonCancel)),
        ],
      ),
      OnboardingStep.selectingWifi => WifiStep(controller: c),
      OnboardingStep.testingWifi => StepLayout(
        icon: Icons.wifi_find,
        title: l10n.onboardingTestingWifi,
        message: l10n.onboardingTestingWifiMessage,
        busy: true,
      ),
      OnboardingStep.registering => StepLayout(
        icon: Icons.cloud_upload_outlined,
        title: l10n.onboardingRegistering,
        busy: true,
      ),
      OnboardingStep.finishing => StepLayout(
        icon: Icons.restart_alt,
        title: l10n.onboardingFinishing,
        message: l10n.onboardingFinishingMessage,
        busy: true,
      ),
      OnboardingStep.done => FinishStep(controller: c),
      OnboardingStep.failed => StepLayout(
        icon: Icons.error_outline,
        iconTone: Tone.error(Theme.of(context).colorScheme),
        title: l10n.onboardingFailed,
        message: failure == null ? null : l10n.onboardingFailure(failure),
        actions: [
          FilledButton(onPressed: c.retry, child: Text(l10n.commonRetry)),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.commonClose),
          ),
        ],
      ),
    };
  }

  Widget _blocked(AppLocalizations l10n, BleReadiness? readiness) {
    final (title, message) = switch (readiness) {
      BleReadiness.bluetoothOff => (
        l10n.onboardingBluetoothOffTitle,
        l10n.onboardingBluetoothOffMessage,
      ),
      BleReadiness.unsupported => (
        l10n.onboardingBleUnsupportedTitle,
        l10n.onboardingBleUnsupportedMessage,
      ),
      _ => (
        l10n.onboardingBlePermissionTitle,
        l10n.onboardingBlePermissionMessage,
      ),
    };

    return StepLayout(
      icon: Icons.bluetooth_disabled,
      title: title,
      message: message,
      actions: [
        if (readiness != BleReadiness.unsupported)
          FilledButton(
            onPressed: _controller.start,
            child: Text(l10n.commonRetry),
          ),
      ],
    );
  }
}
