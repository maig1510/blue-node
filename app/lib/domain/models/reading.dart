import 'environment.dart';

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
