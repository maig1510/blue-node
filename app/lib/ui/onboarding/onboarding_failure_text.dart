import '../../l10n/app_localizations.dart';
import '../core/api_error_text.dart';
import 'onboarding_failure.dart';

/// What went wrong while adding a device, in the user's language.
extension OnboardingFailureText on AppLocalizations {
  String onboardingFailure(OnboardingFailure failure) => switch (failure) {
    BluetoothUnavailable(:final detail) => onboardingFailBluetooth(detail),
    ScanFailed(:final detail) => onboardingFailScan(detail),
    UnsupportedFirmware(:final protocolVersion) => onboardingFailFirmware(
      protocolVersion,
    ),
    ConnectionFailed(:final detail) => onboardingFailConnection(detail),
    ConfirmationTimedOut() => onboardingFailConfirmTimeout,
    RegistrationFailed(:final cause) => onboardingFailRegistration(
      apiError(cause),
    ),
    NodeDisconnected() => onboardingFailDisconnected,
    NodeRefused(:final reason, :final code) => switch (reason) {
      NodeRefusal.notConfirmed => onboardingFailNotConfirmed,
      NodeRefusal.wifiLost => onboardingFailWifiLost,
      NodeRefusal.invalidBrokerUri => onboardingFailInvalidUri,
      NodeRefusal.storage => onboardingFailStorage,
      NodeRefusal.unexpected => onboardingFailUnexpected(code ?? '?'),
    },
  };

  String wifiProblem(WifiProblem problem) => switch (problem) {
    WifiProblem.invalidCredentials => wifiProblemInvalid,
    WifiProblem.busy => wifiProblemBusy,
    WifiProblem.wrongPassword => wifiProblemWrongPassword,
    WifiProblem.networkNotFound => wifiProblemNetworkNotFound,
    WifiProblem.timeout => wifiProblemTimeout,
    WifiProblem.failed => wifiProblemFailed,
  };
}
