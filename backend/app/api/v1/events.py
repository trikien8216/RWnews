from __future__ import annotations

from uuid import UUID

from fastapi import APIRouter, Depends, Query
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import get_session, pagination_params, validate_uuid
from app.schemas.common import PaginationSchema
from app.schemas.event import EventDetailSchema, EventFeedResponse, TimelineResponse
from app.services.cache_service import CacheService, TTL_EVENT, TTL_FEED
from app.services.event_service import EventService

router = APIRouter(prefix="/events", tags=["events"])
event_service = EventService()
cache = CacheService()


@router.get("", response_model=EventFeedResponse)
async def get_events(
    category: str | None = None,
    period: str = Query("today"),
    pagination: tuple[int, int] = Depends(pagination_params),
    db: AsyncSession = Depends(get_session),
):
    page, page_size = pagination
    cache_key = cache.feed_key(category, period, page)
    cached = await cache.get(cache_key)
    if cached:
        return EventFeedResponse(**cached)

    data, total = await event_service.get_feed(db, category, period, page, page_size)
    response = EventFeedResponse(
        data=data,
        pagination=PaginationSchema(page=page, page_size=page_size, total=total),
    )
    await cache.set(cache_key, response.model_dump(mode="json"), TTL_FEED)
    return response


@router.get("/{event_id}", response_model=EventDetailSchema)
async def get_event_detail(
    event_id: str,
    db: AsyncSession = Depends(get_session),
):
    uid = validate_uuid(event_id)
    cache_key = cache.event_key(str(uid))
    cached = await cache.get(cache_key)
    if cached:
        return EventDetailSchema(**cached)

    detail = await event_service.get_by_id(db, uid)
    await cache.set(cache_key, detail.model_dump(mode="json"), TTL_EVENT)
    return detail


@router.get("/{event_id}/timeline", response_model=TimelineResponse)
async def get_event_timeline(
    event_id: str,
    db: AsyncSession = Depends(get_session),
):
    uid = validate_uuid(event_id)
    return await event_service.get_timeline(db, uid)
