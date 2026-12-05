"""GET /healthz: is the server up, and which one is it.

Answered without touching the database or the broker, so it stays fast and
says only that this process is alive - what a container healthcheck and an
uptime monitor need. It is also the app's first request to a server address
it has just been given: a blue-node server answers with its version and API
level, anything else does not.
"""

from fastapi import APIRouter

from config import settings
from models import Health

router = APIRouter(tags=["health"])

# The API's compatibility level. Raise it only for a change that would break
# an app built for the previous level - a field removed or renamed, a meaning
# changed, an endpoint gone - never for something added. The app compares it
# with the level it was built for and can then say "update the app" or
# "update the server" instead of failing somewhere in the middle.
API_LEVEL = 1


@router.get("/healthz", response_model=Health)
def healthz():
    return Health(version=settings.blue_node_version, api=API_LEVEL)
