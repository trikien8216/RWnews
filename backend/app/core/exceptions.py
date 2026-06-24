from __future__ import annotations

from fastapi import HTTPException, Request
from fastapi.responses import JSONResponse


class AppException(HTTPException):
    def __init__(self, status_code: int, code: str, message: str):
        super().__init__(status_code=status_code, detail=message)
        self.code = code
        self.message = message


class EventNotFoundError(AppException):
    def __init__(self, event_id: str):
        super().__init__(
            404,
            "EVENT_NOT_FOUND",
            f"Event with id '{event_id}' not found",
        )


class SearchQueryTooShortError(AppException):
    def __init__(self):
        super().__init__(400, "SEARCH_QUERY_TOO_SHORT", "Search query must be at least 2 characters")


class InvalidCategoryError(AppException):
    def __init__(self, slug: str):
        super().__init__(400, "INVALID_CATEGORY", f"Invalid category slug: {slug}")


class InvalidPeriodError(AppException):
    def __init__(self, period: str):
        super().__init__(400, "INVALID_PERIOD", f"Invalid period: {period}")


async def app_exception_handler(request: Request, exc: AppException) -> JSONResponse:
    return JSONResponse(
        status_code=exc.status_code,
        content={
            "error": {
                "code": exc.code,
                "message": exc.message,
                "detail": None,
            }
        },
    )
