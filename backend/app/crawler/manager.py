from __future__ import annotations

import logging

from apscheduler.schedulers.asyncio import AsyncIOScheduler
from sqlalchemy import select

from app.clustering.engine import ClusteringEngine
from app.crawler.rss_crawler import RSSCrawler
from app.database import AsyncSessionLocal
from app.models.source import Source
from app.services.cache_service import CacheService
from app.services.metrics_service import MetricsService
from app.services.ranking_service import RankingService

logger = logging.getLogger(__name__)
scheduler = AsyncIOScheduler()
crawler = RSSCrawler()
clustering = ClusteringEngine()
ranking = RankingService()


async def _crawl_and_cluster(source_slug: str | None = None) -> None:
    async with AsyncSessionLocal() as db:
        try:
            if source_slug:
                result = await db.execute(select(Source).where(Source.slug == source_slug))
                source = result.scalar_one_or_none()
                if source:
                    await crawler.crawl_source(db, source)
            else:
                await crawler.crawl_all_active(db)

            processed = await clustering.run_batch(db)
            logger.info("Clustering processed %d articles", processed)
            await CacheService().invalidate_feeds()
            await MetricsService().record_crawler_run()
            await db.commit()
        except Exception:
            await db.rollback()
            logger.exception("Crawl/cluster cycle failed")


async def _recalculate_scores() -> None:
    async with AsyncSessionLocal() as db:
        try:
            count = await ranking.recalculate_all(db)
            logger.info("Recalculated scores for %d events", count)
            await db.commit()
        except Exception:
            await db.rollback()
            logger.exception("Score recalculation failed")


async def _archive_events() -> None:
    async with AsyncSessionLocal() as db:
        try:
            count = await clustering.archive_old_events(db)
            logger.info("Archived %d old events", count)
            await db.commit()
        except Exception:
            await db.rollback()
            logger.exception("Archive job failed")


def setup_scheduler() -> None:
    if scheduler.running:
        return

    # Breaking news: 5 min
    for slug in ("vnexpress", "tuoitre"):
        scheduler.add_job(
            _crawl_and_cluster,
            "interval",
            minutes=5,
            args=[slug],
            id=f"crawl_{slug}",
            replace_existing=True,
        )

    # Standard: 15 min
    for slug in ("genk", "tinhte", "vietnamnet"):
        scheduler.add_job(
            _crawl_and_cluster,
            "interval",
            minutes=15,
            args=[slug],
            id=f"crawl_{slug}",
            replace_existing=True,
        )

    # Slow: 30 min
    scheduler.add_job(
        _crawl_and_cluster,
        "interval",
        minutes=30,
        args=["cafef"],
        id="crawl_cafef",
        replace_existing=True,
    )

    scheduler.add_job(
        _recalculate_scores,
        "interval",
        hours=1,
        id="recalculate_scores",
        replace_existing=True,
    )

    scheduler.add_job(
        _archive_events,
        "cron",
        hour=2,
        minute=0,
        id="archive_events",
        replace_existing=True,
    )

    scheduler.start()
    logger.info("Scheduler started")
