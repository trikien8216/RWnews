from __future__ import annotations

import re
from typing import Annotated
from uuid import UUID

from fastapi import Depends, Header, HTTPException, Query
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.security import verify_token
from app.database import get_db

UUID_PATTERN = re.compile(
    r"^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$",
    re.I,
)

bearer_scheme = HTTPBearer(auto_error=False)


def validate_uuid(event_id: str) -> UUID:
    if not UUID_PATTERN.match(event_id):
        raise HTTPException(status_code=422, detail="Invalid UUID format")
    return UUID(event_id)


def pagination_params(
    page: int = Query(1, ge=1),
    page_size: int = Query(20, ge=1, le=50),
) -> tuple[int, int]:
    return page, page_size


async def get_session(db: AsyncSession = Depends(get_db)) -> AsyncSession:
    return db


async def require_admin(
    credentials: Annotated[HTTPAuthorizationCredentials | None, Depends(bearer_scheme)],
) -> str:
    if credentials is None or credentials.scheme.lower() != "bearer":
        raise HTTPException(
            status_code=401,
            detail={"error": {"code": "UNAUTHORIZED", "message": "Missing bearer token"}},
        )
    subject = verify_token(credentials.credentials)
    if not subject:
        raise HTTPException(
            status_code=401,
            detail={"error": {"code": "INVALID_TOKEN", "message": "Invalid or expired token"}},
        )
    return subject
