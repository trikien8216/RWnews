from __future__ import annotations

from datetime import datetime, timedelta, timezone
from uuid import UUID

from sqlalchemy import func, or_, select
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import selectinload

from app.core.exceptions import EventNotFoundError, InvalidCategoryError, InvalidPeriodError
from app.models.article import Article
from app.models.category import Category
from app.models.event import Event
from app.models.event_article import EventArticle
from app.models.source import Source
from app.models.timeline_entry import TimelineEntry
from app.schemas.common import CategorySchema
from app.schemas.event import (
    ArticleSchema,
    EventDetailSchema,
    EventSummarySchema,
    RelatedEventSchema,
    SourceBreakdownSchema,
    TimelineEntrySchema,
    TimelineResponse,
)


class EventService:
    VALID_PERIODS = {"today", "week", "trending"}

    def _period_filter(self, period: str):
        now = datetime.now(timezone.utc)
        if period == "today":
            return Event.last_updated_at >= now - timedelta(days=1)
        if period == "week":
            return Event.last_updated_at >= now - timedelta(days=7)
        if period == "trending":
            return Event.importance_score >= 10
        raise InvalidPeriodError(period)

    async def get_feed(
        self,
        db: AsyncSession,
        category: str | None,
        period: str,
        page: int,
        page_size: int,
    ) -> tuple[list[EventSummarySchema], int]:
        if period not in self.VALID_PERIODS:
            raise InvalidPeriodError(period)

        query = (
            select(Event)
            .where(Event.is_active == True)  # noqa: E712
            .options(selectinload(Event.category), selectinload(Event.event_articles))
        )
        query = query.where(self._period_filter(period))

        if category:
            cat_result = await db.execute(select(Category).where(Category.slug == category))
            cat = cat_result.scalar_one_or_none()
            if not cat:
                raise InvalidCategoryError(category)
            query = query.where(Event.category_id == cat.id)

        count_q = select(func.count()).select_from(query.subquery())
        total = (await db.execute(count_q)).scalar() or 0

        query = (
            query.order_by(Event.importance_score.desc(), Event.last_updated_at.desc())
            .offset((page - 1) * page_size)
            .limit(page_size)
        )
        result = await db.execute(query)
        events = list(result.scalars().all())

        summaries = []
        for event in events:
            summaries.append(await self._to_summary(db, event))
        return summaries, total

    async def _to_summary(self, db: AsyncSession, event: Event) -> EventSummarySchema:
        sources = await self._get_source_names(db, event.id)
        thumbnail = await self._get_thumbnail(db, event.id)
        cat = None
        if event.category:
            cat = CategorySchema.model_validate(event.category)

        return EventSummarySchema(
            id=event.id,
            title=event.title,
            summary=event.summary,
            category=cat,
            importance_score=event.importance_score or 0,
            article_count=event.article_count or 0,
            sources=sources,
            thumbnail_url=thumbnail,
            first_seen_at=event.first_seen_at,
            last_updated_at=event.last_updated_at,
        )

    async def _get_source_names(self, db: AsyncSession, event_id: UUID) -> list[str]:
        result = await db.execute(
            select(Source.name)
            .join(Article, Article.source_id == Source.id)
            .join(EventArticle, EventArticle.article_id == Article.id)
            .where(EventArticle.event_id == event_id)
            .distinct()
        )
        return [r[0] for r in result.all()]

    async def _get_thumbnail(self, db: AsyncSession, event_id: UUID) -> str | None:
        result = await db.execute(
            select(Article.thumbnail_url)
            .join(EventArticle, EventArticle.article_id == Article.id)
            .where(EventArticle.event_id == event_id, Article.thumbnail_url.isnot(None))
            .order_by(Article.published_at.desc())
            .limit(1)
        )
        row = result.first()
        return row[0] if row else None

    async def get_by_id(self, db: AsyncSession, event_id: UUID) -> EventDetailSchema:
        result = await db.execute(
            select(Event)
            .where(Event.id == event_id)
            .options(selectinload(Event.category))
        )
        event = result.scalar_one_or_none()
        if not event:
            raise EventNotFoundError(str(event_id))

        articles_result = await db.execute(
            select(Article, Source)
            .join(Source, Article.source_id == Source.id)
            .join(EventArticle, EventArticle.article_id == Article.id)
            .where(EventArticle.event_id == event_id)
            .order_by(Article.published_at.desc())
        )
        articles = []
        source_counts: dict[str, int] = {}
        for article, source in articles_result.all():
            articles.append(
                ArticleSchema(
                    id=article.id,
                    title=article.title,
                    summary=article.summary,
                    source={"name": source.name, "slug": source.slug},
                    url=article.url,
                    thumbnail_url=article.thumbnail_url,
                    published_at=article.published_at,
                )
            )
            source_counts[source.name] = source_counts.get(source.name, 0) + 1

        related = await self.get_related(db, event_id)
        cat = CategorySchema.model_validate(event.category) if event.category else None

        return EventDetailSchema(
            id=event.id,
            title=event.title,
            summary=event.summary,
            category=cat,
            importance_score=event.importance_score or 0,
            article_count=event.article_count or 0,
            first_seen_at=event.first_seen_at,
            last_updated_at=event.last_updated_at,
            articles=articles,
            sources=[
                SourceBreakdownSchema(name=name, article_count=count)
                for name, count in source_counts.items()
            ],
            related_events=related,
        )

    async def get_timeline(self, db: AsyncSession, event_id: UUID) -> TimelineResponse:
        result = await db.execute(select(Event).where(Event.id == event_id))
        if not result.scalar_one_or_none():
            raise EventNotFoundError(str(event_id))

        entries_result = await db.execute(
            select(TimelineEntry, Article, Source)
            .outerjoin(Article, TimelineEntry.article_id == Article.id)
            .outerjoin(Source, Article.source_id == Source.id)
            .where(TimelineEntry.event_id == event_id)
            .order_by(TimelineEntry.occurred_at.asc())
        )

        entries = []
        for entry, article, source in entries_result.all():
            article_data = None
            if article:
                article_data = {
                    "id": article.id,
                    "title": article.title,
                    "source": source.name if source else "Unknown",
                    "url": article.url,
                }
            entries.append(
                TimelineEntrySchema(
                    id=entry.id,
                    label=entry.label,
                    occurred_at=entry.occurred_at,
                    article=article_data,
                )
            )

        return TimelineResponse(event_id=event_id, entries=entries)

    async def get_related(
        self, db: AsyncSession, event_id: UUID, limit: int = 5
    ) -> list[RelatedEventSchema]:
        event_result = await db.execute(select(Event).where(Event.id == event_id))
        event = event_result.scalar_one_or_none()
        if not event:
            return []

        result = await db.execute(
            select(Event)
            .where(
                Event.id != event_id,
                Event.is_active == True,  # noqa: E712
                Event.category_id == event.category_id,
            )
            .order_by(Event.importance_score.desc())
            .limit(limit)
        )
        return [
            RelatedEventSchema(id=e.id, title=e.title, article_count=e.article_count or 0)
            for e in result.scalars().all()
        ]
