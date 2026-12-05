"""HTTP API over the blue-node database.

Telemetry is read-only here - the ingest side owns those writes. What this API
owns is everything no machine can know by itself: which devices exist at all
(registered during onboarding, removed again on request), a device's name,
which tank it watches, how high above the rim it is mounted, and the tanks
themselves.

Measurements belong to tanks, not devices (see telemetry in init.sql): a
tank's level comes from its own history, a device only carries its newest
reading, and a tank has at most one sensor at a time.

Errors use real status codes: 404 for an unknown device or tank, 409 for a
second sensor on one tank, 422 for measurements that do not match the shape
they claim, 503 when Postgres or the MQTT broker is unreachable. Reporting a
failed write as a success would be actively misleading.

Known gap: there is no authentication anywhere in this stack, so the writes are
as open as the reads. Acceptable for a LAN development setup, not beyond it.
"""

import logging
import os
from datetime import datetime, timezone
from typing import Annotated

import psycopg
from fastapi import FastAPI, HTTPException, Query, Response
from fastapi.responses import JSONResponse
from psycopg.types.json import Jsonb
from pydantic import ValidationError

import broker
import calculators
import db
import history
from models import (
    Device,
    DeviceCreate,
    DeviceRegistration,
    DeviceUpdate,
    Environment,
    Reading,
    Tank,
    TankCreate,
    TankHistory,
    TankLevel,
    TankUpdate,
)

logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(message)s")
log = logging.getLogger("api")

# The broker address as seen from a node on the WiFi, not from inside the
# compose network: onboarding hands it to the node over BLE. Unset means
# onboarding cannot work at all, which POST /devices reports as such.
MQTT_PUBLIC_URI = os.getenv("MQTT_PUBLIC_URI")

DEVICE_COLUMNS = """
    id, node_id, mac_address::text AS mac_address, name, tank_id,
    sensor_offset_mm, firmware, is_online, created_at, last_seen_at
"""

TANK_COLUMNS = "id, name, shape, height_cm, dimensions, created_at, updated_at"

# The tank's newest reading, with the offset of the sensor that took it - a
# sensor swapped in since may hang at another height - and the environment
# measured with it. ORDER BY time DESC walks the (tank_id, time DESC) index
# backwards and LIMIT 1 stops after the first row, so this stays cheap as the
# hypertable grows.
TANK_LEVEL_SQL = """
    SELECT distance_mm, sensor_offset_mm, time, temperature_c, humidity_pct, pressure_hpa
    FROM telemetry
    WHERE tank_id = %s
    ORDER BY time DESC
    LIMIT 1
"""

# The device's newest reading lives on its own row: unassigned sensors have no
# telemetry, and they are exactly the ones being set up and watched.
DEVICE_LATEST_SQL = """
    SELECT id AS device_id, last_distance_mm AS distance_mm, last_reading_at AS time,
           last_temperature_c AS temperature_c, last_humidity_pct AS humidity_pct,
           last_pressure_hpa AS pressure_hpa
    FROM devices
    WHERE id = %s AND last_reading_at IS NOT NULL
"""

app = FastAPI(title="blue-node api")


@app.exception_handler(psycopg.OperationalError)
def on_db_unavailable(request, exc):
    """Turn a dead database into a 503 instead of a 500 traceback."""
    log.warning("Postgres unavailable: %s", exc)
    return JSONResponse(status_code=503, content={"detail": "database unavailable"})


@app.exception_handler(broker.BrokerUnavailable)
def on_broker_unavailable(request, exc):
    """Same for the MQTT broker, which registration and removal depend on."""
    log.warning("MQTT broker unavailable: %s", exc)
    return JSONResponse(status_code=503, content={"detail": "mqtt broker unavailable"})


def fetch_device(cur, device_id: int) -> dict:
    """Read one device or raise 404."""
    cur.execute(f"SELECT {DEVICE_COLUMNS} FROM devices WHERE id = %s", (device_id,))
    row = cur.fetchone()
    if row is None:
        raise HTTPException(status_code=404, detail=f"no device with id {device_id}")
    return row


