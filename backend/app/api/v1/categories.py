from __future__ import annotations

from fastapi import APIRouter, Depends
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import get_session
from app.models.category import Category
from app.schemas.common import CategorySchema
from app.services.cache_service import CacheService, TTL_CATEGORIES

router = APIRouter(prefix="/categories", tags=["categories"])
cache = CacheService()


@router.get("", response_model=list[CategorySchema])
async def get_categories(db: AsyncSession = Depends(get_session)):
    cached = await cache.get("categories")
    if cached:
        return [CategorySchema(**c) for c in cached]

    result = await db.execute(select(Category).order_by(Category.id))
    categories = [CategorySchema.model_validate(c) for c in result.scalars().all()]
    await cache.set("categories", [c.model_dump() for c in categories], TTL_CATEGORIES)
    return categories
