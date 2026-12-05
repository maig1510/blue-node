/// A tank's history over a period, summarised by the backend for a chart.
///
/// The backend never sends the raw readings - a node takes one a second -
/// but a few hundred buckets, each with its average and its extremes. Like
/// [TankLevel], the levels are computed there from the tank as it is now;
/// the app only draws them.
class TankHistory {
  const TankHistory({
    required this.tankId,
    required this.from,
    required this.to,
    required this.bucket,
    required this.capacityL,
    required this.points,
  });

  final int tankId;

  /// The period actually covered. [to] is the server's "now" when the
  /// period asked for reached into the future.
  final DateTime from;
  final DateTime to;

  /// How long each point is: from 30 seconds to a day, depending on how long
  /// and how old the period is.
  final Duration bucket;

  /// The tank's volume when full, for a litre axis.
  final double capacityL;

  /// Oldest first. A bucket without any reading has no point, so a gap in
  /// the times is a gap in the measurements.
  final List<HistoryPoint> points;

  factory TankHistory.fromJson(Map<String, dynamic> json) => TankHistory(
    tankId: json['tank_id'] as int,
    from: DateTime.parse(json['from'] as String),
    to: DateTime.parse(json['to'] as String),
    bucket: Duration(seconds: json['bucket_s'] as int),
    capacityL: (json['capacity_l'] as num).toDouble(),
    points: [
      for (final point in json['points'] as List)
        HistoryPoint.fromJson(point as Map<String, dynamic>),
    ],
  );
}

/// One bucket of a [TankHistory]: averages and extremes over [TankHistory.bucket].
///
/// A value is null when the bucket had no reading of it - the level without
/// the environment while the BME280 was silent, for instance.
class HistoryPoint {
  const HistoryPoint({
    required this.time,
    this.percent,
    this.percentMin,
    this.percentMax,
    this.volumeL,
    this.volumeMinL,
    this.volumeMaxL,
    this.temperatureC,
    this.temperatureMinC,
    this.temperatureMaxC,
    this.humidityPct,
    this.humidityMinPct,
    this.humidityMaxPct,
    this.pressureHpa,
    this.pressureMinHpa,
    this.pressureMaxHpa,
  });

  /// Where the bucket starts.
  final DateTime time;

  final double? percent;
  final double? percentMin;
  final double? percentMax;
  final double? volumeL;
  final double? volumeMinL;
  final double? volumeMaxL;
  final double? temperatureC;
  final double? temperatureMinC;
  final double? temperatureMaxC;
  final double? humidityPct;
  final double? humidityMinPct;
  final double? humidityMaxPct;

  /// Station pressure, not reduced to sea level - as in [Environment].
  final double? pressureHpa;
  final double? pressureMinHpa;
  final double? pressureMaxHpa;

  factory HistoryPoint.fromJson(Map<String, dynamic> json) => HistoryPoint(
    time: DateTime.parse(json['time'] as String),
    percent: _number(json['percent']),
    percentMin: _number(json['percent_min']),
    percentMax: _number(json['percent_max']),
    volumeL: _number(json['volume_l']),
    volumeMinL: _number(json['volume_min_l']),
    volumeMaxL: _number(json['volume_max_l']),
    temperatureC: _number(json['temperature_c']),
    temperatureMinC: _number(json['temperature_min_c']),
    temperatureMaxC: _number(json['temperature_max_c']),
    humidityPct: _number(json['humidity_pct']),
    humidityMinPct: _number(json['humidity_min_pct']),
    humidityMaxPct: _number(json['humidity_max_pct']),
    pressureHpa: _number(json['pressure_hpa']),
    pressureMinHpa: _number(json['pressure_min_hpa']),
    pressureMaxHpa: _number(json['pressure_max_hpa']),
  );

  static double? _number(Object? value) => (value as num?)?.toDouble();
}
