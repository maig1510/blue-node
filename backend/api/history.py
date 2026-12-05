"""A tank's history over a period, downsampled for a chart.

The app asks for a period - the last 24 hours, or 6 to 10 December - and gets
back a few hundred points, never the raw readings: a node sends one a second,
and a phone has no use for 86 400 of them a day. Each point covers one bucket
of time and carries its average and its extremes, for a line with a min-max
band around it.

Where the points come from depends on the period (see choose_resolution): the
raw readings for a few hours, the minute summaries for days, the hour
summaries for months. The summaries are continuous aggregates defined in
infra/timescale/init.sql, which also explains what they store and why.

Like GET /tanks/{id}/level, the levels are worked out here at read time, from
net distances and the tank as it is now - so correcting a tank's height also
corrects its history.
"""

from dataclasses import dataclass
from datetime import datetime, timedelta

import calculators
from calculators import TankCalculator
from config import settings
from models import HistoryPoint, TankHistory

# The most points one answer should hold. A phone chart is a few hundred
# pixels wide; more points than that only cost transfer and drawing.
MAX_POINTS = 500

# The longest period one request may cover. Two years of daily points is 731,
# a little past MAX_POINTS - the ladder below ends at a day - but still a
# chart a phone draws without trouble.
MAX_SPAN = timedelta(days=731)

# The bucket sizes a chart can get, finest first. choose_resolution takes the
# finest one that keeps the period within MAX_POINTS.
BUCKETS = (
    timedelta(seconds=30),
    timedelta(minutes=1),
    timedelta(minutes=5),
    timedelta(minutes=15),
    timedelta(minutes=30),
    timedelta(hours=1),
    timedelta(hours=2),
    timedelta(hours=6),
    timedelta(hours=12),
    timedelta(days=1),
)

# What one bucket is made of, from the raw readings: the same sums, counts
# and extremes the summaries store, so every source answers with the same
# columns. See telemetry_1m in init.sql.
_RAW_COLUMNS = """
    count(distance_mm)                          AS distance_n,
    sum(distance_mm - sensor_offset_mm)::float8 AS net_distance_sum_mm,
    min(distance_mm - sensor_offset_mm)         AS net_distance_min_mm,
    max(distance_mm - sensor_offset_mm)         AS net_distance_max_mm,
    count(temperature_c)                        AS env_n,
    sum(temperature_c::float8)                  AS temperature_sum_c,
    min(temperature_c)                          AS temperature_min_c,
    max(temperature_c)                          AS temperature_max_c,
    sum(humidity_pct::float8)                   AS humidity_sum_pct,
    min(humidity_pct)                           AS humidity_min_pct,
    max(humidity_pct)                           AS humidity_max_pct,
    sum(pressure_hpa::float8)                   AS pressure_sum_hpa,
    min(pressure_hpa)                           AS pressure_min_hpa,
    max(pressure_hpa)                           AS pressure_max_hpa
"""

# The same, from a summary: sums of sums and counts, extremes of extremes -
# which is what makes a coarser bucket an exact weighted average.
_SUMMARY_COLUMNS = """
    sum(distance_n)::bigint                     AS distance_n,
    sum(net_distance_sum_mm)::float8            AS net_distance_sum_mm,
    min(net_distance_min_mm)                    AS net_distance_min_mm,
    max(net_distance_max_mm)                    AS net_distance_max_mm,
    sum(env_n)::bigint                          AS env_n,
    sum(temperature_sum_c)                      AS temperature_sum_c,
    min(temperature_min_c)                      AS temperature_min_c,
    max(temperature_max_c)                      AS temperature_max_c,
    sum(humidity_sum_pct)                       AS humidity_sum_pct,
    min(humidity_min_pct)                       AS humidity_min_pct,
    max(humidity_max_pct)                       AS humidity_max_pct,
    sum(pressure_sum_hpa)                       AS pressure_sum_hpa,
    min(pressure_min_hpa)                       AS pressure_min_hpa,
    max(pressure_max_hpa)                       AS pressure_max_hpa
"""


@dataclass(frozen=True)
class Source:
    """One table a history can be read from."""

    table: str
    time_column: str
    columns: str

    # The finest bucket it can answer: its own resolution.
    finest: timedelta

    # How far back it reaches - the retention policies in init.sql. None
    # means for good.
    kept_for: timedelta | None

    def holds(self, start: datetime, now: datetime) -> bool:
        """Whether it still has data from `start` on."""
        return self.kept_for is None or start >= now - self.kept_for


RAW = Source("telemetry", "time", _RAW_COLUMNS, timedelta(0), timedelta(days=30))
MINUTES = Source("telemetry_1m", "bucket", _SUMMARY_COLUMNS, timedelta(minutes=1), timedelta(days=365))
HOURS = Source("telemetry_1h", "bucket", _SUMMARY_COLUMNS, timedelta(hours=1), None)

# Finest first.
SOURCES = (RAW, MINUTES, HOURS)


@dataclass(frozen=True)
class Resolution:
    """How a period is read: in buckets of `bucket`, from `source`."""

    bucket: timedelta
    source: Source


class InvalidPeriod(ValueError):
    """A period no history can be given for. The API answers it with 422."""


def check_period(start: datetime, end: datetime) -> None:
    """Raise InvalidPeriod unless [start, end) is a period worth answering.

    Times without a zone are refused rather than guessed: "midnight" is a
    different instant on the phone and on the server, and the difference
    would silently shift every bucket.
    """
    if start.tzinfo is None or end.tzinfo is None:
        raise InvalidPeriod("from and to need a time zone, e.g. 2026-12-06T00:00:00+01:00")
    if start >= end:
        raise InvalidPeriod("from must be before to")
    if end - start > MAX_SPAN:
        raise InvalidPeriod(f"a period may be at most {MAX_SPAN.days} days long")


