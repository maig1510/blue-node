"""Signing in and out: POST /auth/login and POST /auth/logout.

Accounts are made on the server (blue-node-admin); there is no sign-up.
"""

import logging

from fastapi import APIRouter, Request, Response

import auth
import db
from errors import ApiError
from models import AccessToken, LoginRequest

log = logging.getLogger("api.auth")

router = APIRouter(tags=["auth"])


@router.post("/auth/login", response_model=AccessToken)
def login(body: LoginRequest, request: Request, response: Response, conn: db.ConnDep):
    """Exchange a username and password for an access token.

    A wrong username and a wrong password get the same answer, 400
    invalid_credentials - the error an OAuth token endpoint gives for bad
    credentials (RFC 6749 invalid_grant). 401 stays what it means everywhere
    else: the request's token is missing or no longer valid. A disabled
    account is told so (403 account_disabled), but only once the password
    was right, so the answer reveals nothing to someone guessing.
    """
    address = request.client.host if request.client else "unknown"

    wait = auth.throttle.retry_after(body.username, address)
    if wait:
        raise ApiError(429, "rate_limited", "too many failed sign-ins, try again later",
                       headers={"Retry-After": str(wait)})

    with conn.cursor() as cur:
        cur.execute(
            "SELECT id, username, password_hash, disabled FROM users WHERE lower(username) = lower(%s)",
            (body.username,),
        )
        user = cur.fetchone()

        if not auth.verify_password(user["password_hash"] if user else None, body.password):
            auth.throttle.failed(body.username, address)
            log.warning("failed sign-in as %r from %s", body.username, address)
            raise ApiError(400, "invalid_credentials", "wrong username or password")
        auth.throttle.succeeded(body.username)

        if user["disabled"]:
            raise ApiError(403, "account_disabled", "this account is disabled")

        if auth.needs_rehash(user["password_hash"]):
            cur.execute("UPDATE users SET password_hash = %s WHERE id = %s",
                        (auth.hash_password(body.password), user["id"]))

        token = auth.new_token()
        # Signing in is the token's first use.
        cur.execute(
            "INSERT INTO api_tokens (user_id, name, token_hash, last_used_at) VALUES (%s, %s, %s, now())",
            (user["id"], body.client_name, auth.token_digest(token)),
        )

    log.info("%s signed in on %r from %s", user["username"], body.client_name, address)
    # RFC 6749, section 5.1: a response carrying a token must not be cached.
    response.headers["Cache-Control"] = "no-store"
    return AccessToken(access_token=token)


@router.post("/auth/logout", status_code=204)
def logout(session: auth.SessionDep, conn: db.ConnDep):
    """Revoke the token this request came with; the account's others stay."""
    with conn.cursor() as cur:
        cur.execute("DELETE FROM api_tokens WHERE id = %s", (session.token_id,))
    log.info("%s signed out", session.username)
    return Response(status_code=204)
