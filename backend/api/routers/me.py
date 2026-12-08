"""The signed-in account: GET /me."""

from fastapi import APIRouter

import auth
from models import Me

router = APIRouter(tags=["me"])


@router.get("/me", response_model=Me)
def me(session: auth.SessionDep):
    """Who the token belongs to: the app shows the name and offers what the role allows."""
    return Me(id=session.user_id, username=session.username, role=session.role)
