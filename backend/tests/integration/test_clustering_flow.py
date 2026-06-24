"""
Integration test: end-to-end clustering flow.
insert article → run clustering → event được tạo / article được cluster vào event.
"""
import pytest
from datetime import datetime, timezone
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select

from app.models.article import Article
from app.models.category import Category
from app.models.event import Event
from app.models.event_article import EventArticle
from app.models.source import Source
from app.clustering.engine import ClusteringEngine


# ---------------------------------------------------------------------------
# Seed helpers
# ---------------------------------------------------------------------------

async def _seed(db: AsyncSession):
    cat = Category(name="Công nghệ", slug="technology", icon="💻")
    src = Source(
        name="VNExpress",
        slug="vnexpress",
        rss_urls=["https://vnexpress.net/rss/tin-moi-nhat.rss"],
        weight=2.0,
        crawl_interval_minutes=5,
    )
    db.add(cat)
    db.add(src)
    await db.commit()
    await db.refresh(cat)
    await db.refresh(src)
    return cat, src


# ---------------------------------------------------------------------------
# Tests
# ---------------------------------------------------------------------------

@pytest.mark.asyncio
async def test_clustering_creates_new_event(db_session: AsyncSession):
    """Article mới → clustering tạo event mới."""
    _, src = await _seed(db_session)

    article = Article(
        title="OpenAI chính thức ra mắt GPT-6",
        summary="OpenAI vừa công bố mô hình ngôn ngữ GPT-6...",
        source_id=src.id,
        url="https://vnexpress.net/openai-gpt6-001",
        published_at=datetime(2024, 1, 15, 10, 0, tzinfo=timezone.utc),
        is_clustered=False,
        keywords=["openai", "gpt6", "ngôn", "ngữ", "mô", "hình"],
    )
    db_session.add(article)
    await db_session.commit()

    engine = ClusteringEngine(db_session)
    await engine.run()

    # Article phải được đánh dấu clustered
    await db_session.refresh(article)
    assert article.is_clustered is True

    # Phải tồn tại đúng 1 event
    result = await db_session.execute(select(Event))
    events = result.scalars().all()
    assert len(events) == 1
    assert events[0].article_count == 1

    # EventArticle mapping phải tồn tại
    mapping = await db_session.execute(
        select(EventArticle).where(EventArticle.article_id == article.id)
    )
    assert mapping.scalar_one_or_none() is not None


@pytest.mark.asyncio
async def test_clustering_groups_similar_articles(db_session: AsyncSession):
    """Hai articles về cùng chủ đề → được cluster vào cùng 1 event."""
    _, src = await _seed(db_session)

    articles = [
        Article(
            title="OpenAI ra mắt GPT-6 mới nhất",
            summary="GPT-6 là mô hình mạnh nhất của OpenAI...",
            source_id=src.id,
            url="https://vnexpress.net/gpt6-a",
            published_at=datetime(2024, 1, 15, 8, 0, tzinfo=timezone.utc),
            is_clustered=False,
            keywords=["openai", "gpt6", "mô", "hình"],
        ),
        Article(
            title="GPT-6 của OpenAI chính thức được công bố",
            summary="OpenAI công bố GPT-6 với nhiều cải tiến...",
            source_id=src.id,
            url="https://vnexpress.net/gpt6-b",
            published_at=datetime(2024, 1, 15, 10, 0, tzinfo=timezone.utc),
            is_clustered=False,
            keywords=["openai", "gpt6", "công", "bố"],
        ),
    ]
    for a in articles:
        db_session.add(a)
    await db_session.commit()

    engine = ClusteringEngine(db_session)
    await engine.run()

    # Cả 2 articles đều được clustered
    for a in articles:
        await db_session.refresh(a)
        assert a.is_clustered is True

    # Chỉ có 1 event (không tạo 2 event khác nhau)
    result = await db_session.execute(select(Event))
    events = result.scalars().all()
    assert len(events) == 1
    assert events[0].article_count == 2


@pytest.mark.asyncio
async def test_clustering_separates_different_topics(db_session: AsyncSession):
    """Hai articles về chủ đề khác nhau → tạo 2 events riêng biệt."""
    _, src = await _seed(db_session)

    articles = [
        Article(
            title="OpenAI ra mắt GPT-6",
            summary="GPT-6 được phát hành...",
            source_id=src.id,
            url="https://vnexpress.net/gpt6",
            published_at=datetime(2024, 1, 15, 8, 0, tzinfo=timezone.utc),
            is_clustered=False,
            keywords=["openai", "gpt6", "trí", "tuệ", "nhân", "tạo"],
        ),
        Article(
            title="Bitcoin tăng vọt lên 120k USD",
            summary="Giá Bitcoin đạt mức 120.000 USD...",
            source_id=src.id,
            url="https://vnexpress.net/bitcoin-120k",
            published_at=datetime(2024, 1, 15, 8, 0, tzinfo=timezone.utc),
            is_clustered=False,
            keywords=["bitcoin", "crypto", "giá", "tăng", "120k"],
        ),
    ]
    for a in articles:
        db_session.add(a)
    await db_session.commit()

    engine = ClusteringEngine(db_session)
    await engine.run()

    result = await db_session.execute(select(Event))
    events = result.scalars().all()
    # 2 topics khác nhau → 2 events
    assert len(events) == 2


@pytest.mark.asyncio
async def test_clustering_skips_already_clustered(db_session: AsyncSession):
    """Article đã clustered không bị xử lý lại."""
    _, src = await _seed(db_session)

    article = Article(
        title="Bài cũ đã cluster",
        summary="...",
        source_id=src.id,
        url="https://vnexpress.net/old",
        published_at=datetime(2024, 1, 15, 8, 0, tzinfo=timezone.utc),
        is_clustered=True,  # đã clustered
        keywords=["bài", "cũ"],
    )
    db_session.add(article)
    await db_session.commit()

    engine = ClusteringEngine(db_session)
    await engine.run()

    # Không tạo event mới vì article đã clustered
    result = await db_session.execute(select(Event))
    events = result.scalars().all()
    assert len(events) == 0
