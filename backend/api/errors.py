"""Errors the app has to tell apart, not only show.

FastAPI answers an HTTPException with {"detail": text}. The app logs that
text but shows its own, translated wording, so where it has to react
differently - a wrong password, a disabled account, too many attempts - the
answer also carries a stable code:

    {"detail": "wrong username or password", "code": "invalid_credentials"}

The code is the contract; the detail is for logs and people reading the API
directly, and may change.
"""

from fastapi import HTTPException


class ApiError(HTTPException):
    def __init__(
        self,
        status_code: int,
        code: str,
        detail: str,
        headers: dict[str, str] | None = None,
    ):
        super().__init__(status_code=status_code, detail=detail, headers=headers)
        self.code = code
