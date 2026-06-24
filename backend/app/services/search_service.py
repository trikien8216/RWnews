from __future__ import annotations

from sqlalchemy import func, or_, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.exceptions import SearchQueryTooShortError
from app.models.event import Event
from app.schemas.event import SearchResultSchema


class SearchService:
    async def search_events(
        self,
        db: AsyncSession,
        query: str,
        page: int = 1,
        page_size: int = 20,
    ) -> tuple[list[SearchResultSchema], int]:
        q = query.strip()
        if len(q) < 2:
            raise SearchQueryTooShortError()

        pattern = f"%{q}%"
        base = select(Event).where(
            Event.is_active == True,  # noqa: E712
            or_(Event.title.ilike(pattern), Event.summary.ilike(pattern)),
        )

        count_result = await db.execute(select(func.count()).select_from(base.subquery()))
        total = count_result.scalar() or 0

        result = await db.execute(
            base.order_by(Event.importance_score.desc())
            .offset((page - 1) * page_size)
            .limit(page_size)
        )
        events = result.scalars().all()

        return [
            SearchResultSchema(
                id=e.id,
                title=e.title,
                article_count=e.article_count or 0,
                last_updated_at=e.last_updated_at,
            )
            for e in events
        ], total
