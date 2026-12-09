"""Accounts: passwords, access tokens, failed sign-ins, and who is asking.

Passwords are stored as argon2id hashes (argon2-cffi's defaults, the
low-memory profile of RFC 9106); a hash made with older parameters is
replaced at the next successful sign-in.

A sign-in hands out an access token: "bn_" and 32 random bytes in base64url.
It does not expire - a phone stays signed in until it signs out or the token
is revoked - so it is as good as the password for as long as it exists, and
the database keeps only its SHA-256. A stolen database therefore holds no
usable token, and a fast hash is enough here because the token, unlike a
password, has 256 bits of randomness to guess.

Requests carry the token as `Authorization: Bearer <token>` (RFC 6750).
"""

import hashlib
import logging
import re
import secrets
import threading
import time
from collections import deque
from dataclasses import dataclass
from typing import Annotated

from argon2 import PasswordHasher
from argon2.exceptions import InvalidHashError, VerificationError
from fastapi import Depends
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer

import db
from errors import ApiError

log = logging.getLogger("api.auth")

# ---- passwords ---------------------------------------------------------------

_hasher = PasswordHasher()

# Checked against when the username does not exist, so that a sign-in takes
# as long for an unknown name as for a wrong password and the timing does
# not tell which names exist.
_DUMMY_HASH = _hasher.hash(secrets.token_urlsafe(32))


# What a new password has to be, after NIST SP 800-63B: long enough, and
# nothing else - no required character classes, which mostly produce
# "Password1!". The upper bound only keeps absurd input from the hasher.
MIN_PASSWORD_LENGTH = 8
MAX_PASSWORD_LENGTH = 1024

# A username is one word people can type on a phone: letters (any script),
# digits, ".", "_" and "-". No spaces, so it cannot look like two names.
_USERNAME = re.compile(r"[\w.-]{1,64}")


def password_problem(password: str) -> str | None:
    """Why password cannot be set, or None if it can."""
    if len(password) < MIN_PASSWORD_LENGTH:
        return f"the password must have at least {MIN_PASSWORD_LENGTH} characters"
    if len(password) > MAX_PASSWORD_LENGTH:
        return f"the password must have at most {MAX_PASSWORD_LENGTH} characters"
    return None


def username_problem(username: str) -> str | None:
    """Why username cannot be used, or None if it can."""
    if not _USERNAME.fullmatch(username):
        return "a username is 1 to 64 letters, digits, '.', '_' or '-'"
    return None


def hash_password(password: str) -> str:
    return _hasher.hash(password)


def verify_password(password_hash: str | None, password: str) -> bool:
    """Whether password matches; None (no such user) never does."""
    try:
        _hasher.verify(password_hash or _DUMMY_HASH, password)
    except (VerificationError, InvalidHashError):
        return False
    return password_hash is not None


def needs_rehash(password_hash: str) -> bool:
    return _hasher.check_needs_rehash(password_hash)


# ---- tokens --------------------------------------------------------------

TOKEN_PREFIX = "bn_"


def new_token() -> str:
    # The prefix makes a leaked token recognisable for what it is, to a
    # person and to secret scanners.
    return TOKEN_PREFIX + secrets.token_urlsafe(32)


def token_digest(token: str) -> bytes:
    return hashlib.sha256(token.encode()).digest()


# ---- failed sign-ins -----------------------------------------------------