def fetch_tank(cur, tank_id: int) -> dict:
    """Read one tank or raise 404."""
    cur.execute(f"SELECT {TANK_COLUMNS} FROM tanks WHERE id = %s", (tank_id,))
    row = cur.fetchone()
    if row is None:
        raise HTTPException(status_code=404, detail=f"no tank with id {tank_id}")
    return row


@app.get("/devices", response_model=list[Device])
def list_devices():
    """Every known device, oldest first."""
    with db.connect() as conn:
        with conn.cursor() as cur:
            cur.execute(f"SELECT {DEVICE_COLUMNS} FROM devices ORDER BY id")
            return cur.fetchall()


@app.post("/devices", response_model=DeviceRegistration, status_code=201)
def register_device(device: DeviceCreate, response: Response):
    """Register a node by its MAC during onboarding.

    Idempotent per MAC: a MAC that is already registered answers 200 with the
    existing row instead of 409. Onboarding the same node again - after a
    factory reset, or a pairing that broke off after this call - must hand it
    back its old identity, name, tank and history rather than fail or make a
    duplicate. A new MAC answers 201.

    The broker address goes out in the same response because the app relays it
    to the node over BLE as the very next step; the node publishes nothing
    before it has it, which is what guarantees the row exists first.

    Before anything is written, the node's retained config is cleared: if this
    node was removed earlier, the broker still holds the {"registered": false}
    left for it (see DELETE below), and a freshly onboarded node would wipe
    itself on its very first connect. The broker being unreachable is a 503
    here, not a warning - the node could not connect to it either.
    """
    if not MQTT_PUBLIC_URI:
        raise HTTPException(
            status_code=500, detail="MQTT_PUBLIC_URI is not configured on the api service"
        )

    # node_id is derived from the MAC the same way init.sql generates it.
    broker.publish_retained(broker.config_topic(device.mac_address.replace(":", "")), broker.CLEAR)

    with db.connect() as conn:
        with conn.cursor() as cur:
            # DO NOTHING suppresses RETURNING on a conflict, which is exactly
            # the signal needed here to tell "created" from "already known".
            cur.execute(
                f"""INSERT INTO devices (mac_address) VALUES (%s::macaddr)
                    ON CONFLICT (mac_address) DO NOTHING
                    RETURNING {DEVICE_COLUMNS}""",
                (device.mac_address,),
            )
            row = cur.fetchone()
            if row is None:
                cur.execute(
                    f"SELECT {DEVICE_COLUMNS} FROM devices WHERE mac_address = %s::macaddr",
                    (device.mac_address,),
                )
                row = cur.fetchone()
                response.status_code = 200
            else:
                log.info("Registered device %s (id %s)", row["node_id"], row["id"])

    return DeviceRegistration(**row, broker_uri=MQTT_PUBLIC_URI)


@app.get("/devices/{device_id}", response_model=Device)
def get_device(device_id: int):
    with db.connect() as conn:
        with conn.cursor() as cur:
            return fetch_device(cur, device_id)


@app.patch("/devices/{device_id}", response_model=Device)
def update_device(device_id: int, update: DeviceUpdate):
    """Set the device's name and/or the tank it belongs to.

    Only the fields actually present in the request body are written, so
    clearing a name (null) is distinguishable from leaving it untouched.
    """
    fields = update.model_dump(exclude_unset=True)

    with db.connect() as conn:
        with conn.cursor() as cur:
            # 404 before the UPDATE so an unknown id is reported as such rather
            # than silently affecting zero rows.
            device = fetch_device(cur, device_id)
            if not fields:
                return device

            # Keys come from DeviceUpdate's own field names, never from the
            # request body, so interpolating them into the SQL is safe; the
            # values stay parameterised.
            assignments = ", ".join(f"{name} = %s" for name in fields)
            try:
                cur.execute(
                    f"UPDATE devices SET {assignments} WHERE id = %s RETURNING {DEVICE_COLUMNS}",
                    (*fields.values(), device_id),
                )
            except psycopg.errors.UniqueViolation as exc:
                # devices.tank_id is UNIQUE: one sensor per tank.
                raise HTTPException(
                    status_code=409, detail=f"tank {fields.get('tank_id')} already has a sensor"
                ) from exc
            return cur.fetchone()


