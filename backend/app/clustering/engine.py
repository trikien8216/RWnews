from __future__ import annotations

import logging
from datetime import datetime, timedelta, timezone

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import selectinload

from app.clustering.keyword_extractor import extract_keywords
from app.clustering.similarity import compute_similarity
from app.config import get_settings
from app.models.article import Article
from app.models.event import Event
from app.models.event_article import EventArticle
from app.models.timeline_entry import TimelineEntry
from app.services.ranking_service import RankingService

logger = logging.getLogger(__name__)
settings = get_settings()


def _timeline_label(article: Article, index: int, hours_since_first: float) -> str:
    title_lower = article.title.lower()
    if index == 0:
        return "First report"
    if any(w in title_lower for w in ("official", "chính thức", "xác nhận")):
        return "Official statement"
    if hours_since_first < 2:
        return article.title[:80] + ("..." if len(article.title) > 80 else "")
    if hours_since_first >= 6:
        return "Follow-up"
    return article.title[:60] + ("..." if len(article.title) > 60 else "")


class ClusteringEngine:
    def __init__(self, ranking_service: RankingService | None = None):
        self.ranking = ranking_service or RankingService()
        self.threshold = settings.CLUSTERING_THRESHOLD
        self.active_window = timedelta(hours=settings.EVENT_ACTIVE_WINDOW_HOURS)

    async def run_batch(self, db: AsyncSession) -> int:
        result = await db.execute(
            select(Article)
            .where(Article.is_clustered == False)  # noqa: E712
            .order_by(Article.published_at.asc())
            .limit(200)
        )
        articles = list(result.scalars().all())
        processed = 0

        for article in articles:
            try:
                await self._process_article(db, article)
                processed += 1
            except Exception:
                logger.exception("Failed to cluster article %s", article.id)

        await db.flush()
        return processed

    async def _process_article(self, db: AsyncSession, article: Article) -> None:
        if not article.keywords:
            article.keywords = extract_keywords(article.title)

        now = datetime.now(timezone.utc)
        cutoff = now - self.active_window

        events_result = await db.execute(
            select(Event)
            .where(Event.is_active == True, Event.last_updated_at >= cutoff)  # noqa: E712
            .options(selectinload(Event.event_articles))
            .order_by(Event.last_updated_at.desc())
            .limit(50)
        )
        active_events = list(events_result.scalars().all())

        best_event: Event | None = None
        best_score = 0.0

        for event in active_events:
            event_keywords = extract_keywords(event.title)
            score = compute_similarity(
                article.keywords or [],
                event_keywords,
                event_keywords,
            )
            if score >= self.threshold and score > best_score:
                best_score = score
                best_event = event

        if best_event:
            await self._add_to_event(db, article, best_event)
        else:
            await self._create_event(db, article)

        article.is_clustered = True

    async def _create_event(self, db: AsyncSession, article: Article) -> Event:
        summary = (article.summary or "")[:500] if article.summary else None
        event = Event(
            title=article.title,
            summary=summary,
            category_id=1,
            article_count=1,
            first_seen_at=article.published_at,
            last_updated_at=article.published_at,
            is_active=True,
        )
        db.add(event)
        await db.flush()

        db.add(EventArticle(event_id=event.id, article_id=article.id))
        await self._add_timeline_entry(db, event, article, 0)
        event.importance_score = await self.ranking.calculate_for_event(db, event.id)
        return event

    async def _add_to_event(self, db: AsyncSession, article: Article, event: Event) -> None:
        existing = await db.execute(
            select(EventArticle).where(
                EventArticle.event_id == event.id,
                EventArticle.article_id == article.id,
            )
        )
        if existing.scalar_one_or_none():
            return

        db.add(EventArticle(event_id=event.id, article_id=article.id))
        event.article_count = (event.article_count or 0) + 1

        if event.first_seen_at is None or article.published_at < event.first_seen_at:
            event.first_seen_at = article.published_at
        if event.last_updated_at is None or article.published_at > event.last_updated_at:
            event.last_updated_at = article.published_at

        count_result = await db.execute(
            select(EventArticle).where(EventArticle.event_id == event.id)
        )
        index = len(list(count_result.scalars().all())) - 1
        hours = 0.0
        if event.first_seen_at:
            hours = (article.published_at - event.first_seen_at).total_seconds() / 3600

        await self._add_timeline_entry(db, event, article, index, hours)
        event.importance_score = await self.ranking.calculate_for_event(db, event.id)

    async def _add_timeline_entry(
        self,
        db: AsyncSession,
        event: Event,
        article: Article,
        index: int,
        hours_since_first: float = 0.0,
    ) -> None:
        label = _timeline_label(article, index, hours_since_first)
        entry = TimelineEntry(
            event_id=event.id,
            article_id=article.id,
            label=label,
            occurred_at=article.published_at,
        )
        db.add(entry)

    async def archive_old_events(self, db: AsyncSession) -> int:
        cutoff = datetime.now(timezone.utc) - timedelta(days=7)
        result = await db.execute(
            select(Event).where(Event.is_active == True, Event.last_updated_at < cutoff)  # noqa: E712
        )
        events = list(result.scalars().all())
        for event in events:
            event.is_active = False
        return len(events)
