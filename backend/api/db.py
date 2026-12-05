"""Postgres access for the API.

One connection per request rather than a pool: the traffic is one poll every
couple of seconds, and this way a TimescaleDB restart cannot leave the API
wedged on a dead socket.

Endpoints do not open that connection themselves: they declare a ConnDep
parameter and FastAPI hands them the request's connection. Everything one
request does then shares one connection and one transaction, and the commit or
rollback happens in exactly one place - get_conn() below.
"""

import os
from collections.abc import Iterator
from typing import Annotated

import psycopg
from fastapi import Depends
from psycopg.rows import dict_row

PG_DSN = os.getenv("PG_DSN", "postgresql://blue:blue@timescaledb:5432/bluenode")


def connect():
    """Open a connection as a context manager. Raises psycopg.OperationalError."""
    return psycopg.connect(PG_DSN, connect_timeout=5, row_factory=dict_row)


def get_conn() -> Iterator[psycopg.Connection]:
    """The request's connection, as a FastAPI dependency.

    psycopg's connection context commits on a clean exit and rolls back on an
    exception. FastAPI throws whatever the endpoint raises - an HTTPException
    too - back in at the yield, so a 404 or 409 halfway through writes
    nothing. It also runs the code after the yield before it sends the
    response, so a commit that fails still turns into an error, not into a
    2xx for a write that never happened.

    Tests replace this function through app.dependency_overrides.
    """
    with connect() as conn:
        yield conn


ConnDep = Annotated[psycopg.Connection, Depends(get_conn)]