@app.delete("/devices/{device_id}", status_code=204)
def delete_device(device_id: int):
    """Remove a device: the node forgets its configuration, the row goes.

    The node is told first, through a retained {"registered": false} on its
    config topic. Retained, because the node may well be offline: the broker
    hands the message over the next time it connects, and the node then
    clears its own retained state, wipes its configuration and goes back to
    pairing. Telling it first means a broker that is down fails the request
    (503) before anything is deleted, rather than leaving a node that keeps
    publishing for a device that no longer exists. (Ingest would drop that
    traffic anyway - an unregistered node_id - but the node would never learn.)

    Only the device row is deleted: measurements belong to the tank, so the
    tank keeps its history and the next sensor carries it on.
    """
    with db.connect() as conn:
        with conn.cursor() as cur:
            device = fetch_device(cur, device_id)
            broker.publish_retained(broker.config_topic(device["node_id"]), broker.UNREGISTERED)
            cur.execute("DELETE FROM devices WHERE id = %s", (device_id,))
    log.info("Removed device %s (id %s)", device["node_id"], device_id)
    return Response(status_code=204)


@app.get("/devices/{device_id}/latest", response_model=Reading)
def device_latest(device_id: int):
    """Newest reading of one device, whether or not it watches a tank.

    Stored on the device row by ingest at most every few seconds, so it can
    lag the sensor slightly.
    """
    with db.connect() as conn:
        with conn.cursor() as cur:
            fetch_device(cur, device_id)

            cur.execute(DEVICE_LATEST_SQL, (device_id,))
            row = cur.fetchone()
            if row is None:
                raise HTTPException(
                    status_code=404, detail=f"device {device_id} has no readings yet"
                )
            return Reading(
                device_id=row["device_id"],
                distance_mm=row["distance_mm"],
                time=row["time"],
                environment=Environment.from_row(row),
            )


@app.post("/tanks", response_model=Tank, status_code=201)
def create_tank(tank: TankCreate):
    """Register a tank. TankCreate has already checked dimensions against shape."""
    with db.connect() as conn:
        with conn.cursor() as cur:
            cur.execute(
                f"""INSERT INTO tanks (name, shape, height_cm, dimensions)
                    VALUES (%s, %s, %s, %s) RETURNING {TANK_COLUMNS}""",
                # Jsonb(): psycopg has no default dumper for a bare dict.
                (tank.name, tank.shape, tank.height_cm, Jsonb(tank.dimensions)),
            )
            return cur.fetchone()


@app.get("/tanks", response_model=list[Tank])
def list_tanks():
    """Every tank, oldest first."""
    with db.connect() as conn:
        with conn.cursor() as cur:
            cur.execute(f"SELECT {TANK_COLUMNS} FROM tanks ORDER BY id")
            return cur.fetchall()


@app.get("/tanks/{tank_id}", response_model=Tank)
def get_tank(tank_id: int):
    with db.connect() as conn:
        with conn.cursor() as cur:
            return fetch_tank(cur, tank_id)


@app.patch("/tanks/{tank_id}", response_model=Tank)
def update_tank(tank_id: int, update: TankUpdate):
    """Change a tank, validating shape and dimensions as a pair.

    A request may carry shape alone, dimensions alone, or both, so the pair is
    only complete once merged with the stored row - which is why TankUpdate
    itself does not validate it. Without this, switching a cylinder to "box"
    while leaving its diameter_cm behind would pass the model and be caught
    only by the CHECK constraint, as a 500.

    exclude_none rather than the exclude_unset used for devices: every tank
    column here is NOT NULL, so there is no "clear this field" to express and
    an explicit null is best read as "leave it alone".
    """
    fields = update.model_dump(exclude_none=True)

    with db.connect() as conn:
        with conn.cursor() as cur:
            # 404 before the UPDATE so an unknown id is reported as such rather
            # than silently affecting zero rows.
            tank = fetch_tank(cur, tank_id)
            if not fields:
                return tank

            shape = fields.get("shape", tank["shape"])
            dimensions = fields.get("dimensions", tank["dimensions"])
            try:
                calculators.validate_dimensions(shape, dimensions)
            except ValidationError as exc:
                raise HTTPException(status_code=422, detail=exc.errors()) from exc

            if "dimensions" in fields:
                fields["dimensions"] = Jsonb(fields["dimensions"])

            # Keys come from TankUpdate's own field names, never from the
            # request body, so interpolating them into the SQL is safe; the
            # values stay parameterised.
            assignments = ", ".join(f"{name} = %s" for name in fields)
            cur.execute(
                f"UPDATE tanks SET {assignments} WHERE id = %s RETURNING {TANK_COLUMNS}",
                (*fields.values(), tank_id),
            )
            return cur.fetchone()


