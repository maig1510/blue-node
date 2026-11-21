/// The air around the tank at the moment of a reading, from the node's BME280.
///
/// Every node carries the sensor, so where an [Environment] is expected but
/// null, the sensor is faulty - not missing by design.
class Environment {
  const Environment({
    required this.temperatureC,
    required this.humidityPct,
    required this.pressureHpa,
  });

  final double temperatureC;
  final double humidityPct;

  /// Station pressure, not reduced to sea level.
  final double pressureHpa;

  /// At or below this, the tank is reported as at risk of freezing.
  ///
  /// Above 0 on purpose: the sensor measures the air at the node, and the
  /// point is to warn before pipes and the water surface start to ice. One
  /// named number in one place, like [TankLevel.lowPercentThreshold].
  static const frostThresholdC = 2.0;

  bool get isFreezing => temperatureC <= frostThresholdC;

  // One formatting for every screen that shows the environment.
  String get temperatureLabel => '${temperatureC.toStringAsFixed(1)} °C';
  String get humidityLabel => '${humidityPct.toStringAsFixed(0)} %';
  String get pressureLabel => '${pressureHpa.toStringAsFixed(0)} hPa';

  factory Environment.fromJson(Map<String, dynamic> json) => Environment(
    temperatureC: (json['temperature_c'] as num).toDouble(),
    humidityPct: (json['humidity_pct'] as num).toDouble(),
    pressureHpa: (json['pressure_hpa'] as num).toDouble(),
  );

  /// The `environment` field of a reading or level: null means no environment.
  static Environment? maybeFromJson(Object? json) =>
      json == null ? null : Environment.fromJson(json as Map<String, dynamic>);
}

/// A tank's fill state, as computed by the backend from the newest reading.
///
/// All of the maths lives in `backend/api/calculators/` — the app only
/// formats what it is given.
class TankLevel {
  const TankLevel({
    required this.tankId,
    required this.deviceId,
    required this.distanceMm,
    required this.time,
    required this.waterHeightMm,
    required this.percent,
    required this.volumeL,
    required this.capacityL,
    required this.environment,
  });

  final int tankId;

  /// The sensor assigned to the tank now, or null when it has none - the level
  /// is then the last one known from the tank's history.
  final int? deviceId;

  /// Raw sensor reading: distance from the sensor face down to the water.
  final int distanceMm;

  final DateTime time;
  final double waterHeightMm;
  final double percent;
  final double volumeL;
  final double capacityL;

  /// Conditions at the tank, from the same reading as the level. Null when
  /// that reading came without them: the node's BME280 is faulty.
  final Environment? environment;

  /// Below this, the tank is reported as running low.
  ///
  /// One named number in one place: the list and the detail screen both decide
  /// their status chip from it, so changing when a tank counts as "low" is a
  /// one-line edit rather than a hunt through the screens.
  static const lowPercentThreshold = 25.0;

  /// Fill fraction for progress indicators, 0.0-1.0.
  double get fraction => (percent / 100).clamp(0.0, 1.0);

  bool get isLow => percent < lowPercentThreshold;

  factory TankLevel.fromJson(Map<String, dynamic> json) => TankLevel(
    tankId: json['tank_id'] as int,
    deviceId: json['device_id'] as int?,
    distanceMm: json['distance_mm'] as int,
    time: DateTime.parse(json['time'] as String),
    waterHeightMm: (json['water_height_mm'] as num).toDouble(),
    percent: (json['percent'] as num).toDouble(),
    volumeL: (json['volume_l'] as num).toDouble(),
    capacityL: (json['capacity_l'] as num).toDouble(),
    environment: Environment.maybeFromJson(json['environment']),
  );
}

/// One raw measurement, from /devices/{id}/latest.
class Reading {
  const Reading({
    required this.deviceId,
    required this.distanceMm,
    required this.time,
    required this.environment,
  });

  final int deviceId;
  final int? distanceMm;
  final DateTime time;

  /// Null when the reading came without it: the node's BME280 is faulty.
  final Environment? environment;

  factory Reading.fromJson(Map<String, dynamic> json) => Reading(
    deviceId: json['device_id'] as int,
    distanceMm: json['distance_mm'] as int?,
    time: DateTime.parse(json['time'] as String),
    environment: Environment.maybeFromJson(json['environment']),
  );
}
