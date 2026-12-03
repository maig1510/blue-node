/// Why the add-device flow stopped, as the controller reports it.
///
/// Plain data, no text: the wizard words it in the user's language
/// (`onboarding_failure_text.dart`). The `detail` strings are the platform's
/// or the node's own words and are shown as they are.
library;

import '../../data/services/api_exception.dart';

/// Why the flow failed; shown on the failed step.
sealed class OnboardingFailure {
  const OnboardingFailure();
}

/// The Bluetooth adapter or its permissions could not be set up.
final class BluetoothUnavailable extends OnboardingFailure {
  const BluetoothUnavailable(this.detail);
  final String detail;
}

/// Scanning for nodes broke off.
final class ScanFailed extends OnboardingFailure {
  const ScanFailed(this.detail);
  final String detail;
}

/// The node speaks a protocol version this app does not.
final class UnsupportedFirmware extends OnboardingFailure {
  const UnsupportedFirmware(this.protocolVersion);
  final int protocolVersion;
}

/// The BLE link to the node failed.
final class ConnectionFailed extends OnboardingFailure {
  const ConnectionFailed(this.detail);
  final String detail;
}

/// Nobody pressed the node's button in time.
final class ConfirmationTimedOut extends OnboardingFailure {
  const ConfirmationTimedOut();
}

/// POST /devices failed; the BLE session may still be up for a retry.
final class RegistrationFailed extends OnboardingFailure {
  const RegistrationFailed(this.cause);
  final ApiException cause;
}

/// The node dropped the link in the middle of the flow.
final class NodeDisconnected extends OnboardingFailure {
  const NodeDisconnected();
}

/// The node answered a request with an error of its own.
final class NodeRefused extends OnboardingFailure {
  const NodeRefused(this.reason, {this.code});

  final NodeRefusal reason;

  /// The node's error code, for [NodeRefusal.unexpected].
  final String? code;
}

/// The node-side errors the app knows how to explain.
enum NodeRefusal {
  /// `not_confirmed`: the pairing was not confirmed with the button.
  notConfirmed,

  /// `wifi_not_connected`: the WiFi dropped before the broker step.
  wifiLost,

  /// `invalid_uri`: the broker address the server sent was refused.
  invalidBrokerUri,

  /// `storage`: the node could not save its configuration.
  storage,

  /// Anything else.
  unexpected,
}

/// Why the last WiFi test did not connect; shown on the WiFi step, which stays
/// open for another try.
enum WifiProblem {
  /// The node refused the SSID or password outright (`invalid`).
  invalidCredentials,

  /// The node could not start a test right now (`busy`).
  busy,

  wrongPassword,

  /// The node cannot see the network.
  networkNotFound,

  timeout,

  /// Failed for a reason the node did not name.
  failed,
}