@app.delete("/tanks/{tank_id}", status_code=204)
def delete_tank(tank_id: int):
    """Delete a tank together with its measurement history.

    The history goes with it (telemetry.tank_id ON DELETE CASCADE): it
    describes this tank and nothing else. The sensor assigned to it survives,
    unassigned.
    """
    with db.connect() as conn:
        with conn.cursor() as cur:
            fetch_tank(cur, tank_id)
            cur.execute("DELETE FROM tanks WHERE id = %s", (tank_id,))
    return Response(status_code=204)


@app.get("/tanks/{tank_id}/level", response_model=TankLevel)
def tank_level_now(tank_id: int):
    """How full the tank is, derived from its newest reading.

    The reading comes from the tank's own history, so a tank whose sensor was
    removed still shows its last known level; device_id is the sensor
    assigned to it now, or null.
    """
    with db.connect() as conn:
        with conn.cursor() as cur:
            tank = fetch_tank(cur, tank_id)

            cur.execute("SELECT id FROM devices WHERE tank_id = %s", (tank_id,))
            sensor = cur.fetchone()

            cur.execute(TANK_LEVEL_SQL, (tank_id,))
            row = cur.fetchone()
            if row is None:
                # Two different situations, worth telling apart: nothing is
                # watching this tank, or something is but has not reported yet.
                detail = (
                    f"tank {tank_id} has no readings yet"
                    if sensor
                    else f"tank {tank_id} has no device assigned"
                )
                raise HTTPException(status_code=404, detail=detail)

            if row["distance_mm"] is None:
                raise HTTPException(
                    status_code=404, detail=f"tank {tank_id} has no distance reading yet"
                )

            calculator = calculators.get(
                tank["shape"], float(tank["height_cm"]), tank["dimensions"]
            )
            level = calculator.level(
                distance_mm=row["distance_mm"],
                sensor_offset_mm=row["sensor_offset_mm"],
            )
            return TankLevel(
                tank_id=tank_id,
                device_id=sensor["id"] if sensor else None,
                distance_mm=row["distance_mm"],
                time=row["time"],
                environment=Environment.from_row(row),
                **level,
            )


@app.get("/tanks/{tank_id}/history", response_model=TankHistory)
def tank_history(
    tank_id: int,
    start: Annotated[datetime, Query(alias="from")],
    end: Annotated[datetime, Query(alias="to")],
):
    """The tank's history over [from, to), downsampled for a chart.

    Both times are ISO 8601 with a zone, e.g. 2026-12-06T00:00:00+01:00 (a
    "+" in a query string has to be sent as %2B). The answer holds at most a
    few hundred points; how long each one is - from 30 seconds to a day -
    follows from the length and the age of the period, see history.py.

    422 for a period that makes no sense (no zone, from not before to,
    longer than two years), checked before the database is asked; 404 for
    an unknown tank. A tank that has measured nothing in the period answers
    200 with no points: an empty chart is a real answer, not an error.
    """
    try:
        history.check_period(start, end)
    except history.InvalidPeriod as exc:
        raise HTTPException(status_code=422, detail=str(exc)) from exc

    with db.connect() as conn:
        with conn.cursor() as cur:
            tank = fetch_tank(cur, tank_id)
            return history.read(cur, tank, start, end, now=datetime.now(timezone.utc))
