"""Request and response schemas."""

import re
from datetime import datetime
from typing import Literal

from pydantic import BaseModel, ConfigDict, Field, field_validator, model_validator

import calculators
from calculators import Shape


# Separators are optional and may be ":" or "-", so the MAC can be pasted in
# any of the usual spellings; what is left has to be exactly six hex octets.
_MAC_SEPARATORS = re.compile(r"[:-]")
_MAC_HEX = re.compile(r"[0-9A-Fa-f]{12}")


class Device(BaseModel):
    """A registered node. Rows are created by POST /devices during onboarding."""

    id: int
    node_id: str
    mac_address: str
    name: str | None = None
    tank_id: int | None = None
    sensor_offset_mm: int
    firmware: str | None = None
    is_online: bool
    created_at: datetime
    last_seen_at: datetime | None = None


class DeviceCreate(BaseModel):
    """Body of POST /devices: the MAC the app read from the node over BLE.

    The MAC is the device's identity - node_id is derived from it in the
    database - so it is normalised here to one canonical spelling
    (AA:BB:CC:DD:EE:FF) before it gets anywhere near SQL.
    """

    model_config = ConfigDict(extra="forbid")

    mac_address: str

    @field_validator("mac_address")
    @classmethod
    def normalise_mac(cls, value: str) -> str:
        digits = _MAC_SEPARATORS.sub("", value.strip())
        if not _MAC_HEX.fullmatch(digits):
            raise ValueError("expected a MAC address of six hex octets, e.g. A4:C1:F8:2B:70:C8")
        digits = digits.upper()
        return ":".join(digits[i:i + 2] for i in range(0, 12, 2))


class DeviceRegistration(Device):
    """What POST /devices answers: the device row plus what the node needs next.

    broker_uri is handed to the node over BLE as the last onboarding step, so
    the firmware carries no broker address of its own.
    """

    broker_uri: str


class DeviceUpdate(BaseModel):
    """The fields a human owns. Everything else is written by registration or ingest.

    name and tank_id are nullable *and* optional, and the two mean different
    things: omitting a field leaves it alone, sending null clears it. The
    handler tells them apart with model_dump(exclude_unset=True), so the
    defaults here are never actually used as values.

    sensor_offset_mm is the exception - its column is NOT NULL, so it can be
    changed but not cleared, and an explicit null is rejected rather than
    passed to the database to fail there as a 500.
    """

    model_config = ConfigDict(extra="forbid")

    name: str | None = None
    tank_id: int | None = None
    sensor_offset_mm: int | None = Field(default=None, ge=0)

    @model_validator(mode="after")
    def reject_null_offset(self):
        if "sensor_offset_mm" in self.model_fields_set and self.sensor_offset_mm is None:
            raise ValueError("sensor_offset_mm cannot be null")
        return self


class Tank(BaseModel):
    """A physical tank."""

    id: int
    name: str
    shape: Shape
    height_cm: float
    dimensions: dict
    created_at: datetime
    updated_at: datetime


class TankCreate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    name: str = Field(min_length=1)
    shape: Shape
    height_cm: float = Field(gt=0)
    dimensions: dict

    @model_validator(mode="after")
    def check_dimensions(self):
        """dimensions has to carry the measurements this shape needs."""
        calculators.validate_dimensions(self.shape, self.dimensions)
        return self


class TankUpdate(BaseModel):
    """A partial update.

    Deliberately does NOT validate dimensions against shape: a PATCH may carry
    either field alone, so the pair is only complete once it is merged with the
    row already in the database. Validating here would accept switching a
    cylinder to shape "box" while leaving its diameter_cm behind. The handler
    validates the merged result instead.

    Unlike DeviceUpdate, every column behind these fields is NOT NULL, so there
    is nothing to clear: the handler reads this with model_dump(exclude_none=True),
    which makes an explicit null mean the same as omitting the field.
    """

    model_config = ConfigDict(extra="forbid")

    name: str | None = Field(default=None, min_length=1)
    shape: Shape | None = None
    height_cm: float | None = Field(default=None, gt=0)
    dimensions: dict | None = None


