"""The api's settings, read from the environment once, when it starts.

Everything that differs from one installation to another comes from here, and
nothing that guards access has a built-in default: PG_DSN has to be set, and
without it the api refuses to start rather than try a well-known address and
password. What does have a default fits the compose stack (service names and
standard ports) or assumes nothing about where it runs (UTC).

pydantic-settings matches each field to the environment variable of the same
name, ignoring case (pg_dsn <- PG_DSN), and checks its type and validators.
A port that is not a number or a time zone that does not exist stops the
start with a message naming the variable, instead of failing the first
request that needs it.
"""

from zoneinfo import ZoneInfo, ZoneInfoNotFoundError

from pydantic import field_validator
from pydantic_settings import BaseSettings


class Settings(BaseSettings):
    # postgresql://user@host:port/database. libpq takes the password from its
    # own PGPASSWORD, which is how compose passes it; one written into the
    # address instead (user:password@) has to be URL-encoded.
    pg_dsn: str

    # The broker as the api itself reaches it, for the retained config it
    # leaves for nodes on registration and removal (see broker.py).
    mqtt_host: str = "mosquitto"
    mqtt_port: int = 1883

    # The broker as a node on the WiFi reaches it, not the compose service
    # name: onboarding hands it to the node over BLE. Unset means onboarding
    # cannot work at all, which POST /devices reports as such.
    mqtt_public_uri: str | None = None

    # Where the tanks are: the history's daily points run from local midnight
    # to local midnight (see history.py). compose requires it in .env, since
    # a wrong zone does not fail but quietly shifts every day.
    history_timezone: str = "UTC"

    # The release this image was built from, set at build time (Dockerfile,
    # ARG BLUE_NODE_VERSION); "dev" for a local build. Shown by GET /healthz.
    blue_node_version: str = "dev"

    @field_validator("history_timezone")
    @classmethod
    def known_timezone(cls, value: str) -> str:
        # Postgres would only reject an unknown zone in the first history
        # query; the IANA names it accepts are the ones zoneinfo knows.
        try:
            ZoneInfo(value)
        except (ZoneInfoNotFoundError, ValueError) as exc:
            raise ValueError(f"unknown time zone {value!r}, expected e.g. Europe/Bratislava") from exc
        return value


settings = Settings()
