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
failed write as a success would be actively misleading. Where the app has to
react to an error rather than show it, the answer also carries a code (see
errors.py).

The endpoints live in routers/, one module per resource; this module builds
the app, mounts them and owns what applies to all of them.

Known gap: accounts and access tokens exist (auth.py, routers/auth.py), but
no endpoint requires one yet - that comes once the app signs in. Until then
the writes are as open as the reads. Acceptable for a LAN development setup,
not beyond it.
"""

import logging

import psycopg
from fastapi import FastAPI
from fastapi.responses import JSONResponse

import broker
from config import settings
from errors import ApiError
from routers import auth, devices, health, me, tanks

logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(message)s")
log = logging.getLogger("api")

app = FastAPI(title="blue-node api", version=settings.blue_node_version)
app.include_router(health.router)
app.include_router(auth.router)
app.include_router(me.router)
app.include_router(devices.router)
app.include_router(tanks.router)

log.info("blue-node api %s, API level %d", settings.blue_node_version, health.API_LEVEL)


@app.exception_handler(ApiError)
def on_api_error(request, exc: ApiError):
    """An HTTPException with a code the app can act on, see errors.py."""
    return JSONResponse(
        status_code=exc.status_code,
        content={"detail": exc.detail, "code": exc.code},
        headers=exc.headers,
    )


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
