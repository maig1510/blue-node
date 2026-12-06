"""MQTT -> TimescaleDB bridge for blue-node telemetry.

Subscribes to two topics of every node:

  - blue-node/+/telemetry: the reading (distance and environment, see
    telemetry.py) becomes a row of the tank's history in the `telemetry`
    hypertable, if the node is assigned to a tank, and the node's newest
    reading on its `devices` row either way
  - blue-node/+/state, which keeps the `devices` row up to date (online flag,
    firmware version)

Only registered nodes are recorded. A device row is created by onboarding
(POST /devices on the api), never here; messages from any other node_id are
dropped - see devices.py.
"""

import json
import logging
import signal
import time

import paho.mqtt.client as mqtt
import psycopg

import devices
import telemetry
from config import settings

logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(message)s")
log = logging.getLogger("ingest")

# What ingest subscribes to, under the topic root the firmware uses
# (NODE_PROTOCOL_ROOT_DEFAULT in node_protocol.h; the api's broker.TOPIC_ROOT).
# Constants, not settings: they are the contract with the firmware, and
# on_message() below takes every topic apart as exactly root/node_id/category.
TELEMETRY_TOPIC = "blue-node/+/telemetry"
STATE_TOPIC = "blue-node/+/state"

# The history belongs to the tank (see the telemetry comment in init.sql):
# tank_id and the sensor's offset come from the device row as it is at this
# moment, looked up per message, so a PATCH in the app takes effect with the
# very next reading. The environment goes into the same row: it describes the
# tank's surroundings at the moment of this reading.
INSERT_SQL = """
    INSERT INTO telemetry (tank_id, distance_mm, sensor_offset_mm,
                           temperature_c, humidity_pct, pressure_hpa)
    VALUES (%s, %s, %s, %s, %s, %s)
"""


def connect_pg():
    """Connect to Postgres, retrying until it answers.

    depends_on/healthcheck already orders startup, but the database can also go
    away later (a restart, a `down` of just that service); retrying here means
    the container never wedges in a crash loop waiting for it.
    """
    while True:
        try:
            conn = psycopg.connect(settings.pg_dsn, autocommit=True)
            log.info("Connected to TimescaleDB")
            return conn
        except psycopg.OperationalError as exc:
            log.warning("Postgres not ready (%s), retrying in 3s", exc)
            time.sleep(3)


def on_connect(client, userdata, flags, reason_code, properties):
    if reason_code.is_failure:
        log.error("Broker refused connection: %s", reason_code)
        return
    # Subscribing here rather than after connect() so the subscriptions come
    # back on their own after a broker restart. The QoS matches what the
    # firmware publishes at (see the policy table in node_protocol.h): telemetry
    # is fire-and-forget, state is worth a redelivery.
    client.subscribe(TELEMETRY_TOPIC, qos=0)
    client.subscribe(STATE_TOPIC, qos=1)
    log.info("Connected to broker, subscribed to %s and %s",
             TELEMETRY_TOPIC, STATE_TOPIC)


def on_disconnect(client, userdata, flags, reason_code, properties):
    # Our own disconnect on the way out (see main()) is no cause for alarm;
    # anything else is a lost connection, which loop_forever() re-establishes.
    if reason_code.is_failure:
        log.warning("Disconnected from broker: %s", reason_code)
    else:
        log.info("Disconnected from broker")


def handle_telemetry(conn, node_id, payload):
    reading = telemetry.parse(payload)

    device = devices.resolve(conn, node_id)
    if device is None:
        devices.note_unknown(node_id, "telemetry")
        return

    device_id, tank_id, sensor_offset_mm = device
    # A node without a tank has no history, only its newest reading below.
    if tank_id is not None:
        with conn.cursor() as cur:
            cur.execute(
                INSERT_SQL,
                (
                    tank_id,
                    reading.distance_mm,
                    sensor_offset_mm,
                    reading.temperature_c,
                    reading.humidity_pct,
                    reading.pressure_hpa,
                ),
            )
    devices.record_reading(conn, device_id, reading)
    log.debug("%s %s tank=%s", node_id, reading, tank_id)


def handle_state(conn, node_id, payload):
    # State messages are retained, so the broker replays the last one of every
    # node when this service connects - which is how is_online rebuilds itself
    # after an ingest restart. A node that died while ingest was down comes back
    # as a retained "online"; last_seen_at, not is_online, is the honest
    # freshness signal.
    devices.apply_state(
        conn,
        node_id,
        payload.get("status", ""),
        payload.get("fw"),
    )


def on_message(client, userdata, msg):
    # A bad payload must not take down the network thread, so nothing in here
    # is allowed to raise.
    try:
        # blue-node/<NODE_ID>/<category>
        _, node_id, category = msg.topic.split("/")
        payload = json.loads(msg.payload)

        if category == "telemetry":
            handle_telemetry(userdata["conn"], node_id, payload)
        elif category == "state":
            handle_state(userdata["conn"], node_id, payload)
        else:
            log.debug("Ignoring message on %s", msg.topic)
    except psycopg.Error as exc:
        log.error("Query failed (%s), reconnecting to Postgres", exc)
        # The ids behind the throttling state were handed out by the database
        # we just lost; a replacement database would not agree with them.
        devices.clear_cache()
        userdata["conn"] = connect_pg()
    except Exception as exc:
        log.error("Dropping message on %s: %s", msg.topic, exc)


def exit_on_sigterm(signum, frame):
    """Turn SIGTERM into a normal exit, as Ctrl-C already is.

    `podman stop` / `docker stop` send SIGTERM, and Python running as a
    container's PID 1 ignores it unless it has a handler: the kernel applies
    no default action to PID 1. Without this, every stop waits out its
    timeout (10 s) and ends in SIGKILL. Raising here unwinds main() through
    its finally, wherever it is - waiting for Postgres or in the MQTT loop.
    """
    log.info("SIGTERM received, stopping")
    raise SystemExit(0)


def main():
    signal.signal(signal.SIGTERM, exit_on_sigterm)

    userdata = {"conn": connect_pg()}

    client = mqtt.Client(mqtt.CallbackAPIVersion.VERSION2, userdata=userdata)
    client.on_connect = on_connect
    client.on_disconnect = on_disconnect
    client.on_message = on_message

    client.connect(settings.mqtt_host, settings.mqtt_port, keepalive=60)
    try:
        # loop_forever() handles reconnects itself, so there is no retry loop
        # here; it returns only through an exception (SIGTERM, Ctrl-C).
        client.loop_forever()
    finally:
        # A clean DISCONNECT, so the broker drops the session at once instead
        # of waiting out the keepalive.
        client.disconnect()
        userdata["conn"].close()
        log.info("Stopped")


if __name__ == "__main__":
    main()
