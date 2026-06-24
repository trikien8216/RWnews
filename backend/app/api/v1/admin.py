from __future__ import annotations

from datetime import datetime, timedelta, timezone

from fastapi import APIRouter, Depends
from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import get_session, require_admin
from app.models.article import Article
from app.models.event import Event
from app.models.source import Source
from app.services.metrics_service import MetricsService

router = APIRouter(prefix="/admin", tags=["admin"])


@router.get("/dashboard")
async def admin_dashboard(
    _: str = Depends(require_admin),
    db: AsyncSession = Depends(get_session),
):
    """Dashboard: articles/events theo ngày + crawler + metrics."""
    now = datetime.now(timezone.utc)
    today_start = now.replace(hour=0, minute=0, second=0, microsecond=0)
    hour_ago = now - timedelta(hours=1)

    articles_today = (
        await db.execute(
            select(func.count()).select_from(Article).where(Article.created_at >= today_start)
        )
    ).scalar() or 0

    articles_last_hour = (
        await db.execute(
            select(func.count()).select_from(Article).where(Article.created_at >= hour_ago)
        )
    ).scalar() or 0

    events_today = (
        await db.execute(
            select(func.count()).select_from(Event).where(Event.created_at >= today_start)
        )
    ).scalar() or 0

    active_events = (
        await db.execute(select(func.count()).select_from(Event).where(Event.is_active == True))  # noqa: E712
    ).scalar() or 0

    sources_result = await db.execute(select(Source.slug, Source.is_active, Source.weight))
    sources = [
        {"slug": row[0], "is_active": row[1], "weight": row[2]}
        for row in sources_result.all()
    ]

    metrics = await MetricsService().get_snapshot()
    crawler_last = metrics.get("crawler_last_run")
    crawler_stale = True
    if crawler_last:
        try:
            last_dt = datetime.fromisoformat(crawler_last.replace("Z", "+00:00"))
            crawler_stale = (now - last_dt) > timedelta(minutes=30)
        except ValueError:
            pass

    return {
        "articles_today": articles_today,
        "articles_last_hour": articles_last_hour,
        "events_today": events_today,
        "active_events": active_events,
        "sources": sources,
        "metrics": metrics,
        "alerts": {
            "crawler_stale": crawler_stale,
            "no_articles_last_hour": articles_last_hour == 0,
        },
    }


@router.get("/sources")
async def list_sources(
    _: str = Depends(require_admin),
    db: AsyncSession = Depends(get_session),
):
    result = await db.execute(select(Source).order_by(Source.id))
    sources = result.scalars().all()
    return [
        {
            "id": s.id,
            "name": s.name,
            "slug": s.slug,
            "weight": s.weight,
            "is_active": s.is_active,
            "crawl_interval_minutes": s.crawl_interval_minutes,
        }
        for s in sources
    ]