def choose_resolution(start: datetime, end: datetime, now: datetime) -> Resolution:
    """The bucket and the source for the period [start, end).

    The bucket is the finest that keeps the period within MAX_POINTS. The
    source is the coarsest table that is still fine enough for it - fewer
    rows to add up - and that still holds data from `start` on.

    An older period may have lost the resolution it would otherwise get: two
    hours from three months ago would want 30-second buckets, but the raw
    readings are gone by then. It gets the finest source that is left, at
    that source's own resolution - one-minute buckets.
    """
    span = end - start
    bucket = next((b for b in BUCKETS if span / b <= MAX_POINTS), BUCKETS[-1])

    available = [source for source in SOURCES if source.holds(start, now)]
    fine_enough = [source for source in available if source.finest <= bucket]
    if fine_enough:
        return Resolution(bucket, fine_enough[-1])

    # HOURS is kept for good, so `available` is never empty.
    coarser = available[0]
    return Resolution(coarser.finest, coarser)


def query(source: Source) -> str:
    """The SQL reading one tank's buckets from `source`, oldest first.

    Explicit casts on the bucket and the zone: time_bucket has overloads
    taking an origin timestamp where this passes a zone name, and an untyped
    parameter would leave Postgres unable to choose.
    """
    column = source.time_column
    return f"""
        SELECT time_bucket(%(bucket)s::interval, {column}, %(timezone)s::text) AS time,
               {source.columns}
        FROM {source.table}
        WHERE tank_id = %(tank_id)s
          AND {column} >= %(start)s
          AND {column} < %(end)s
        GROUP BY 1
        ORDER BY 1
    """


def to_point(row: dict, calculator: TankCalculator) -> HistoryPoint:
    """One bucket's sums and extremes, as the levels and averages it stands for.

    A bucket that had readings without an environment (the BME280 was
    silent) gets no environment values, not zeros; the same for the level.
    """
    point = {"time": row["time"]}

    if row["distance_n"]:
        average = row["net_distance_sum_mm"] / row["distance_n"]
        water = calculator.water_height_from_net_mm(average)
        # The farthest the sensor saw the water is when it stood lowest:
        # the largest distance gives the smallest level, and the other way
        # round.
        lowest = calculator.water_height_from_net_mm(row["net_distance_max_mm"])
        highest = calculator.water_height_from_net_mm(row["net_distance_min_mm"])
        point.update(
            percent=round(calculator.fill_percentage(water), 1),
            percent_min=round(calculator.fill_percentage(lowest), 1),
            percent_max=round(calculator.fill_percentage(highest), 1),
            volume_l=round(calculator.current_volume_l(water), 1),
            volume_min_l=round(calculator.current_volume_l(lowest), 1),
            volume_max_l=round(calculator.current_volume_l(highest), 1),
        )

    if row["env_n"]:
        n = row["env_n"]
        # The extremes come from REAL columns and carry float4 noise
        # (12.34 as 12.340000152); two decimals is what the node sends.
        point.update(
            temperature_c=round(row["temperature_sum_c"] / n, 2),
            temperature_min_c=round(row["temperature_min_c"], 2),
            temperature_max_c=round(row["temperature_max_c"], 2),
            humidity_pct=round(row["humidity_sum_pct"] / n, 2),
            humidity_min_pct=round(row["humidity_min_pct"], 2),
            humidity_max_pct=round(row["humidity_max_pct"], 2),
            pressure_hpa=round(row["pressure_sum_hpa"] / n, 2),
            pressure_min_hpa=round(row["pressure_min_hpa"], 2),
            pressure_max_hpa=round(row["pressure_max_hpa"], 2),
        )

    return HistoryPoint(**point)


def read(cur, tank: dict, start: datetime, end: datetime, now: datetime) -> TankHistory:
    """The history of `tank` over [start, end), as the API answers it.

    `start` and `end` must have passed check_period. An `end` in the future is
    cut back to `now` - a phone clock running a little ahead is no reason to
    fail - and a period that has not begun yet simply has no points.
    """
    calculator = calculators.get(tank["shape"], float(tank["height_cm"]), tank["dimensions"])
    capacity_l = round(calculator.total_volume_l(), 1)

    end = min(end, now)
    if end <= start:
        return TankHistory(
            tank_id=tank["id"],
            start=start,
            end=start,
            bucket_s=int(BUCKETS[0].total_seconds()),
            capacity_l=capacity_l,
            points=[],
        )

    resolution = choose_resolution(start, end, now)
    cur.execute(
        query(resolution.source),
        {
            "bucket": resolution.bucket,
            # Buckets are cut at local midnight, local full hours: a daily
            # point is a day as the user lives it, not a UTC day that starts at
            # one in the morning. The server's zone rather than the phone's -
            # Flutter has no portable way to name the phone's zone, and the
            # server stands where the tanks do. HISTORY_TIMEZONE, see config.py.
            "timezone": settings.history_timezone,
            "tank_id": tank["id"],
            "start": start,
            "end": end,
        },
    )
    return TankHistory(
        tank_id=tank["id"],
        start=start,
        end=end,
        bucket_s=int(resolution.bucket.total_seconds()),
        capacity_l=capacity_l,
        points=[to_point(row, calculator) for row in cur.fetchall()],
    )
