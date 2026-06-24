from __future__ import annotations

from pydantic import BaseModel, Field


class CategorySchema(BaseModel):
    id: int | None = None
    slug: str
    name: str
    icon: str | None = None

    model_config = {"from_attributes": True}


class PaginationSchema(BaseModel):
    page: int
    page_size: int
    total: int


class ErrorDetail(BaseModel):
    code: str
    message: str
    detail: str | None = None


class ErrorResponse(BaseModel):
    error: ErrorDetail
