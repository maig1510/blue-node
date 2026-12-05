"""Devices: registration during onboarding, removal, and what a human sets.

A row exists only once the node has been onboarded (POST /devices); the
fields a human owns - name, tank, mounting offset - are set afterwards, and
the newest reading is kept on the row by ingest.
"""

import logging
import os

import psycopg
from fastapi import APIRouter, HTTPException, Response

import broker
import db
from models import (
    Device,
    DeviceCreate,
    DeviceRegistration,
    DeviceUpdate,
    Environment,
    Reading,
)

log = logging.getLogger("api.devices")

router = APIRouter(tags=["devices"])

# The broker address as seen from a node on the WiFi, not from inside the
# compose network: onboarding hands it to the node over BLE. Unset means
# onboarding cannot work at all, which POST /devices reports as such.
MQTT_PUBLIC_URI = os.getenv("MQTT_PUBLIC_URI")

DEVICE_COLUMNS = """
    id, node_id, mac_address::text AS mac_address, name, tank_id,
    sensor_offset_mm, firmware, is_online, created_at, last_seen_at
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


def fetch_device(cur, device_id: int) -> dict:
    """Read one device or raise 404."""
    cur.execute(f"SELECT {DEVICE_COLUMNS} FROM devices WHERE id = %s", (device_id,))
    row = cur.fetchone()
    if row is None:
        raise HTTPException(status_code=404, detail=f"no device with id {device_id}")
    return row


@router.get("/devices", response_model=list[Device])
def list_devices():
    """Every known device, oldest first."""
    with db.connect() as conn:
        with conn.cursor() as cur:
            cur.execute(f"SELECT {DEVICE_COLUMNS} FROM devices ORDER BY id")
            return cur.fetchall()


@router.post("/devices", response_model=DeviceRegistration, status_code=201)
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


@router.get("/devices/{device_id}", response_model=Device)
def get_device(device_id: int):
    with db.connect() as conn:
        with conn.cursor() as cur:
            return fetch_device(cur, device_id)


@router.patch("/devices/{device_id}", response_model=Device)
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


@router.delete("/devices/{device_id}", status_code=204)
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


@router.get("/devices/{device_id}/latest", response_model=Reading)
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
