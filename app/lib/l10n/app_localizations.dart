import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_sk.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('sk'),
  ];

  /// This language's name in itself, as the language picker lists it: 'English', 'Slovenčina'. Never a translation of the word 'English'.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageName;

  /// No description provided for @commonRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get commonRefresh;

  /// No description provided for @commonRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get commonRetry;

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @commonOk.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get commonOk;

  /// No description provided for @commonBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get commonBack;

  /// No description provided for @commonClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get commonClose;

  /// No description provided for @commonEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get commonEdit;

  /// No description provided for @commonDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get commonDelete;

  /// No description provided for @commonRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get commonRemove;

  /// No description provided for @commonSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get commonSave;

  /// No description provided for @commonSaveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get commonSaveChanges;

  /// No description provided for @commonLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get commonLoading;

  /// No description provided for @commonName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get commonName;

  /// Bottom navigation: the tank list.
  ///
  /// In en, this message translates to:
  /// **'Tanks'**
  String get navTanks;

  /// Bottom navigation: the list of sensor nodes.
  ///
  /// In en, this message translates to:
  /// **'Devices'**
  String get navDevices;

  /// The request never reached the server. The address is shown because a wrong one is the usual cause.
  ///
  /// In en, this message translates to:
  /// **'Server {address} is unreachable'**
  String apiErrorUnreachable(String address);

  /// No description provided for @apiErrorBadResponse.
  ///
  /// In en, this message translates to:
  /// **'The server sent an unexpected answer'**
  String get apiErrorBadResponse;

  /// No description provided for @apiErrorNotFound.
  ///
  /// In en, this message translates to:
  /// **'Not found on the server'**
  String get apiErrorNotFound;

  /// No description provided for @apiErrorConflict.
  ///
  /// In en, this message translates to:
  /// **'Conflicts with data on the server'**
  String get apiErrorConflict;

  /// No description provided for @apiErrorInvalidValue.
  ///
  /// In en, this message translates to:
  /// **'The server refused one of the values'**
  String get apiErrorInvalidValue;

  /// No description provided for @apiErrorServer.
  ///
  /// In en, this message translates to:
  /// **'Server error (HTTP {status})'**
  String apiErrorServer(int status);

  /// No description provided for @apiErrorRejected.
  ///
  /// In en, this message translates to:
  /// **'The server refused the request (HTTP {status})'**
  String apiErrorRejected(int status);

  /// Under a screen title: when today's reading was taken.
  ///
  /// In en, this message translates to:
  /// **'Measured at {time}'**
  String timeMeasuredToday(String time);

  /// Under a screen title: when an older reading was taken.
  ///
  /// In en, this message translates to:
  /// **'Measured {date} at {time}'**
  String timeMeasuredOn(String date, String time);

  /// A device that has never reported.
  ///
  /// In en, this message translates to:
  /// **'not heard from yet'**
  String get timeNeverSeen;

  /// No description provided for @timeJustNow.
  ///
  /// In en, this message translates to:
  /// **'just now'**
  String get timeJustNow;

  /// No description provided for @timeMinutesAgo.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min ago'**
  String timeMinutesAgo(int minutes);

  /// No description provided for @timeHoursAgo.
  ///
  /// In en, this message translates to:
  /// **'{hours} h ago'**
  String timeHoursAgo(int hours);

  /// No description provided for @timeDaysAgo.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{1 day ago} other{{days} days ago}}'**
  String timeDaysAgo(int days);

  /// No description provided for @tanksAdd.
  ///
  /// In en, this message translates to:
  /// **'Add tank'**
  String get tanksAdd;

  /// No description provided for @tanksEmpty.
  ///
  /// In en, this message translates to:
  /// **'No tanks yet.\nAdd the first one with the button below.'**
  String get tanksEmpty;

  /// No description provided for @tankLowLevel.
  ///
  /// In en, this message translates to:
  /// **'Low level'**
  String get tankLowLevel;

  /// A tank with no level to show: no sensor, or nothing measured yet.
  ///
  /// In en, this message translates to:
  /// **'No reading'**
  String get tankNoReading;

  /// No description provided for @tankShapeCylinder.
  ///
  /// In en, this message translates to:
  /// **'Cylinder'**
  String get tankShapeCylinder;

  /// No description provided for @tankShapeRectangular.
  ///
  /// In en, this message translates to:
  /// **'Rectangular'**
  String get tankShapeRectangular;

  /// No description provided for @tankShapeTriangular.
  ///
  /// In en, this message translates to:
  /// **'Triangular'**
  String get tankShapeTriangular;

  /// No description provided for @tankDimensionDiameter.
  ///
  /// In en, this message translates to:
  /// **'Diameter'**
  String get tankDimensionDiameter;

  /// No description provided for @tankDimensionWidth.
  ///
  /// In en, this message translates to:
  /// **'Width'**
  String get tankDimensionWidth;

  /// No description provided for @tankDimensionDepth.
  ///
  /// In en, this message translates to:
  /// **'Depth'**
  String get tankDimensionDepth;

  /// No description provided for @tankDimensionBase.
  ///
  /// In en, this message translates to:
  /// **'Base'**
  String get tankDimensionBase;

  /// The altitude of the triangular floor plan - shown next to the tank's own height, so it must say which height it is.
  ///
  /// In en, this message translates to:
  /// **'Triangle height'**
  String get tankDimensionTriangleHeight;

  /// No description provided for @tankDimensionTriangleHeightHint.
  ///
  /// In en, this message translates to:
  /// **'Height of the triangle in the floor plan, not the tank\'s height'**
  String get tankDimensionTriangleHeightHint;

  /// No description provided for @tankGone.
  ///
  /// In en, this message translates to:
  /// **'This tank no longer exists'**
  String get tankGone;

  /// No description provided for @tankDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete tank?'**
  String get tankDeleteTitle;

  /// No description provided for @tankDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" will be deleted for good, along with its measurement history. Its sensor stays; it is only freed.'**
  String tankDeleteMessage(String name);

  /// No description provided for @tankWater.
  ///
  /// In en, this message translates to:
  /// **'Water'**
  String get tankWater;

  /// No description provided for @tankVolume.
  ///
  /// In en, this message translates to:
  /// **'Volume'**
  String get tankVolume;

  /// No description provided for @tankCapacity.
  ///
  /// In en, this message translates to:
  /// **'Capacity'**
  String get tankCapacity;

  /// Title of the card with the tank's shape and dimensions.
  ///
  /// In en, this message translates to:
  /// **'Tank'**
  String get tankInfo;

  /// No description provided for @tankShape.
  ///
  /// In en, this message translates to:
  /// **'Shape'**
  String get tankShape;

  /// No description provided for @tankHeight.
  ///
  /// In en, this message translates to:
  /// **'Height'**
  String get tankHeight;

  /// No description provided for @tankSensors.
  ///
  /// In en, this message translates to:
  /// **'Sensors'**
  String get tankSensors;

  /// No description provided for @tankNoSensor.
  ///
  /// In en, this message translates to:
  /// **'No sensor'**
  String get tankNoSensor;

  /// No description provided for @tankNoSensorHint.
  ///
  /// In en, this message translates to:
  /// **'Assign one on the Devices tab.'**
  String get tankNoSensorHint;

  /// No description provided for @tankSensorOffset.
  ///
  /// In en, this message translates to:
  /// **'Sensor offset {offset}'**
  String tankSensorOffset(String offset);

  /// No description provided for @tankNothingMeasured.
  ///
  /// In en, this message translates to:
  /// **'The sensor has not measured anything yet.'**
  String get tankNothingMeasured;

  /// No description provided for @tankNoSensorAssigned.
  ///
  /// In en, this message translates to:
  /// **'This tank has no sensor assigned.'**
  String get tankNoSensorAssigned;

  /// No description provided for @weatherTitle.
  ///
  /// In en, this message translates to:
  /// **'Weather'**
  String get weatherTitle;

  /// No description provided for @weatherSensorSilent.
  ///
  /// In en, this message translates to:
  /// **'The environment sensor is not responding'**
  String get weatherSensorSilent;

  /// No description provided for @weatherTemperature.
  ///
  /// In en, this message translates to:
  /// **'temperature'**
  String get weatherTemperature;

  /// No description provided for @weatherHumidity.
  ///
  /// In en, this message translates to:
  /// **'humidity'**
  String get weatherHumidity;

  /// No description provided for @weatherPressure.
  ///
  /// In en, this message translates to:
  /// **'pressure'**
  String get weatherPressure;

  /// Screen-reader label of the temperature badge below freezing.
  ///
  /// In en, this message translates to:
  /// **'Frost'**
  String get weatherFrost;

  /// Screen-reader label of the temperature badge in the heat.
  ///
  /// In en, this message translates to:
  /// **'Hot'**
  String get weatherHeat;

  /// No description provided for @tankFormEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit tank'**
  String get tankFormEditTitle;

  /// No description provided for @tankFormNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a name'**
  String get tankFormNameRequired;

  /// No description provided for @tankFormHeight.
  ///
  /// In en, this message translates to:
  /// **'Tank height'**
  String get tankFormHeight;

  /// No description provided for @tankFormHeightHint.
  ///
  /// In en, this message translates to:
  /// **'Vertical height from the bottom to the top edge'**
  String get tankFormHeightHint;

  /// No description provided for @tankFormSensor.
  ///
  /// In en, this message translates to:
  /// **'Sensor'**
  String get tankFormSensor;

  /// No description provided for @tankFormSensorHint.
  ///
  /// In en, this message translates to:
  /// **'The device that measures this tank\'s level'**
  String get tankFormSensorHint;

  /// No description provided for @tankFormNoSensor.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get tankFormNoSensor;

  /// A sensor that already watches another tank, greyed out in the picker.
  ///
  /// In en, this message translates to:
  /// **'{device} (measures {tank})'**
  String tankFormSensorElsewhere(String device, String tank);

  /// No description provided for @tankFormOtherTank.
  ///
  /// In en, this message translates to:
  /// **'another tank'**
  String get tankFormOtherTank;

  /// No description provided for @tankFormNumberRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a number'**
  String get tankFormNumberRequired;

  /// No description provided for @tankFormMustBePositive.
  ///
  /// In en, this message translates to:
  /// **'Must be greater than 0'**
  String get tankFormMustBePositive;

  /// No description provided for @tankFormAssignFailed.
  ///
  /// In en, this message translates to:
  /// **'Tank saved, but assigning the sensor failed: {error}'**
  String tankFormAssignFailed(String error);

  /// No description provided for @devicesAdd.
  ///
  /// In en, this message translates to:
  /// **'Add device'**
  String get devicesAdd;

  /// No description provided for @devicesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No devices.\nAdd the first one with the Add device button - you pair it over Bluetooth and give it WiFi.'**
  String get devicesEmpty;

  /// No description provided for @devicesNoTank.
  ///
  /// In en, this message translates to:
  /// **'no tank'**
  String get devicesNoTank;

  /// No description provided for @deviceOnline.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get deviceOnline;

  /// No description provided for @deviceOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get deviceOffline;

  /// No description provided for @deviceFirmwareShort.
  ///
  /// In en, this message translates to:
  /// **'fw {version}'**
  String deviceFirmwareShort(String version);

  /// No description provided for @deviceGone.
  ///
  /// In en, this message translates to:
  /// **'This device no longer exists'**
  String get deviceGone;

  /// No description provided for @deviceRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove device?'**
  String get deviceRemoveTitle;

  /// No description provided for @deviceRemoveMessage.
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" will be removed and reset to factory settings. Add it again with the Add device button. The tank\'s measurement history stays.'**
  String deviceRemoveMessage(String name);

  /// No description provided for @deviceRemoveOffline.
  ///
  /// In en, this message translates to:
  /// **'The device is offline right now - it will be wiped the next time it connects.'**
  String get deviceRemoveOffline;

  /// Title of the card with a device's tank and sensor offset.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get deviceSettings;

  /// No description provided for @deviceTank.
  ///
  /// In en, this message translates to:
  /// **'Tank'**
  String get deviceTank;

  /// No description provided for @deviceNoTank.
  ///
  /// In en, this message translates to:
  /// **'none'**
  String get deviceNoTank;

  /// No description provided for @deviceSensorOffset.
  ///
  /// In en, this message translates to:
  /// **'Sensor offset'**
  String get deviceSensorOffset;

  /// Title of the card with a device's IDs and firmware.
  ///
  /// In en, this message translates to:
  /// **'Device'**
  String get deviceInfo;

  /// No description provided for @deviceNodeId.
  ///
  /// In en, this message translates to:
  /// **'Node ID'**
  String get deviceNodeId;

  /// No description provided for @deviceMac.
  ///
  /// In en, this message translates to:
  /// **'MAC'**
  String get deviceMac;

  /// No description provided for @deviceMacUnknown.
  ///
  /// In en, this message translates to:
  /// **'not reported yet'**
  String get deviceMacUnknown;

  /// No description provided for @deviceFirmware.
  ///
  /// In en, this message translates to:
  /// **'Firmware'**
  String get deviceFirmware;

  /// No description provided for @deviceLastSeen.
  ///
  /// In en, this message translates to:
  /// **'Last seen'**
  String get deviceLastSeen;

  /// No description provided for @deviceRegistered.
  ///
  /// In en, this message translates to:
  /// **'Registered'**
  String get deviceRegistered;

  /// No description provided for @deviceReading.
  ///
  /// In en, this message translates to:
  /// **'Reading'**
  String get deviceReading;

  /// No description provided for @deviceNothingMeasured.
  ///
  /// In en, this message translates to:
  /// **'Nothing measured yet'**
  String get deviceNothingMeasured;

  /// No description provided for @deviceDistanceToWater.
  ///
  /// In en, this message translates to:
  /// **'distance to the water'**
  String get deviceDistanceToWater;

  /// No description provided for @deviceEnvironmentSilent.
  ///
  /// In en, this message translates to:
  /// **'The environment sensor reports no values'**
  String get deviceEnvironmentSilent;

  /// No description provided for @deviceFormTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit device'**
  String get deviceFormTitle;

  /// No description provided for @deviceFormNameHint.
  ///
  /// In en, this message translates to:
  /// **'Left empty, it shows {nodeId}'**
  String deviceFormNameHint(String nodeId);

  /// No description provided for @deviceFormTankHint.
  ///
  /// In en, this message translates to:
  /// **'The tank whose level this device measures'**
  String get deviceFormTankHint;

  /// No description provided for @deviceFormNoTank.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get deviceFormNoTank;

  /// A tank another sensor already watches, greyed out in the picker.
  ///
  /// In en, this message translates to:
  /// **'{tank} (sensor {sensor})'**
  String deviceFormTankTaken(String tank, String sensor);

  /// No description provided for @deviceFormOffsetHint.
  ///
  /// In en, this message translates to:
  /// **'How many mm above the tank\'s top edge the sensor face sits'**
  String get deviceFormOffsetHint;

  /// No description provided for @deviceFormOffsetInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number ≥ 0'**
  String get deviceFormOffsetInvalid;

  /// No description provided for @deviceFormTankHasSensor.
  ///
  /// In en, this message translates to:
  /// **'This tank already has another sensor. Remove it from there first.'**
  String get deviceFormTankHasSensor;

  /// No description provided for @onboardingPreparing.
  ///
  /// In en, this message translates to:
  /// **'Getting Bluetooth ready…'**
  String get onboardingPreparing;

  /// No description provided for @onboardingConnecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting to {name}…'**
  String onboardingConnecting(String name);

  /// No description provided for @onboardingConnectingUnnamed.
  ///
  /// In en, this message translates to:
  /// **'Connecting to the device…'**
  String get onboardingConnectingUnnamed;

  /// No description provided for @onboardingConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Briefly press the button on the device'**
  String get onboardingConfirmTitle;

  /// No description provided for @onboardingConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'The LED on the device blinks blue quickly. Pressing the button confirms that you are the one adding it - a stranger\'s phone in range cannot do that without it.'**
  String get onboardingConfirmMessage;

  /// No description provided for @onboardingTestingWifi.
  ///
  /// In en, this message translates to:
  /// **'The device is trying to join the WiFi…'**
  String get onboardingTestingWifi;

  /// No description provided for @onboardingTestingWifiMessage.
  ///
  /// In en, this message translates to:
  /// **'This can take up to half a minute.'**
  String get onboardingTestingWifiMessage;

  /// No description provided for @onboardingRegistering.
  ///
  /// In en, this message translates to:
  /// **'Registering the device on the server…'**
  String get onboardingRegistering;

  /// No description provided for @onboardingFinishing.
  ///
  /// In en, this message translates to:
  /// **'The device is restarting and connecting…'**
  String get onboardingFinishing;

  /// No description provided for @onboardingFinishingMessage.
  ///
  /// In en, this message translates to:
  /// **'Waiting for its first message to the server.'**
  String get onboardingFinishingMessage;

  /// No description provided for @onboardingFailed.
  ///
  /// In en, this message translates to:
  /// **'That did not work'**
  String get onboardingFailed;

  /// No description provided for @onboardingBluetoothOffTitle.
  ///
  /// In en, this message translates to:
  /// **'Turn on Bluetooth'**
  String get onboardingBluetoothOffTitle;

  /// No description provided for @onboardingBluetoothOffMessage.
  ///
  /// In en, this message translates to:
  /// **'Devices are added over Bluetooth. Turn it on and try again.'**
  String get onboardingBluetoothOffMessage;

  /// No description provided for @onboardingBleUnsupportedTitle.
  ///
  /// In en, this message translates to:
  /// **'This phone does not support Bluetooth LE'**
  String get onboardingBleUnsupportedTitle;

  /// No description provided for @onboardingBleUnsupportedMessage.
  ///
  /// In en, this message translates to:
  /// **'A device cannot be added without it.'**
  String get onboardingBleUnsupportedMessage;

  /// No description provided for @onboardingBlePermissionTitle.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth permission missing'**
  String get onboardingBlePermissionTitle;

  /// No description provided for @onboardingBlePermissionMessage.
  ///
  /// In en, this message translates to:
  /// **'The app needs it to find the device nearby. Allow it and try again, or allow it in the phone\'s settings.'**
  String get onboardingBlePermissionMessage;

  /// No description provided for @onboardingScanTitle.
  ///
  /// In en, this message translates to:
  /// **'Turn on pairing on the device'**
  String get onboardingScanTitle;

  /// No description provided for @onboardingScanMessage.
  ///
  /// In en, this message translates to:
  /// **'Hold the button on the device for 3 seconds, until the LED starts blinking blue slowly. A new device is in pairing mode on its own right after power-on.'**
  String get onboardingScanMessage;

  /// No description provided for @onboardingScanSearching.
  ///
  /// In en, this message translates to:
  /// **'Looking for devices nearby…'**
  String get onboardingScanSearching;

  /// A node that already has a WiFi: pairing it again only changes the network.
  ///
  /// In en, this message translates to:
  /// **'WiFi change'**
  String get onboardingScanWifiChange;

  /// No description provided for @onboardingScanAlreadyAdded.
  ///
  /// In en, this message translates to:
  /// **'Already added'**
  String get onboardingScanAlreadyAdded;

  /// No description provided for @onboardingSignal.
  ///
  /// In en, this message translates to:
  /// **'Signal {rssi} dBm, {distance}'**
  String onboardingSignal(int rssi, String distance);

  /// No description provided for @onboardingSignalVeryClose.
  ///
  /// In en, this message translates to:
  /// **'very close'**
  String get onboardingSignalVeryClose;

  /// No description provided for @onboardingSignalClose.
  ///
  /// In en, this message translates to:
  /// **'close'**
  String get onboardingSignalClose;

  /// No description provided for @onboardingSignalFar.
  ///
  /// In en, this message translates to:
  /// **'far'**
  String get onboardingSignalFar;

  /// No description provided for @onboardingWifiTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a WiFi for the device'**
  String get onboardingWifiTitle;

  /// No description provided for @onboardingWifiMessage.
  ///
  /// In en, this message translates to:
  /// **'The device only joins 2.4 GHz networks.'**
  String get onboardingWifiMessage;

  /// No description provided for @onboardingWifiNetworks.
  ///
  /// In en, this message translates to:
  /// **'Networks in range of the device'**
  String get onboardingWifiNetworks;

  /// No description provided for @onboardingWifiRescan.
  ///
  /// In en, this message translates to:
  /// **'Search again'**
  String get onboardingWifiRescan;

  /// No description provided for @onboardingWifiOther.
  ///
  /// In en, this message translates to:
  /// **'Other network…'**
  String get onboardingWifiOther;

  /// No description provided for @onboardingWifiSsid.
  ///
  /// In en, this message translates to:
  /// **'Network name (SSID)'**
  String get onboardingWifiSsid;

  /// No description provided for @onboardingWifiPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get onboardingWifiPassword;

  /// No description provided for @onboardingWifiOpenHint.
  ///
  /// In en, this message translates to:
  /// **'Leave empty for an open network'**
  String get onboardingWifiOpenHint;

  /// No description provided for @onboardingWifiShowPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get onboardingWifiShowPassword;

  /// No description provided for @onboardingWifiHidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get onboardingWifiHidePassword;

  /// No description provided for @onboardingWifiPasswordTooLong.
  ///
  /// In en, this message translates to:
  /// **'The password can have at most 63 characters (or 64 hexadecimal digits). Accented characters count twice.'**
  String get onboardingWifiPasswordTooLong;

  /// No description provided for @onboardingWifiSsidTooLong.
  ///
  /// In en, this message translates to:
  /// **'The network name can have at most 32 characters (fewer with accents).'**
  String get onboardingWifiSsidTooLong;

  /// No description provided for @onboardingWifiConnect.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get onboardingWifiConnect;

  /// No description provided for @onboardingWifiBack.
  ///
  /// In en, this message translates to:
  /// **'Back to the device list'**
  String get onboardingWifiBack;

  /// No description provided for @wifiProblemInvalid.
  ///
  /// In en, this message translates to:
  /// **'Invalid network name or password (the password has 8 to 63 characters or 64 hexadecimal digits).'**
  String get wifiProblemInvalid;

  /// No description provided for @wifiProblemBusy.
  ///
  /// In en, this message translates to:
  /// **'The device cannot start a WiFi test right now. Try again.'**
  String get wifiProblemBusy;

  /// No description provided for @wifiProblemWrongPassword.
  ///
  /// In en, this message translates to:
  /// **'Wrong WiFi password.'**
  String get wifiProblemWrongPassword;

  /// No description provided for @wifiProblemNetworkNotFound.
  ///
  /// In en, this message translates to:
  /// **'The device cannot see this network. Is it in range and on 2.4 GHz?'**
  String get wifiProblemNetworkNotFound;

  /// No description provided for @wifiProblemTimeout.
  ///
  /// In en, this message translates to:
  /// **'Joining the WiFi took too long.'**
  String get wifiProblemTimeout;

  /// No description provided for @wifiProblemFailed.
  ///
  /// In en, this message translates to:
  /// **'Joining the WiFi failed.'**
  String get wifiProblemFailed;

  /// detail is the platform's own message, not translated.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth cannot be used: {detail}'**
  String onboardingFailBluetooth(String detail);

  /// No description provided for @onboardingFailScan.
  ///
  /// In en, this message translates to:
  /// **'Looking for devices failed: {detail}'**
  String onboardingFailScan(String detail);

  /// No description provided for @onboardingFailFirmware.
  ///
  /// In en, this message translates to:
  /// **'The device has unsupported firmware (protocol {version}). Update the app.'**
  String onboardingFailFirmware(int version);

  /// No description provided for @onboardingFailConnection.
  ///
  /// In en, this message translates to:
  /// **'The connection to the device failed: {detail}'**
  String onboardingFailConnection(String detail);

  /// No description provided for @onboardingFailConfirmTimeout.
  ///
  /// In en, this message translates to:
  /// **'Confirmation timed out. Hold the button on the device for 3 s and try again - press it briefly once connected.'**
  String get onboardingFailConfirmTimeout;

  /// No description provided for @onboardingFailRegistration.
  ///
  /// In en, this message translates to:
  /// **'Registering on the server failed: {error}'**
  String onboardingFailRegistration(String error);

  /// No description provided for @onboardingFailDisconnected.
  ///
  /// In en, this message translates to:
  /// **'The device closed the connection. Hold its button for 3 s and try again.'**
  String get onboardingFailDisconnected;

  /// No description provided for @onboardingFailNotConfirmed.
  ///
  /// In en, this message translates to:
  /// **'The device was not confirmed with its button. Try again.'**
  String get onboardingFailNotConfirmed;

  /// No description provided for @onboardingFailWifiLost.
  ///
  /// In en, this message translates to:
  /// **'The device lost its WiFi before finishing.'**
  String get onboardingFailWifiLost;

  /// No description provided for @onboardingFailInvalidUri.
  ///
  /// In en, this message translates to:
  /// **'The server sent an invalid broker address.'**
  String get onboardingFailInvalidUri;

  /// No description provided for @onboardingFailStorage.
  ///
  /// In en, this message translates to:
  /// **'The device could not save its settings.'**
  String get onboardingFailStorage;

  /// No description provided for @onboardingFailUnexpected.
  ///
  /// In en, this message translates to:
  /// **'The device gave an unexpected answer ({code}).'**
  String onboardingFailUnexpected(String code);

  /// No description provided for @onboardingDoneOnline.
  ///
  /// In en, this message translates to:
  /// **'The device is online'**
  String get onboardingDoneOnline;

  /// No description provided for @onboardingDoneNew.
  ///
  /// In en, this message translates to:
  /// **'The first readings are already on their way to the server.'**
  String get onboardingDoneNew;

  /// No description provided for @onboardingDoneKnown.
  ///
  /// In en, this message translates to:
  /// **'The device was added before - its name, tank and history stayed. Only the WiFi changed.'**
  String get onboardingDoneKnown;

  /// No description provided for @onboardingDoneAdded.
  ///
  /// In en, this message translates to:
  /// **'The device is added'**
  String get onboardingDoneAdded;

  /// No description provided for @onboardingDoneUncertain.
  ///
  /// In en, this message translates to:
  /// **'The connection broke while handing over the settings, and the device has not reported yet. If it does not show up as online within a few minutes, add it again - its name and tank stay.'**
  String get onboardingDoneUncertain;

  /// No description provided for @onboardingDoneSilent.
  ///
  /// In en, this message translates to:
  /// **'It has not reported to the server yet, though. If it does not show up as online within a few minutes, check that the broker is running and that the device is in WiFi range.'**
  String get onboardingDoneSilent;

  /// No description provided for @onboardingDoneSave.
  ///
  /// In en, this message translates to:
  /// **'Save and finish'**
  String get onboardingDoneSave;

  /// No description provided for @onboardingDoneLater.
  ///
  /// In en, this message translates to:
  /// **'Set up later'**
  String get onboardingDoneLater;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @settingsLanguageSystem.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get settingsLanguageSystem;

  /// No description provided for @settingsServer.
  ///
  /// In en, this message translates to:
  /// **'Server address'**
  String get settingsServer;

  /// No description provided for @settingsServerDefault.
  ///
  /// In en, this message translates to:
  /// **'{address} (default)'**
  String settingsServerDefault(String address);

  /// No description provided for @settingsServerHelper.
  ///
  /// In en, this message translates to:
  /// **'Default: {address}'**
  String settingsServerHelper(String address);

  /// No description provided for @settingsServerInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter an address like http://192.168.1.10:8000'**
  String get settingsServerInvalid;

  /// No description provided for @settingsServerUseDefault.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get settingsServerUseDefault;

  /// No description provided for @settingsServerSaveAnyway.
  ///
  /// In en, this message translates to:
  /// **'Save anyway'**
  String get settingsServerSaveAnyway;

  /// No description provided for @settingsServerChanged.
  ///
  /// In en, this message translates to:
  /// **'Server changed'**
  String get settingsServerChanged;

  /// Title of the history card on the tank screen.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get historyTitle;

  /// App bar of the history screen, with the tank's name.
  ///
  /// In en, this message translates to:
  /// **'History · {tank}'**
  String historyScreenTitle(String tank);

  /// Under the history card's title when there is no chart to show in it.
  ///
  /// In en, this message translates to:
  /// **'Level, temperature, humidity and pressure over time'**
  String get historyEntryHint;

  /// Caption of the small level chart on the tank screen's history card.
  ///
  /// In en, this message translates to:
  /// **'Level, last 24 hours'**
  String get historyEntryLast24h;

  /// Chip choosing the last 24 hours; keep it short.
  ///
  /// In en, this message translates to:
  /// **'24 h'**
  String get historyPresetDay;

  /// Chip choosing the last 7 days; keep it short.
  ///
  /// In en, this message translates to:
  /// **'7 d'**
  String get historyPresetWeek;

  /// Chip choosing the last 30 days; keep it short.
  ///
  /// In en, this message translates to:
  /// **'30 d'**
  String get historyPresetMonth;

  /// Chip choosing the last 365 days; keep it short.
  ///
  /// In en, this message translates to:
  /// **'1 year'**
  String get historyPresetYear;

  /// No description provided for @historyPeriodDay.
  ///
  /// In en, this message translates to:
  /// **'Last 24 hours'**
  String get historyPeriodDay;

  /// No description provided for @historyPeriodWeek.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get historyPeriodWeek;

  /// No description provided for @historyPeriodMonth.
  ///
  /// In en, this message translates to:
  /// **'Last 30 days'**
  String get historyPeriodMonth;

  /// The period shown, spelled out, when one of the preset chips is chosen.
  ///
  /// In en, this message translates to:
  /// **'Last year'**
  String get historyPeriodYear;

  /// Chip that opens a calendar to pick the days to show.
  ///
  /// In en, this message translates to:
  /// **'Custom…'**
  String get historyCustom;

  /// Heading of the calendar that picks a custom period.
  ///
  /// In en, this message translates to:
  /// **'Pick the days'**
  String get historyPickDays;

  /// No description provided for @historyPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous period'**
  String get historyPrevious;

  /// No description provided for @historyNext.
  ///
  /// In en, this message translates to:
  /// **'Next period'**
  String get historyNext;

  /// Tooltip of the cross that drops a custom period and goes back to the preset.
  ///
  /// In en, this message translates to:
  /// **'Back to the last days'**
  String get historyClearCustom;

  /// No description provided for @historyMetricLevel.
  ///
  /// In en, this message translates to:
  /// **'Level'**
  String get historyMetricLevel;

  /// No description provided for @historyMetricTemperature.
  ///
  /// In en, this message translates to:
  /// **'Temperature'**
  String get historyMetricTemperature;

  /// No description provided for @historyMetricHumidity.
  ///
  /// In en, this message translates to:
  /// **'Humidity'**
  String get historyMetricHumidity;

  /// Names of the four charts and of the chips that switch them on and off.
  ///
  /// In en, this message translates to:
  /// **'Pressure'**
  String get historyMetricPressure;

  /// No description provided for @historyUnitPercent.
  ///
  /// In en, this message translates to:
  /// **'%'**
  String get historyUnitPercent;

  /// The two units the level chart switches between, as symbols.
  ///
  /// In en, this message translates to:
  /// **'l'**
  String get historyUnitLitres;

  /// No description provided for @historyUnitPercentLabel.
  ///
  /// In en, this message translates to:
  /// **'Level in percent'**
  String get historyUnitPercentLabel;

  /// Tooltips of the unit switch, for screen readers.
  ///
  /// In en, this message translates to:
  /// **'Level in litres'**
  String get historyUnitLitresLabel;

  /// No description provided for @historyEmpty.
  ///
  /// In en, this message translates to:
  /// **'No measurements in this period'**
  String get historyEmpty;

  /// In one chart when the period has readings, but none of this metric (the environment sensor was silent).
  ///
  /// In en, this message translates to:
  /// **'No values in this period'**
  String get historyMetricEmpty;

  /// Lowest and highest value of a chart over the period, values with their units.
  ///
  /// In en, this message translates to:
  /// **'min {min} · max {max}'**
  String historyMinMax(String min, String max);

  /// Under the charts: how long a stretch of time each point of the line stands for.
  ///
  /// In en, this message translates to:
  /// **'One point per {interval}'**
  String historyBucket(String interval);

  /// No description provided for @historyBucketDays.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{1 day} other{{days} days}}'**
  String historyBucketDays(int days);

  /// No description provided for @historyTouchHint.
  ///
  /// In en, this message translates to:
  /// **'Touch a chart to read the values'**
  String get historyTouchHint;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'sk'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'sk':
      return AppLocalizationsSk();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
