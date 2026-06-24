from __future__ import annotations

from datetime import datetime
from uuid import UUID

from pydantic import BaseModel, Field

from app.schemas.common import CategorySchema, PaginationSchema


class EventSummarySchema(BaseModel):
    id: UUID
    title: str
    summary: str | None = None
    category: CategorySchema | None = None
    importance_score: float
    article_count: int
    sources: list[str] = []
    thumbnail_url: str | None = None
    first_seen_at: datetime | None = None
    last_updated_at: datetime | None = None

    model_config = {"from_attributes": True}


class EventFeedResponse(BaseModel):
    data: list[EventSummarySchema]
    pagination: PaginationSchema


class SourceBreakdownSchema(BaseModel):
    name: str
    article_count: int


class ArticleSchema(BaseModel):
    id: UUID
    title: str
    summary: str | None = None
    source: dict
    url: str
    thumbnail_url: str | None = None
    published_at: datetime

    model_config = {"from_attributes": True}


class RelatedEventSchema(BaseModel):
    id: UUID
    title: str
    article_count: int


class EventDetailSchema(BaseModel):
    id: UUID
    title: str
    summary: str | None = None
    category: CategorySchema | None = None
    importance_score: float
    article_count: int
    first_seen_at: datetime | None = None
    last_updated_at: datetime | None = None
    articles: list[ArticleSchema] = []
    sources: list[SourceBreakdownSchema] = []
    related_events: list[RelatedEventSchema] = []


class TimelineArticleSchema(BaseModel):
    id: UUID
    title: str
    source: str
    url: str


class TimelineEntrySchema(BaseModel):
    id: UUID
    label: str
    occurred_at: datetime
    article: TimelineArticleSchema | None = None


class TimelineResponse(BaseModel):
    event_id: UUID
    entries: list[TimelineEntrySchema]


class SearchResultSchema(BaseModel):
    id: UUID
    title: str
    article_count: int
    last_updated_at: datetime | None = None


class SearchResponse(BaseModel):
    query: str
    type: str = "events"
    data: list[SearchResultSchema]
    pagination: PaginationSchema
