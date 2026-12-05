"""Tanks: the physical tanks, their current level and their history.

Measurements belong to tanks, not devices (see telemetry in init.sql): a
tank's level comes from its own history, and it outlives any one sensor.
"""

from datetime import datetime, timezone
from typing import Annotated

from fastapi import APIRouter, HTTPException, Query, Response
from psycopg.types.json import Jsonb
from pydantic import ValidationError

import calculators
import db
import history
from models import Environment, Tank, TankCreate, TankHistory, TankLevel, TankUpdate

router = APIRouter(tags=["tanks"])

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


def fetch_tank(cur, tank_id: int) -> dict:
    """Read one tank or raise 404."""
    cur.execute(f"SELECT {TANK_COLUMNS} FROM tanks WHERE id = %s", (tank_id,))
    row = cur.fetchone()
    if row is None:
        raise HTTPException(status_code=404, detail=f"no tank with id {tank_id}")
    return row


@router.post("/tanks", response_model=Tank, status_code=201)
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


@router.get("/tanks", response_model=list[Tank])
def list_tanks():
    """Every tank, oldest first."""
    with db.connect() as conn:
        with conn.cursor() as cur:
            cur.execute(f"SELECT {TANK_COLUMNS} FROM tanks ORDER BY id")
            return cur.fetchall()


@router.get("/tanks/{tank_id}", response_model=Tank)
def get_tank(tank_id: int):
    with db.connect() as conn:
        with conn.cursor() as cur:
            return fetch_tank(cur, tank_id)


@router.patch("/tanks/{tank_id}", response_model=Tank)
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


@router.delete("/tanks/{tank_id}", status_code=204)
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


@router.get("/tanks/{tank_id}/level", response_model=TankLevel)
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


@router.get("/tanks/{tank_id}/history", response_model=TankHistory)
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
