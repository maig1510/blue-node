// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get languageName => 'English';

  @override
  String get commonRefresh => 'Refresh';

  @override
  String get commonRetry => 'Try again';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonOk => 'OK';

  @override
  String get commonBack => 'Back';

  @override
  String get commonClose => 'Close';

  @override
  String get commonEdit => 'Edit';

  @override
  String get commonDelete => 'Delete';

  @override
  String get commonRemove => 'Remove';

  @override
  String get commonSave => 'Save';

  @override
  String get commonSaveChanges => 'Save changes';

  @override
  String get commonLoading => 'Loading…';

  @override
  String get commonName => 'Name';

  @override
  String get navTanks => 'Tanks';

  @override
  String get navDevices => 'Devices';

  @override
  String apiErrorUnreachable(String address) {
    return 'Server $address is unreachable';
  }

  @override
  String get apiErrorBadResponse => 'The server sent an unexpected answer';

  @override
  String get apiErrorNotFound => 'Not found on the server';

  @override
  String get apiErrorConflict => 'Conflicts with data on the server';

  @override
  String get apiErrorInvalidValue => 'The server refused one of the values';

  @override
  String apiErrorServer(int status) {
    return 'Server error (HTTP $status)';
  }

  @override
  String apiErrorRejected(int status) {
    return 'The server refused the request (HTTP $status)';
  }

  @override
  String timeMeasuredToday(String time) {
    return 'Measured at $time';
  }

  @override
  String timeMeasuredOn(String date, String time) {
    return 'Measured $date at $time';
  }

  @override
  String get timeNeverSeen => 'not heard from yet';

  @override
  String get timeJustNow => 'just now';

  @override
  String timeMinutesAgo(int minutes) {
    return '$minutes min ago';
  }

  @override
  String timeHoursAgo(int hours) {
    return '$hours h ago';
  }

  @override
  String timeDaysAgo(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days ago',
      one: '1 day ago',
    );
    return '$_temp0';
  }

  @override
  String get tanksAdd => 'Add tank';

  @override
  String get tanksEmpty =>
      'No tanks yet.\nAdd the first one with the button below.';

  @override
  String get tankLowLevel => 'Low level';

  @override
  String get tankNoReading => 'No reading';

  @override
  String get tankShapeCylinder => 'Cylinder';

  @override
  String get tankShapeRectangular => 'Rectangular';

  @override
  String get tankShapeTriangular => 'Triangular';

  @override
  String get tankDimensionDiameter => 'Diameter';

  @override
  String get tankDimensionWidth => 'Width';

  @override
  String get tankDimensionDepth => 'Depth';

  @override
  String get tankDimensionBase => 'Base';

  @override
  String get tankDimensionTriangleHeight => 'Triangle height';

  @override
  String get tankDimensionTriangleHeightHint =>
      'Height of the triangle in the floor plan, not the tank\'s height';

  @override
  String get tankGone => 'This tank no longer exists';

  @override
  String get tankDeleteTitle => 'Delete tank?';

  @override
  String tankDeleteMessage(String name) {
    return '\"$name\" will be deleted for good, along with its measurement history. Its sensor stays; it is only freed.';
  }

  @override
  String get tankWater => 'Water';

  @override
  String get tankVolume => 'Volume';

  @override
  String get tankCapacity => 'Capacity';

  @override
  String get tankInfo => 'Tank';

  @override
  String get tankShape => 'Shape';

  @override
  String get tankHeight => 'Height';

  @override
  String get tankSensors => 'Sensors';

  @override
  String get tankNoSensor => 'No sensor';

  @override
  String get tankNoSensorHint => 'Assign one on the Devices tab.';

  @override
  String tankSensorOffset(String offset) {
    return 'Sensor offset $offset';
  }

  @override
  String get tankNothingMeasured => 'The sensor has not measured anything yet.';

  @override
  String get tankNoSensorAssigned => 'This tank has no sensor assigned.';

  @override
  String get weatherTitle => 'Weather';

  @override
  String get weatherSensorSilent => 'The environment sensor is not responding';

  @override
  String get weatherTemperature => 'temperature';

  @override
  String get weatherHumidity => 'humidity';

  @override
  String get weatherPressure => 'pressure';

  @override
  String get weatherFrost => 'Frost';

  @override
  String get weatherHeat => 'Hot';

  @override
  String get tankFormEditTitle => 'Edit tank';

  @override
  String get tankFormNameRequired => 'Enter a name';

  @override
  String get tankFormHeight => 'Tank height';

  @override
  String get tankFormHeightHint =>
      'Vertical height from the bottom to the top edge';

  @override
  String get tankFormSensor => 'Sensor';

  @override
  String get tankFormSensorHint =>
      'The device that measures this tank\'s level';

  @override
  String get tankFormNoSensor => 'None';

  @override
  String tankFormSensorElsewhere(String device, String tank) {
    return '$device (measures $tank)';
  }

  @override
  String get tankFormOtherTank => 'another tank';

  @override
  String get tankFormNumberRequired => 'Enter a number';

  @override
  String get tankFormMustBePositive => 'Must be greater than 0';

  @override
  String tankFormAssignFailed(String error) {
    return 'Tank saved, but assigning the sensor failed: $error';
  }

  @override
  String get devicesAdd => 'Add device';

  @override
  String get devicesEmpty =>
      'No devices.\nAdd the first one with the Add device button - you pair it over Bluetooth and give it WiFi.';

  @override
  String get devicesNoTank => 'no tank';

  @override
  String get deviceOnline => 'Online';

  @override
  String get deviceOffline => 'Offline';

  @override
  String deviceFirmwareShort(String version) {
    return 'fw $version';
  }

  @override
  String get deviceGone => 'This device no longer exists';

  @override
  String get deviceRemoveTitle => 'Remove device?';

  @override
  String deviceRemoveMessage(String name) {
    return '\"$name\" will be removed and reset to factory settings. Add it again with the Add device button. The tank\'s measurement history stays.';
  }

  @override
  String get deviceRemoveOffline =>
      'The device is offline right now - it will be wiped the next time it connects.';

  @override
  String get deviceSettings => 'Settings';

  @override
  String get deviceTank => 'Tank';

  @override
  String get deviceNoTank => 'none';

  @override
  String get deviceSensorOffset => 'Sensor offset';

  @override
  String get deviceInfo => 'Device';

  @override
  String get deviceNodeId => 'Node ID';

  @override
  String get deviceMac => 'MAC';

  @override
  String get deviceMacUnknown => 'not reported yet';

  @override
  String get deviceFirmware => 'Firmware';

  @override
  String get deviceLastSeen => 'Last seen';

  @override
  String get deviceRegistered => 'Registered';

  @override
  String get deviceReading => 'Reading';

  @override
  String get deviceNothingMeasured => 'Nothing measured yet';

  @override
  String get deviceDistanceToWater => 'distance to the water';

  @override
  String get deviceEnvironmentSilent =>
      'The environment sensor reports no values';

  @override
  String get deviceFormTitle => 'Edit device';

  @override
  String deviceFormNameHint(String nodeId) {
    return 'Left empty, it shows $nodeId';
  }

  @override
  String get deviceFormTankHint => 'The tank whose level this device measures';

  @override
  String get deviceFormNoTank => 'None';

  @override
  String deviceFormTankTaken(String tank, String sensor) {
    return '$tank (sensor $sensor)';
  }

  @override
  String get deviceFormOffsetHint =>
      'How many mm above the tank\'s top edge the sensor face sits';

  @override
  String get deviceFormOffsetInvalid => 'Enter a whole number ≥ 0';

  @override
  String get deviceFormTankHasSensor =>
      'This tank already has another sensor. Remove it from there first.';

  @override
  String get onboardingPreparing => 'Getting Bluetooth ready…';

  @override
  String onboardingConnecting(String name) {
    return 'Connecting to $name…';
  }

  @override
  String get onboardingConnectingUnnamed => 'Connecting to the device…';

  @override
  String get onboardingConfirmTitle => 'Briefly press the button on the device';

  @override
  String get onboardingConfirmMessage =>
      'The LED on the device blinks blue quickly. Pressing the button confirms that you are the one adding it - a stranger\'s phone in range cannot do that without it.';

  @override
  String get onboardingTestingWifi => 'The device is trying to join the WiFi…';

  @override
  String get onboardingTestingWifiMessage =>
      'This can take up to half a minute.';

  @override
  String get onboardingRegistering => 'Registering the device on the server…';

  @override
  String get onboardingFinishing => 'The device is restarting and connecting…';

  @override
  String get onboardingFinishingMessage =>
      'Waiting for its first message to the server.';

  @override
  String get onboardingFailed => 'That did not work';

  @override
  String get onboardingBluetoothOffTitle => 'Turn on Bluetooth';

  @override
  String get onboardingBluetoothOffMessage =>
      'Devices are added over Bluetooth. Turn it on and try again.';

  @override
  String get onboardingBleUnsupportedTitle =>
      'This phone does not support Bluetooth LE';

  @override
  String get onboardingBleUnsupportedMessage =>
      'A device cannot be added without it.';

  @override
  String get onboardingBlePermissionTitle => 'Bluetooth permission missing';

  @override
  String get onboardingBlePermissionMessage =>
      'The app needs it to find the device nearby. Allow it and try again, or allow it in the phone\'s settings.';

  @override
  String get onboardingScanTitle => 'Turn on pairing on the device';

  @override
  String get onboardingScanMessage =>
      'Hold the button on the device for 3 seconds, until the LED starts blinking blue slowly. A new device is in pairing mode on its own right after power-on.';

  @override
  String get onboardingScanSearching => 'Looking for devices nearby…';

  @override
  String get onboardingScanWifiChange => 'WiFi change';

  @override
  String get onboardingScanAlreadyAdded => 'Already added';

  @override
  String onboardingSignal(int rssi, String distance) {
    return 'Signal $rssi dBm, $distance';
  }

  @override
  String get onboardingSignalVeryClose => 'very close';

  @override
  String get onboardingSignalClose => 'close';

  @override
  String get onboardingSignalFar => 'far';

  @override
  String get onboardingWifiTitle => 'Choose a WiFi for the device';

  @override
  String get onboardingWifiMessage => 'The device only joins 2.4 GHz networks.';

  @override
  String get onboardingWifiNetworks => 'Networks in range of the device';

  @override
  String get onboardingWifiRescan => 'Search again';

  @override
  String get onboardingWifiOther => 'Other network…';

  @override
  String get onboardingWifiSsid => 'Network name (SSID)';

  @override
  String get onboardingWifiPassword => 'Password';

  @override
  String get onboardingWifiOpenHint => 'Leave empty for an open network';

  @override
  String get onboardingWifiShowPassword => 'Show password';

  @override
  String get onboardingWifiHidePassword => 'Hide password';

  @override
  String get onboardingWifiPasswordTooLong =>
      'The password can have at most 63 characters (or 64 hexadecimal digits). Accented characters count twice.';

  @override
  String get onboardingWifiSsidTooLong =>
      'The network name can have at most 32 characters (fewer with accents).';

  @override
  String get onboardingWifiConnect => 'Connect';

  @override
  String get onboardingWifiBack => 'Back to the device list';

  @override
  String get wifiProblemInvalid =>
      'Invalid network name or password (the password has 8 to 63 characters or 64 hexadecimal digits).';

  @override
  String get wifiProblemBusy =>
      'The device cannot start a WiFi test right now. Try again.';

  @override
  String get wifiProblemWrongPassword => 'Wrong WiFi password.';

  @override
  String get wifiProblemNetworkNotFound =>
      'The device cannot see this network. Is it in range and on 2.4 GHz?';

  @override
  String get wifiProblemTimeout => 'Joining the WiFi took too long.';

  @override
  String get wifiProblemFailed => 'Joining the WiFi failed.';

  @override
  String onboardingFailBluetooth(String detail) {
    return 'Bluetooth cannot be used: $detail';
  }

  @override
  String onboardingFailScan(String detail) {
    return 'Looking for devices failed: $detail';
  }

  @override
  String onboardingFailFirmware(int version) {
    return 'The device has unsupported firmware (protocol $version). Update the app.';
  }

  @override
  String onboardingFailConnection(String detail) {
    return 'The connection to the device failed: $detail';
  }

  @override
  String get onboardingFailConfirmTimeout =>
      'Confirmation timed out. Hold the button on the device for 3 s and try again - press it briefly once connected.';

  @override
  String onboardingFailRegistration(String error) {
    return 'Registering on the server failed: $error';
  }

  @override
  String get onboardingFailDisconnected =>
      'The device closed the connection. Hold its button for 3 s and try again.';

  @override
  String get onboardingFailNotConfirmed =>
      'The device was not confirmed with its button. Try again.';

  @override
  String get onboardingFailWifiLost =>
      'The device lost its WiFi before finishing.';

  @override
  String get onboardingFailInvalidUri =>
      'The server sent an invalid broker address.';

  @override
  String get onboardingFailStorage => 'The device could not save its settings.';

  @override
  String onboardingFailUnexpected(String code) {
    return 'The device gave an unexpected answer ($code).';
  }

  @override
  String get onboardingDoneOnline => 'The device is online';

  @override
  String get onboardingDoneNew =>
      'The first readings are already on their way to the server.';

  @override
  String get onboardingDoneKnown =>
      'The device was added before - its name, tank and history stayed. Only the WiFi changed.';

  @override
  String get onboardingDoneAdded => 'The device is added';

  @override
  String get onboardingDoneUncertain =>
      'The connection broke while handing over the settings, and the device has not reported yet. If it does not show up as online within a few minutes, add it again - its name and tank stay.';

  @override
  String get onboardingDoneSilent =>
      'It has not reported to the server yet, though. If it does not show up as online within a few minutes, check that the broker is running and that the device is in WiFi range.';

  @override
  String get onboardingDoneSave => 'Save and finish';

  @override
  String get onboardingDoneLater => 'Set up later';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsLanguageSystem => 'System default';

  @override
  String get settingsServer => 'Server address';

  @override
  String settingsServerDefault(String address) {
    return '$address (default)';
  }

  @override
  String settingsServerHelper(String address) {
    return 'Default: $address';
  }

  @override
  String get settingsServerInvalid =>
      'Enter an address like http://192.168.1.10:8000';

  @override
  String get settingsServerUseDefault => 'Default';

  @override
  String get settingsServerSaveAnyway => 'Save anyway';

  @override
  String get settingsServerChanged => 'Server changed';

  @override
  String get historyTitle => 'History';

  @override
  String historyScreenTitle(String tank) {
    return 'History · $tank';
  }

  @override
  String get historyEntryHint =>
      'Level, temperature, humidity and pressure over time';

  @override
  String get historyEntryLast24h => 'Level, last 24 hours';

  @override
  String get historyPresetDay => '24 h';

  @override
  String get historyPresetWeek => '7 d';

  @override
  String get historyPresetMonth => '30 d';

  @override
  String get historyPresetYear => '1 year';

  @override
  String get historyPeriodDay => 'Last 24 hours';

  @override
  String get historyPeriodWeek => 'Last 7 days';

  @override
  String get historyPeriodMonth => 'Last 30 days';

  @override
  String get historyPeriodYear => 'Last year';

  @override
  String get historyCustom => 'Custom…';

  @override
  String get historyPickDays => 'Pick the days';

  @override
  String get historyPrevious => 'Previous period';

  @override
  String get historyNext => 'Next period';

  @override
  String get historyClearCustom => 'Back to the last days';

  @override
  String get historyMetricLevel => 'Level';

  @override
  String get historyMetricTemperature => 'Temperature';

  @override
  String get historyMetricHumidity => 'Humidity';

  @override
  String get historyMetricPressure => 'Pressure';

  @override
  String get historyUnitPercent => '%';

  @override
  String get historyUnitLitres => 'l';

  @override
  String get historyUnitPercentLabel => 'Level in percent';

  @override
  String get historyUnitLitresLabel => 'Level in litres';

  @override
  String get historyEmpty => 'No measurements in this period';

  @override
  String get historyMetricEmpty => 'No values in this period';

  @override
  String historyMinMax(String min, String max) {
    return 'min $min · max $max';
  }

  @override
  String historyBucket(String interval) {
    return 'One point per $interval';
  }

  @override
  String historyBucketDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get historyTouchHint => 'Touch a chart to read the values';
}
