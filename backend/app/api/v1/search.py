from __future__ import annotations

from fastapi import APIRouter, Depends, Query
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import get_session, pagination_params
from app.schemas.common import PaginationSchema
from app.schemas.event import SearchResponse
from app.services.cache_service import CacheService, TTL_SEARCH
from app.services.search_service import SearchService

router = APIRouter(tags=["search"])
search_service = SearchService()
cache = CacheService()


@router.get("/search", response_model=SearchResponse)
async def search(
    q: str = Query(..., min_length=1),
    type: str = Query("events"),
    pagination: tuple[int, int] = Depends(pagination_params),
    db: AsyncSession = Depends(get_session),
):
    page, page_size = pagination
    cache_key = cache.search_key(q, page)
    cached = await cache.get(cache_key)
    if cached:
        return SearchResponse(**cached)

    data, total = await search_service.search_events(db, q, page, page_size)
    response = SearchResponse(
        query=q,
        type=type,
        data=data,
        pagination=PaginationSchema(page=page, page_size=page_size, total=total),
    )
    await cache.set(cache_key, response.model_dump(mode="json"), TTL_SEARCH)
    return response
