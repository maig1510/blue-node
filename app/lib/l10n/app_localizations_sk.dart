// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Slovak (`sk`).
class AppLocalizationsSk extends AppLocalizations {
  AppLocalizationsSk([String locale = 'sk']) : super(locale);

  @override
  String get languageName => 'Slovenčina';

  @override
  String get commonRefresh => 'Obnoviť';

  @override
  String get commonRetry => 'Skúsiť znova';

  @override
  String get commonCancel => 'Zrušiť';

  @override
  String get commonOk => 'OK';

  @override
  String get commonBack => 'Späť';

  @override
  String get commonClose => 'Zavrieť';

  @override
  String get commonEdit => 'Upraviť';

  @override
  String get commonDelete => 'Zmazať';

  @override
  String get commonRemove => 'Odstrániť';

  @override
  String get commonSave => 'Uložiť';

  @override
  String get commonSaveChanges => 'Uložiť zmeny';

  @override
  String get commonLoading => 'Načítavam…';

  @override
  String get commonName => 'Názov';

  @override
  String get navTanks => 'Nádrže';

  @override
  String get navDevices => 'Zariadenia';

  @override
  String apiErrorUnreachable(String address) {
    return 'Server $address je nedostupný';
  }

  @override
  String get apiErrorBadResponse => 'Server poslal neočakávanú odpoveď';

  @override
  String get apiErrorNotFound => 'Nenašlo sa na serveri';

  @override
  String get apiErrorConflict => 'Konflikt s údajmi na serveri';

  @override
  String get apiErrorInvalidValue => 'Server odmietol niektorú hodnotu';

  @override
  String apiErrorServer(int status) {
    return 'Chyba servera (HTTP $status)';
  }

  @override
  String apiErrorRejected(int status) {
    return 'Server odmietol požiadavku (HTTP $status)';
  }

  @override
  String timeMeasuredToday(String time) {
    return 'Namerané o $time';
  }

  @override
  String timeMeasuredOn(String date, String time) {
    return 'Namerané $date o $time';
  }

  @override
  String get timeNeverSeen => 'ešte sa neozvalo';

  @override
  String get timeJustNow => 'práve teraz';

  @override
  String timeMinutesAgo(int minutes) {
    return 'pred $minutes min';
  }

  @override
  String timeHoursAgo(int hours) {
    return 'pred $hours h';
  }

