from __future__ import annotations

from starlette.middleware.base import BaseHTTPMiddleware
from starlette.requests import Request
from starlette.responses import RedirectResponse, Response

from app.config import get_settings


class HTTPSRedirectMiddleware(BaseHTTPMiddleware):
    """Redirect HTTP → HTTPS trên production (behind Nginx: X-Forwarded-Proto)."""

    async def dispatch(self, request: Request, call_next) -> Response:
        settings = get_settings()
        if settings.ENVIRONMENT != "production":
            return await call_next(request)

        forwarded_proto = request.headers.get("x-forwarded-proto", request.url.scheme)
        if forwarded_proto == "https":
            return await call_next(request)

        url = request.url.replace(scheme="https")
        return RedirectResponse(url=str(url), status_code=301)
