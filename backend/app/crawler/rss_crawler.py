from __future__ import annotations

import logging
from datetime import datetime, timezone
from email.utils import parsedate_to_datetime

import feedparser
import httpx
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.clustering.keyword_extractor import extract_keywords, title_hash
from app.models.article import Article
from app.models.source import Source

logger = logging.getLogger(__name__)
MAX_RETRIES = 3


class RSSCrawler:
    async def fetch_with_retry(self, url: str, client: httpx.AsyncClient) -> str | None:
        for attempt in range(MAX_RETRIES):
            try:
                response = await client.get(url, timeout=30.0, follow_redirects=True)
                response.raise_for_status()
                return response.text
            except httpx.TimeoutException:
                logger.warning("Timeout fetching %s (attempt %d/%d)", url, attempt + 1, MAX_RETRIES)
            except httpx.HTTPError as e:
                logger.warning("HTTP error fetching %s: %s (attempt %d/%d)", url, e, attempt + 1, MAX_RETRIES)
        return None

    async def crawl_source(self, db: AsyncSession, source: Source) -> int:
        inserted = 0
        async with httpx.AsyncClient() as client:
            for rss_url in source.rss_urls:
                content = await self.fetch_with_retry(rss_url, client)
                if not content:
                    logger.error("Feed not accessible: %s (source: %s)", rss_url, source.slug)
                    continue

                try:
                    feed = feedparser.parse(content)
                except Exception:
                    logger.exception("Failed to parse feed: %s", rss_url)
                    continue

                for entry in feed.entries[:50]:
                    try:
                        added = await self._process_entry(db, source, entry)
                        if added:
                            inserted += 1
                    except Exception:
                        logger.exception("Failed to process entry from %s", rss_url)

        await db.flush()
        return inserted

    async def _process_entry(self, db: AsyncSession, source: Source, entry) -> bool:
        url = entry.get("link") or entry.get("id")
        if not url:
            return False

        existing = await db.execute(select(Article).where(Article.url == url))
        if existing.scalar_one_or_none():
            return False

        title = (entry.get("title") or "").strip()
        if not title:
            return False

        th = title_hash(title)
        hash_existing = await db.execute(select(Article).where(Article.title_hash == th))
        if hash_existing.scalar_one_or_none():
            return False

        summary = entry.get("summary") or entry.get("description") or ""
        if hasattr(summary, "value"):
            summary = summary.value
        summary = str(summary)[:500] if summary else None

        published = entry.get("published_parsed") or entry.get("updated_parsed")
        if published:
            published_at = datetime(*published[:6], tzinfo=timezone.utc)
        else:
            published_str = entry.get("published") or entry.get("updated")
            if published_str:
                try:
                    published_at = parsedate_to_datetime(published_str)
                    if published_at.tzinfo is None:
                        published_at = published_at.replace(tzinfo=timezone.utc)
                except Exception:
                    published_at = datetime.now(timezone.utc)
            else:
                published_at = datetime.now(timezone.utc)

        thumbnail = None
        if entry.get("media_thumbnail"):
            thumbnail = entry.media_thumbnail[0].get("url")
        elif entry.get("image"):
            thumbnail = entry.get("image", {}).get("href")

        article = Article(
            title=title,
            summary=summary,
            source_id=source.id,
            url=url,
            title_hash=th,
            thumbnail_url=thumbnail,
            published_at=published_at,
            is_clustered=False,
            keywords=extract_keywords(title),
        )
        db.add(article)
        return True

    async def crawl_all_active(self, db: AsyncSession) -> int:
        result = await db.execute(select(Source).where(Source.is_active == True))  # noqa: E712
        sources = list(result.scalars().all())
        total = 0
        for source in sources:
            try:
                count = await self.crawl_source(db, source)
                total += count
                logger.info("Crawled %s: %d new articles", source.slug, count)
            except Exception:
                logger.exception("Crawler failed for source %s", source.slug)
        return total
