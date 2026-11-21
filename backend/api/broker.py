"""The api's one use of MQTT: retained config messages to individual nodes.

The api otherwise never talks to the broker - ingest owns the subscriptions.
What it needs is to leave a *retained* message on a node's config topic, so
the node receives it the moment it is (next) connected, whether that is now
or after a week powered off:

  - removing a device publishes {"registered": false}; the node then wipes
    its configuration and goes back to pairing (see node_protocol.h in the
    firmware),
  - registering a device clears that message again, so a node that is
    onboarded anew is not wiped by what was left for its previous life.

Each call opens its own short connection. These are rare, user-initiated
operations, and a fresh connection means no client to keep alive or to
reconnect when the broker restarts.
"""

import json
import logging
import os
import uuid

import paho.mqtt.client as mqtt

log = logging.getLogger("api.broker")

MQTT_HOST = os.getenv("MQTT_HOST", "mosquitto")
MQTT_PORT = int(os.getenv("MQTT_PORT", "1883"))

# The topic root the firmware uses (NODE_PROTOCOL_ROOT_DEFAULT in
# node_protocol.h); ingest subscribes under the same one.
TOPIC_ROOT = "blue-node"

TIMEOUT_S = 5.0

# The config payload that unregisters a node. Fields a node does not find keep
# their defaults, so this is the whole message.
UNREGISTERED = json.dumps({"registered": False}, separators=(",", ":"))

# A zero-length retained publish deletes the retained message for that topic.
CLEAR = b""


class BrokerUnavailable(Exception):
    """The broker could not be reached, or did not acknowledge in time."""


def config_topic(node_id: str) -> str:
    return f"{TOPIC_ROOT}/{node_id}/config"


def publish_retained(topic: str, payload: str | bytes) -> None:
    """Publish a retained QoS 1 message and wait until the broker has it.

    Returns once the broker acknowledged (PUBACK), so a caller may treat the
    message as delivered to every current and future subscriber.

    Raises BrokerUnavailable on any connection error or timeout.
    """
    client = mqtt.Client(
        mqtt.CallbackAPIVersion.VERSION2,
        client_id=f"api-{uuid.uuid4().hex[:12]}",
    )
    client.connect_timeout = TIMEOUT_S
    try:
        client.connect(MQTT_HOST, MQTT_PORT, keepalive=30)
    except (OSError, ValueError) as exc:
        raise BrokerUnavailable(f"broker {MQTT_HOST}:{MQTT_PORT} unreachable: {exc}") from exc

    client.loop_start()
    try:
        info = client.publish(topic, payload, qos=1, retain=True)
        info.wait_for_publish(timeout=TIMEOUT_S)
        if not info.is_published():
            raise BrokerUnavailable(f"broker did not acknowledge {topic} in {TIMEOUT_S:.0f} s")
    except RuntimeError as exc:
        # wait_for_publish raises when the message was refused locally,
        # e.g. the connection dropped before it could be sent.
        raise BrokerUnavailable(f"publishing {topic} failed: {exc}") from exc
    finally:
        client.disconnect()
        client.loop_stop()

    log.info("Retained %s on %s", "clear" if not payload else payload, topic)
