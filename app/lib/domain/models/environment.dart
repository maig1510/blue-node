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

  /// At or above this, the tank is reported as hot.
  ///
  /// Warm standing water grows algae and evaporates; like the frost mark it
  /// is the air at the node, which is what the water follows.
  static const heatThresholdC = 30.0;

  bool get isHot => temperatureC >= heatThresholdC;

  factory Environment.fromJson(Map<String, dynamic> json) => Environment(
    temperatureC: (json['temperature_c'] as num).toDouble(),
    humidityPct: (json['humidity_pct'] as num).toDouble(),
    pressureHpa: (json['pressure_hpa'] as num).toDouble(),
  );

  /// The `environment` field of a reading or level: null means no environment.
  static Environment? maybeFromJson(Object? json) =>
      json == null ? null : Environment.fromJson(json as Map<String, dynamic>);
}
