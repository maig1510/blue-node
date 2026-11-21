"""The `devices` table as the ingest side sees it.

No auto-provisioning: a device row is created only by onboarding (the app
registers the node's MAC through POST /devices before the node learns its
broker address). Anything published under a node_id without a row - a node
that skipped onboarding, a stale simulator, a retained message left over from
an older schema - is dropped here, and logged once per UNKNOWN_LOG_INTERVAL_S
so a node publishing every second cannot flood the log.

There is no node_id -> devices.id cache: every message looks its device up
afresh (see resolve()), so there is nothing to go stale when a device is
reassigned to another tank, its offset changes, or it is removed.

Every function takes the connection as an argument rather than holding one:
main.py owns the connection and replaces it when Postgres goes away.
"""

import logging
import os
import time

from telemetry import Reading

log = logging.getLogger("ingest.devices")

# How often a device's own row may be written from telemetry (newest reading
# and last_seen_at). Telemetry arrives once a second, and an UPDATE per
# message would be almost entirely write amplification; the app polls the
# device's reading every 3 s, so a few seconds of lag cost nothing.
DEVICE_UPDATE_INTERVAL_S = float(os.getenv("DEVICE_UPDATE_INTERVAL_S", "5"))

# How often a message from the same unregistered node may be logged.
UNKNOWN_LOG_INTERVAL_S = float(os.getenv("UNKNOWN_LOG_INTERVAL_S", "60"))

RESOLVE_SQL = "SELECT id, tank_id, sensor_offset_mm FROM devices WHERE node_id = %s"

# The environment is written even when it is NULL: the newest reading came
# without one, so the device must stop showing an older one as current.
READING_SQL = """
    UPDATE devices SET
        last_distance_mm   = %s,
        last_temperature_c = %s,
        last_humidity_pct  = %s,
        last_pressure_hpa  = %s,
        last_reading_at    = now(),
        last_seen_at       = now()
    WHERE id = %s
"""

# UPDATE, never INSERT: a state message must not bring an unregistered node
# into existence. COALESCE so a payload without fw (the broker-published
# offline LWT, or an older firmware) never blanks out what an earlier message
# already established. The MAC is not written here at all - registration put
# it there, and node_id is derived from it.
STATE_SQL = """
    UPDATE devices SET
        firmware     = COALESCE(%s, firmware),
        is_online    = %s,
        last_seen_at = now()
    WHERE node_id = %s
    RETURNING id
"""

# devices.id -> monotonic timestamp of the last write to that device's row.
_touched: dict[int, float] = {}

# node_id -> monotonic timestamp of the last "unknown node" log line.
_unknown_logged: dict[str, float] = {}


def clear_cache():
    """Forget the throttling state. Call after reconnecting to Postgres.

    A replacement database (a `down -v` re-runs init.sql and restarts the
    identity column) would hand out the same ids for different devices.
    """
    _touched.clear()
    _unknown_logged.clear()


def note_unknown(node_id: str, category: str):
    """Log that a message from an unregistered node was dropped, rate-limited."""
    now = time.monotonic()
    last = _unknown_logged.get(node_id)
    if last is not None and now - last < UNKNOWN_LOG_INTERVAL_S:
        return
    _unknown_logged[node_id] = now
    log.warning("Dropping %s from unregistered node %s (not onboarded)", category, node_id)


def resolve(conn, node_id: str) -> tuple[int, int | None, int] | None:
    """Look a node up: (devices.id, tank_id, sensor_offset_mm), or None.

    None means the node is not registered; the caller drops the message.
    """
    with conn.cursor() as cur:
        cur.execute(RESOLVE_SQL, (node_id,))
        return cur.fetchone()


def record_reading(conn, device_id: int, reading: Reading):
    """Store the newest reading on the device row (and bump last_seen_at).

    At most once per DEVICE_UPDATE_INTERVAL_S per device; the readings in
    between only reach the tank history, if the node has a tank.
    """
    now = time.monotonic()
    last = _touched.get(device_id)
    if last is not None and now - last < DEVICE_UPDATE_INTERVAL_S:
        return

    with conn.cursor() as cur:
        cur.execute(
            READING_SQL,
            (
                reading.distance_mm,
                reading.temperature_c,
                reading.humidity_pct,
                reading.pressure_hpa,
                device_id,
            ),
        )
    _touched[device_id] = now


def apply_state(conn, node_id: str, status: str, firmware: str | None) -> int | None:
    """Record a state message of a registered node.

    `status` is the payload's "status" field; anything other than "online"
    counts as offline, which covers the broker-published Last Will.

    Returns devices.id, or None when the node is not registered (the message
    is then dropped).
    """
    is_online = status == "online"

    with conn.cursor() as cur:
        cur.execute(STATE_SQL, (firmware, is_online, node_id))
        row = cur.fetchone()

    if row is None:
        note_unknown(node_id, "state")
        return None

    (device_id,) = row
    # No _touched bookkeeping here: this wrote last_seen_at but not the newest
    # reading, so the next telemetry message should still record its reading.
    log.info("Device %s (id %s) is %s", node_id, device_id, status)
    return device_id