  @override
  String timeDaysAgo(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'pred $days dňami',
      one: 'pred 1 dňom',
    );
    return '$_temp0';
  }

  @override
  String get tanksAdd => 'Pridať nádrž';

  @override
  String get tanksEmpty =>
      'Zatiaľ žiadne nádrže.\nPridaj prvú tlačidlom nižšie.';

  @override
  String get tankLowLevel => 'Nízka hladina';

  @override
  String get tankNoReading => 'Bez merania';

  @override
  String get tankShapeCylinder => 'Valec';

  @override
  String get tankShapeRectangular => 'Kváder';

  @override
  String get tankShapeTriangular => 'Trojuholník';

  @override
  String get tankDimensionDiameter => 'Priemer';

  @override
  String get tankDimensionWidth => 'Šírka';

  @override
  String get tankDimensionDepth => 'Hĺbka';

  @override
  String get tankDimensionBase => 'Základňa';

  @override
  String get tankDimensionTriangleHeight => 'Výška trojuholníka';

  @override
  String get tankDimensionTriangleHeightHint =>
      'Výška podstavy v pôdoryse, nie výška nádrže';

  @override
  String get tankGone => 'Nádrž už neexistuje';

  @override
  String get tankDeleteTitle => 'Zmazať nádrž?';

  @override
  String tankDeleteMessage(String name) {
    return '„$name\" sa zmaže natrvalo aj s históriou meraní. Priradený senzor zostane, len sa uvoľní.';
  }

  @override
  String get tankWater => 'Voda';

  @override
  String get tankVolume => 'Objem';

  @override
  String get tankCapacity => 'Kapacita';

  @override
  String get tankInfo => 'Nádrž';

  @override
  String get tankShape => 'Tvar';

  @override
  String get tankHeight => 'Výška';

  @override
  String get tankSensors => 'Senzory';

  @override
  String get tankNoSensor => 'Žiadny senzor';

  @override
  String get tankNoSensorHint => 'Prirad ho v záložke Zariadenia.';

  @override
  String tankSensorOffset(String offset) {
    return 'Posun senzora $offset';
  }

  @override
  String get tankNothingMeasured => 'Senzor zatiaľ nič nenameral.';

  @override
  String get tankNoSensorAssigned => 'Nádrž nemá priradený senzor.';

  @override
  String get weatherTitle => 'Počasie';

  @override
  String get weatherSensorSilent => 'Senzor prostredia neodpovedá';

  @override
  String get weatherTemperature => 'teplota';

  @override
  String get weatherHumidity => 'vlhkosť';

  @override
  String get weatherPressure => 'tlak';

  @override
  String get weatherFrost => 'Mráz';

  @override
  String get weatherHeat => 'Horúco';

  @override
  String get tankFormEditTitle => 'Upraviť nádrž';

  @override
  String get tankFormNameRequired => 'Zadaj názov';

  @override
  String get tankFormHeight => 'Výška nádrže';

  @override
  String get tankFormHeightHint => 'Zvislá výška od dna po hornú hranu';

  @override
  String get tankFormSensor => 'Senzor';

  @override
  String get tankFormSensorHint =>
      'Zariadenie, ktoré meria hladinu tejto nádrže';

  @override
  String get tankFormNoSensor => 'Žiadny';

  @override
  String tankFormSensorElsewhere(String device, String tank) {
    return '$device (meria $tank)';
  }

  @override
  String get tankFormOtherTank => 'inú nádrž';

  @override
  String get tankFormNumberRequired => 'Zadaj číslo';

  @override
  String get tankFormMustBePositive => 'Musí byť väčšie ako 0';

  @override
  String tankFormAssignFailed(String error) {
    return 'Nádrž uložená, ale priradenie senzora zlyhalo: $error';
  }

  @override
  String get devicesAdd => 'Pridať zariadenie';

  @override
  String get devicesEmpty =>
      'Žiadne zariadenia.\nPridaj prvé tlačidlom Pridať zariadenie - spáruješ ho cez Bluetooth a nastavíš mu WiFi.';

  @override
  String get devicesNoTank => 'bez nádrže';

  @override
  String get deviceOnline => 'Online';

  @override
  String get deviceOffline => 'Offline';

  @override
  String deviceFirmwareShort(String version) {
    return 'fw $version';
  }

  @override
  String get deviceGone => 'Zariadenie už neexistuje';

  @override
  String get deviceRemoveTitle => 'Odstrániť zariadenie?';

  @override
  String deviceRemoveMessage(String name) {
    return '„$name\" sa odstráni a vráti do továrenského nastavenia. Znova ho pridáš tlačidlom Pridať zariadenie. História meraní nádrže zostane.';
  }

  @override
  String get deviceRemoveOffline =>
      'Zariadenie je teraz offline - vymaže sa, keď sa najbližšie pripojí.';

  @override
  String get deviceSettings => 'Nastavenia';

  @override
  String get deviceTank => 'Nádrž';

  @override
  String get deviceNoTank => 'žiadna';

  @override
  String get deviceSensorOffset => 'Posun senzora';

  @override
  String get deviceInfo => 'Zariadenie';

  @override
  String get deviceNodeId => 'Node ID';

  @override
  String get deviceMac => 'MAC';

  @override
  String get deviceMacUnknown => 'zatiaľ neohlásená';

  @override
  String get deviceFirmware => 'Firmvér';

  @override
  String get deviceLastSeen => 'Naposledy';

  @override
  String get deviceRegistered => 'Registrované';

  @override
  String get deviceReading => 'Meranie';

  @override
  String get deviceNothingMeasured => 'Zatiaľ nič nenameralo';

  @override
  String get deviceDistanceToWater => 'vzdialenosť k hladine';

  @override
  String get deviceEnvironmentSilent => 'Senzor prostredia nehlási hodnoty';

  @override
  String get deviceFormTitle => 'Upraviť zariadenie';

  @override
  String deviceFormNameHint(String nodeId) {
    return 'Prázdne pole zobrazí $nodeId';
  }

  @override
  String get deviceFormTankHint =>
      'Nádrž, ktorej hladinu toto zariadenie meria';

  @override
  String get deviceFormNoTank => 'Žiadna';

  @override
  String deviceFormTankTaken(String tank, String sensor) {
    return '$tank (senzor $sensor)';
  }

  @override
  String get deviceFormOffsetHint =>
      'Koľko mm nad hornou hranou nádrže je čelo senzora';

  @override
  String get deviceFormOffsetInvalid => 'Zadaj celé číslo ≥ 0';

  @override
  String get deviceFormTankHasSensor =>
      'Táto nádrž už má iný senzor. Najprv ho z nej odober.';

  @override
  String get onboardingPreparing => 'Pripravujem Bluetooth…';

  @override
  String onboardingConnecting(String name) {
    return 'Pripájam sa k $name…';
  }

  @override
  String get onboardingConnectingUnnamed => 'Pripájam sa k zariadeniu…';

  @override
  String get onboardingConfirmTitle => 'Krátko stlač tlačidlo na zariadení';

  @override
  String get onboardingConfirmMessage =>
      'LED na zariadení rýchlo bliká namodro. Stlačením potvrdíš, že ho pridávaš ty - cudzí telefón v dosahu to bez tlačidla nedokáže.';

  @override
  String get onboardingTestingWifi => 'Zariadenie sa skúša pripojiť na WiFi…';

  @override
  String get onboardingTestingWifiMessage => 'Môže to trvať až pol minúty.';

  @override
  String get onboardingRegistering => 'Registrujem zariadenie na serveri…';

  @override
  String get onboardingFinishing => 'Zariadenie sa reštartuje a pripája…';

  @override
  String get onboardingFinishingMessage =>
      'Čakám, kým pošle prvú správu na server.';

  @override
  String get onboardingFailed => 'Nepodarilo sa';

  @override
  String get onboardingBluetoothOffTitle => 'Zapni Bluetooth';

  @override
  String get onboardingBluetoothOffMessage =>
      'Zariadenie sa pridáva cez Bluetooth. Zapni ho a skús to znova.';

  @override
  String get onboardingBleUnsupportedTitle =>
      'Telefón nepodporuje Bluetooth LE';

  @override
  String get onboardingBleUnsupportedMessage =>
      'Bez neho sa zariadenie pridať nedá.';

  @override
  String get onboardingBlePermissionTitle => 'Chýba povolenie Bluetooth';

  @override
  String get onboardingBlePermissionMessage =>
      'Aplikácia ho potrebuje, aby našla zariadenie v okolí. Povoľ ho a skús to znova, prípadne v nastaveniach telefónu.';

  @override
  String get onboardingScanTitle => 'Zapni párovanie na zariadení';

  @override
  String get onboardingScanMessage =>
      'Podrž tlačidlo na zariadení 3 sekundy, kým LED nezačne pomaly blikať namodro. Nové zariadenie je v párovacom režime samo hneď po zapnutí.';

  @override
  String get onboardingScanSearching => 'Hľadám zariadenia v okolí…';

  @override
  String get onboardingScanWifiChange => 'zmena WiFi';

  @override
  String get onboardingScanAlreadyAdded => 'Už pridané';

  @override
  String onboardingSignal(int rssi, String distance) {
    return 'Signál $rssi dBm, $distance';
  }

  @override
  String get onboardingSignalVeryClose => 'veľmi blízko';

  @override
  String get onboardingSignalClose => 'blízko';

  @override
  String get onboardingSignalFar => 'ďaleko';

  @override
  String get onboardingWifiTitle => 'Vyber WiFi pre zariadenie';

  @override
  String get onboardingWifiMessage =>
      'Zariadenie sa pripája len na siete 2,4 GHz.';

  @override
  String get onboardingWifiNetworks => 'Siete v dosahu zariadenia';

  @override
  String get onboardingWifiRescan => 'Hľadať znova';

  @override
  String get onboardingWifiOther => 'Iná sieť…';

  @override
  String get onboardingWifiSsid => 'Názov siete (SSID)';

  @override
  String get onboardingWifiPassword => 'Heslo';

  @override
  String get onboardingWifiOpenHint => 'Prázdne pre otvorenú sieť';

  @override
  String get onboardingWifiShowPassword => 'Zobraziť heslo';

  @override
  String get onboardingWifiHidePassword => 'Skryť heslo';

  @override
  String get onboardingWifiPasswordTooLong =>
      'Heslo môže mať najviac 63 znakov (alebo 64 hexadecimálnych číslic). Znaky s diakritikou sa rátajú dvakrát.';

  @override
  String get onboardingWifiSsidTooLong =>
      'Názov siete môže mať najviac 32 znakov (s diakritikou menej).';

  @override
  String get onboardingWifiConnect => 'Pripojiť';

  @override
  String get onboardingWifiBack => 'Späť na zoznam zariadení';

  @override
  String get wifiProblemInvalid =>
      'Neplatný názov siete alebo heslo (heslo má 8 až 63 znakov alebo 64 hexadecimálnych číslic).';

  @override
  String get wifiProblemBusy =>
      'Zariadenie teraz nevie spustiť test WiFi. Skús to znova.';

  @override
  String get wifiProblemWrongPassword => 'Nesprávne heslo k WiFi.';

  @override
  String get wifiProblemNetworkNotFound =>
      'Zariadenie túto sieť nevidí. Je v dosahu a na 2,4 GHz?';

  @override
  String get wifiProblemTimeout => 'Pripojenie k WiFi trvalo príliš dlho.';

  @override
  String get wifiProblemFailed => 'Pripojenie k WiFi zlyhalo.';

  @override
  String onboardingFailBluetooth(String detail) {
    return 'Bluetooth sa nedá použiť: $detail';
  }

  @override
  String onboardingFailScan(String detail) {
    return 'Hľadanie zariadení zlyhalo: $detail';
  }

  @override
  String onboardingFailFirmware(int version) {
    return 'Zariadenie má nepodporovaný firmvér (protokol $version). Aktualizuj aplikáciu.';
  }

  @override
  String onboardingFailConnection(String detail) {
    return 'Spojenie so zariadením zlyhalo: $detail';
  }

  @override
  String get onboardingFailConfirmTimeout =>
      'Potvrdenie vypršalo. Podrž tlačidlo na zariadení 3 s a skús to znova - po pripojení ho krátko stlač.';

  @override
  String onboardingFailRegistration(String error) {
    return 'Registrácia na serveri zlyhala: $error';
  }

  @override
  String get onboardingFailDisconnected =>
      'Zariadenie ukončilo spojenie. Podrž jeho tlačidlo 3 s a skús to znova.';

  @override
  String get onboardingFailNotConfirmed =>
      'Zariadenie nebolo potvrdené tlačidlom. Skús to znova.';

  @override
  String get onboardingFailWifiLost =>
      'Zariadenie stratilo WiFi pred dokončením.';

  @override
  String get onboardingFailInvalidUri =>
      'Server poslal neplatnú adresu brokera.';

  @override
  String get onboardingFailStorage => 'Zariadenie nevedelo uložiť nastavenia.';

  @override
  String onboardingFailUnexpected(String code) {
    return 'Zariadenie odpovedalo neočakávane ($code).';
  }

  @override
  String get onboardingDoneOnline => 'Zariadenie je online';

  @override
  String get onboardingDoneNew => 'Prvé merania už idú na server.';

  @override
  String get onboardingDoneKnown =>
      'Zariadenie už bolo pridané predtým - jeho názov, nádrž a história zostali. Zmenila sa len WiFi.';

  @override
  String get onboardingDoneAdded => 'Zariadenie je pridané';

  @override
  String get onboardingDoneUncertain =>
      'Spojenie sa prerušilo pri odovzdávaní nastavení a zariadenie sa zatiaľ neozvalo. Ak sa neobjaví ako online do pár minút, pridaj ho znova - jeho názov a nádrž zostanú.';

  @override
  String get onboardingDoneSilent =>
      'Na server sa ale zatiaľ neozvalo. Ak sa neobjaví ako online do pár minút, skontroluj, či beží broker a či je zariadenie v dosahu WiFi.';

  @override
  String get onboardingDoneSave => 'Uložiť a dokončiť';

  @override
  String get onboardingDoneLater => 'Nastavím neskôr';

  @override
  String get settingsTitle => 'Nastavenia';

  @override
  String get settingsLanguage => 'Jazyk';

  @override
  String get settingsLanguageSystem => 'Podľa systému';

  @override
  String get settingsServer => 'Adresa servera';

  @override
  String settingsServerDefault(String address) {
    return '$address (predvolená)';
  }

  @override
  String settingsServerHelper(String address) {
    return 'Predvolená: $address';
  }

  @override
  String get settingsServerInvalid =>
      'Zadaj adresu v tvare http://192.168.1.10:8000';

  @override
  String get settingsServerUseDefault => 'Predvolená';

  @override
  String get settingsServerSaveAnyway => 'Uložiť aj tak';

  @override
  String get settingsServerChanged => 'Server zmenený';

  @override
  String get historyTitle => 'História';

  @override
  String historyScreenTitle(String tank) {
    return 'História · $tank';
  }

  @override
  String get historyEntryHint => 'Hladina, teplota, vlhkosť a tlak v čase';

  @override
  String get historyEntryLast24h => 'Hladina za posledných 24 hodín';

  @override
  String get historyPresetDay => '24 h';

  @override
  String get historyPresetWeek => '7 d';

  @override
  String get historyPresetMonth => '30 d';

  @override
  String get historyPresetYear => '1 rok';

  @override
  String get historyPeriodDay => 'Posledných 24 hodín';

  @override
  String get historyPeriodWeek => 'Posledných 7 dní';

  @override
  String get historyPeriodMonth => 'Posledných 30 dní';

  @override
  String get historyPeriodYear => 'Posledný rok';

  @override
  String get historyCustom => 'Vlastné…';

  @override
  String get historyPickDays => 'Vyber dni';

  @override
  String get historyPrevious => 'Predchádzajúce obdobie';

  @override
  String get historyNext => 'Nasledujúce obdobie';

  @override
  String get historyClearCustom => 'Späť na posledné dni';

  @override
  String get historyMetricLevel => 'Hladina';

  @override
  String get historyMetricTemperature => 'Teplota';

  @override
  String get historyMetricHumidity => 'Vlhkosť';

  @override
  String get historyMetricPressure => 'Tlak';

  @override
  String get historyUnitPercent => '%';

  @override
  String get historyUnitLitres => 'l';

  @override
  String get historyUnitPercentLabel => 'Hladina v percentách';

  @override
  String get historyUnitLitresLabel => 'Hladina v litroch';

  @override
  String get historyEmpty => 'V tomto období nie sú žiadne merania';

  @override
  String get historyMetricEmpty => 'V tomto období bez hodnôt';

  @override
  String historyMinMax(String min, String max) {
    return 'min $min · max $max';
  }

  @override
  String historyBucket(String interval) {
    return 'Jeden bod za $interval';
  }

  @override
  String historyBucketDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days dní',
      few: '$days dni',
      one: '1 deň',
    );
    return '$_temp0';
  }

  @override
  String get historyTouchHint => 'Dotkni sa grafu a uvidíš hodnoty';
}
