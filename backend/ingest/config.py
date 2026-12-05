"""Ingest's settings, read from the environment once, when it starts.

The same arrangement as the api's config.py: nothing that guards access has a
built-in default - PG_DSN has to be set and ingest refuses to start without
it - and what does have a default fits the compose stack.

pydantic-settings matches each field to the environment variable of the same
name, ignoring case (pg_dsn <- PG_DSN), and checks its type and limits, so a
bad value stops the start with a message naming the variable.

The MQTT topics are deliberately not settings: they are the contract with the
firmware, see main.py.
"""

from pydantic import Field
from pydantic_settings import BaseSettings


class Settings(BaseSettings):
    # postgresql://user@host:port/database, the password in libpq's own
    # PGPASSWORD - see the api's config.py.
    pg_dsn: str

    mqtt_host: str = "mosquitto"
    mqtt_port: int = 1883

    # How often a device's own row may be written from telemetry (newest
    # reading and last_seen_at). Telemetry arrives once a second, and an
    # UPDATE per message would be almost entirely write amplification; the
    # app polls the device's reading every 3 s, so a few seconds of lag cost
    # nothing. See devices.record_reading().
    device_update_interval_s: float = Field(default=5.0, gt=0)

    # How often a message from the same unregistered node may be logged.
    unknown_log_interval_s: float = Field(default=60.0, gt=0)


settings = Settings()
