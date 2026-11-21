"""The telemetry payload, as the firmware defines it in node_protocol.h.

    {"distance_mm":842,"temperature_c":12.34,"humidity_pct":71.2,"pressure_hpa":1013.25}

distance_mm is the tank reading proper. The other three are the environment
from the node's BME280: they come all together or not at all, and their
absence means the sensor is faulty. That rule is applied here rather than
trusted - a payload carrying only some of them is read as no environment, so
the database (whose CHECK constraints insist on all-or-nothing) never sees a
half-filled reading.
"""

import math
from typing import Any, NamedTuple

ENVIRONMENT_FIELDS = ("temperature_c", "humidity_pct", "pressure_hpa")


class Reading(NamedTuple):
    distance_mm: int | None
    temperature_c: float | None
    humidity_pct: float | None
    pressure_hpa: float | None

    @property
    def has_environment(self) -> bool:
        return self.temperature_c is not None


def _number(value: Any) -> float | None:
    # bool is an int subclass in Python; true is not a temperature. NaN and
    # infinity get through json.loads, and a REAL column would take them.
    if isinstance(value, bool) or not isinstance(value, (int, float)):
        return None
    value = float(value)
    return value if math.isfinite(value) else None


def _integer(value: Any) -> int | None:
    if isinstance(value, bool) or not isinstance(value, int):
        return None
    return value


def parse(payload: Any) -> Reading:
    """Read a decoded telemetry message. Never raises; bad fields become None."""
    if not isinstance(payload, dict):
        return Reading(None, None, None, None)

    environment = [_number(payload.get(name)) for name in ENVIRONMENT_FIELDS]
    if any(value is None for value in environment):
        environment = [None, None, None]

    return Reading(_integer(payload.get("distance_mm")), *environment)
