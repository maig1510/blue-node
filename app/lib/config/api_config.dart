/// Where the backend is, unless the user says otherwise in the settings.
///
/// Override at build time so the same build works on emulator and phone:
///   flutter run --dart-define=API_BASE=http://10.0.2.2:8000
/// The default is this dev machine on the LAN (same IP the firmware uses for
/// the broker), which is what a real phone on the same WiFi needs. An address
/// typed into the settings takes precedence over both, see SettingsStore.
const defaultApiBase = String.fromEnvironment(
  'API_BASE',
  defaultValue: 'http://192.168.100.129:8000',
);