class LoginThrottle:
    """Too many failed sign-ins in a row, by username or by address.

    Per username, so that guessing one account's password from many
    addresses stops; per address, so that one address cannot try many
    accounts. Only failures count, and a successful sign-in forgets the
    username's: a person who mistypes now and then is never locked out.

    Kept in this process's memory: one uvicorn worker serves the api, and a
    restart forgetting the count costs an attacker a restart of the server.
    Behind rootless podman's port forwarding without Caddy every client has
    the same address, so the per-address limit is generous enough to be
    shared by a household.
    """

    def __init__(
        self,
        window_s: float = 15 * 60,
        max_per_username: int = 10,
        max_per_address: int = 30,
        clock=time.monotonic,
    ):
        self.window_s = window_s
        self.limits = {"username": max_per_username, "address": max_per_address}
        self.clock = clock
        self._failures: dict[tuple[str, str], deque[float]] = {}
        self._lock = threading.Lock()

    def _keys(self, username: str, address: str):
        return (("username", username.lower()), ("address", address))

    def _recent(self, key, now: float) -> deque[float]:
        failures = self._failures.get(key)
        if failures is None:
            return deque()
        while failures and failures[0] <= now - self.window_s:
            failures.popleft()
        if not failures:
            del self._failures[key]
        return failures

    def retry_after(self, username: str, address: str) -> int:
        """Seconds until another attempt may be made; 0 if it may now."""
        with self._lock:
            now = self.clock()
            wait = 0.0
            for key in self._keys(username, address):
                failures = self._recent(key, now)
                if len(failures) >= self.limits[key[0]]:
                    # The oldest failure that still counts leaves the window
                    # first, and with it the limit is no longer reached.
                    wait = max(wait, failures[-self.limits[key[0]]] + self.window_s - now)
            return int(wait) + 1 if wait > 0 else 0

    def failed(self, username: str, address: str) -> None:
        with self._lock:
            now = self.clock()
            for key in self._keys(username, address):
                self._recent(key, now)
                self._failures.setdefault(key, deque()).append(now)
                # Never more than the limit is needed to answer retry_after.
                while len(self._failures[key]) > self.limits[key[0]]:
                    self._failures[key].popleft()

    def succeeded(self, username: str) -> None:
        with self._lock:
            self._failures.pop(("username", username.lower()), None)


throttle = LoginThrottle()


# ---- who is asking ---------------------------------------------------------

# last_used_at is shown in the list of signed-in devices, where "a few
# minutes ago" is as good as to the second; writing it on every request would
# turn every read into a write.
LAST_USED_RESOLUTION = "5 minutes"

# auto_error=False: without a token FastAPI would answer 403, where RFC 6750
# asks for 401 and a WWW-Authenticate challenge.
_bearer = HTTPBearer(auto_error=False, description="An access token from POST /auth/login.")


@dataclass(frozen=True)
class Session:
    """The signed-in user behind a request, and the token it came with."""

    token_id: int
    user_id: int
    username: str
    role: str


def _unauthorized(detail: str, invalid: bool) -> ApiError:
    challenge = 'Bearer realm="blue-node"'
    if invalid:
        challenge += ', error="invalid_token"'
    return ApiError(401, "invalid_token" if invalid else "sign_in_required", detail,
                    headers={"WWW-Authenticate": challenge})


def current_session(
    conn: db.ConnDep,
    credentials: Annotated[HTTPAuthorizationCredentials | None, Depends(_bearer)],
) -> Session:
    if credentials is None:
        raise _unauthorized("sign-in required", invalid=False)

    with conn.cursor() as cur:
        cur.execute(
            """
            SELECT t.id AS token_id, u.id AS user_id, u.username, u.role, u.disabled
            FROM api_tokens t JOIN users u ON u.id = t.user_id
            WHERE t.token_hash = %s
            """,
            (token_digest(credentials.credentials),),
        )
        row = cur.fetchone()
        # Disabling an account revokes its tokens; checking here as well
        # keeps a token from outliving that by a race.
        if row is None or row["disabled"]:
            raise _unauthorized("the access token is invalid or was revoked", invalid=True)

        cur.execute(
            f"""
            UPDATE api_tokens SET last_used_at = now()
            WHERE id = %s
              AND (last_used_at IS NULL OR last_used_at < now() - INTERVAL '{LAST_USED_RESOLUTION}')
            """,
            (row["token_id"],),
        )

    return Session(row["token_id"], row["user_id"], row["username"], row["role"])


SessionDep = Annotated[Session, Depends(current_session)]