class Environment(BaseModel):
    """The air around the tank at the moment of a reading, from the node's BME280.

    Every node carries the sensor, so a reading without an environment
    (the field is null where this model is used) means the sensor is faulty.
    """

    temperature_c: float
    humidity_pct: float
    pressure_hpa: float

    @classmethod
    def from_row(cls, row: dict) -> "Environment | None":
        """Build from a row with temperature_c, humidity_pct and pressure_hpa columns.

        The database keeps the three all-or-nothing (CHECK constraints in
        init.sql), so testing one of them is enough.
        """
        if row["temperature_c"] is None:
            return None
        return cls(
            temperature_c=row["temperature_c"],
            humidity_pct=row["humidity_pct"],
            pressure_hpa=row["pressure_hpa"],
        )


class TankLevel(BaseModel):
    """A tank's fill state, derived from its newest reading.

    device_id is the sensor assigned to the tank now - null when it has none,
    in which case the level is the last one known from the tank's history.
    environment comes from the same reading as the level.
    """

    tank_id: int
    device_id: int | None = None
    distance_mm: int
    time: datetime
    water_height_mm: float
    percent: float
    volume_l: float
    capacity_l: float
    environment: Environment | None = None


class Reading(BaseModel):
    """One measurement of one device."""

    device_id: int
    distance_mm: int | None = None
    time: datetime
    environment: Environment | None = None


class HistoryPoint(BaseModel):
    """One bucket of a tank's history: its averages and extremes.

    time is where the bucket starts; TankHistory.bucket_s says how long it
    is. Every value is null when the bucket had no reading of it - a level
    without an environment while the BME280 was silent. A bucket without
    any reading has no point at all, so a gap in the points is a gap in the
    measurements.

    The level is in both forms the app can show, percent and litres, each
    from the tank as it is now (see history.py).
    """

    time: datetime
    percent: float | None = None
    percent_min: float | None = None
    percent_max: float | None = None
    volume_l: float | None = None
    volume_min_l: float | None = None
    volume_max_l: float | None = None
    temperature_c: float | None = None
    temperature_min_c: float | None = None
    temperature_max_c: float | None = None
    humidity_pct: float | None = None
    humidity_min_pct: float | None = None
    humidity_max_pct: float | None = None
    pressure_hpa: float | None = None
    pressure_min_hpa: float | None = None
    pressure_max_hpa: float | None = None


class TankHistory(BaseModel):
    """What GET /tanks/{id}/history answers.

    from and to are the period actually covered: to is cut back to the
    server's clock when it asked for the future. Spelled "from"/"to" on the
    wire, like the query; start/end in Python, where "from" is a keyword.
    capacity_l comes along so a chart in litres can scale its axis to the
    tank without a second request.
    """

    model_config = ConfigDict(populate_by_name=True)

    tank_id: int
    start: datetime = Field(alias="from")
    end: datetime = Field(alias="to")
    bucket_s: int
    capacity_l: float
    points: list[HistoryPoint]


class Health(BaseModel):
    """What GET /healthz answers: the server is up, and which one it is.

    api is the compatibility level the app checks before anything else, see
    routers/health.py; version is the release, for people and bug reports.
    """

    status: Literal["ok"] = "ok"
    version: str
    api: int


class LoginRequest(BaseModel):
    """Body of POST /auth/login.

    client_name is how the token will be listed among the account's
    signed-in devices ("Pixel 8"), so each phone can be told apart and
    signed out on its own. The limits only keep absurd input out; the
    password is never checked against a policy here.
    """

    username: str = Field(min_length=1, max_length=64)
    password: str = Field(min_length=1, max_length=1024)
    client_name: str = Field(min_length=1, max_length=100)


class AccessToken(BaseModel):
    """A successful sign-in, shaped like an OAuth 2.0 token response
    (RFC 6749, section 5.1), so it reads as what it is."""

    access_token: str
    token_type: Literal["bearer"] = "bearer"


class Me(BaseModel):
    """GET /me: who the token belongs to, and so what the app may offer."""

    id: int
    username: str
    role: Literal["editor", "viewer"]
