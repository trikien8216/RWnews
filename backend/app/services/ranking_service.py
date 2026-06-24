from __future__ import annotations

from datetime import datetime, timezone

from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.article import Article
from app.models.event import Event
from app.models.event_article import EventArticle
from app.models.source import Source


def recency_bonus(last_updated_at: datetime | None) -> float:
    if not last_updated_at:
        return 0.0
    now = datetime.now(timezone.utc)
    if last_updated_at.tzinfo is None:
        last_updated_at = last_updated_at.replace(tzinfo=timezone.utc)
    hours = (now - last_updated_at).total_seconds() / 3600
    if hours <= 1:
        return 10.0
    if hours <= 6:
        return 5.0
    if hours <= 24:
        return 2.0
    return 0.0


class RankingService:
    async def calculate_for_event(self, db: AsyncSession, event_id) -> float:
        article_count_result = await db.execute(
            select(func.count()).select_from(EventArticle).where(EventArticle.event_id == event_id)
        )
        article_count = article_count_result.scalar() or 0

        sources_result = await db.execute(
            select(Source.weight)
            .join(Article, Article.source_id == Source.id)
            .join(EventArticle, EventArticle.article_id == Article.id)
            .where(EventArticle.event_id == event_id)
            .distinct()
        )
        weights = [r[0] for r in sources_result.all()]
        source_count = len(weights)
        source_weight_sum = sum(weights)

        event_result = await db.execute(select(Event).where(Event.id == event_id))
        event = event_result.scalar_one_or_none()
        bonus = recency_bonus(event.last_updated_at if event else None)

        return (
            article_count * 2.0
            + source_count * 3.0
            + source_weight_sum
            + bonus
        )

    async def recalculate_all(self, db: AsyncSession) -> int:
        result = await db.execute(select(Event).where(Event.is_active == True))  # noqa: E712
        events = list(result.scalars().all())
        for event in events:
            event.importance_score = await self.calculate_for_event(db, event.id)
        return len(events)
