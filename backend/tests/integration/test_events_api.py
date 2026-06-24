"""
Integration tests cho Events API.
Dùng in-memory SQLite (conftest.py) + HTTPX AsyncClient.
"""
import pytest
from datetime import datetime, timezone
from httpx import AsyncClient
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.category import Category
from app.models.source import Source
from app.models.article import Article
from app.models.event import Event
from app.models.event_article import EventArticle
from app.models.timeline_entry import TimelineEntry


# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

async def _seed_category(db: AsyncSession) -> Category:
    cat = Category(name="Công nghệ", slug="technology", icon="💻")
    db.add(cat)
    await db.commit()
    await db.refresh(cat)
    return cat


async def _seed_source(db: AsyncSession) -> Source:
    src = Source(
        name="VNExpress",
        slug="vnexpress",
        rss_urls=["https://vnexpress.net/rss/tin-moi-nhat.rss"],
        weight=2.0,
        crawl_interval_minutes=5,
    )
    db.add(src)
    await db.commit()
    await db.refresh(src)
    return src


async def _seed_event_with_articles(
    db: AsyncSession, cat: Category, src: Source, count: int = 3
) -> Event:
    event = Event(
        title="OpenAI releases GPT-6",
        summary="OpenAI vừa ra mắt GPT-6...",
        category_id=cat.id,
        importance_score=30.0,
        article_count=count,
        first_seen_at=datetime(2024, 1, 15, 8, 0, tzinfo=timezone.utc),
        last_updated_at=datetime(2024, 1, 15, 18, 0, tzinfo=timezone.utc),
    )
    db.add(event)
    await db.flush()

    articles = []
    for i in range(count):
        a = Article(
            title=f"OpenAI GPT-6 article {i}",
            summary=f"Summary {i}",
            source_id=src.id,
            url=f"https://vnexpress.net/gpt6-{i}",
            published_at=datetime(2024, 1, 15, 8 + i, 0, tzinfo=timezone.utc),
            is_clustered=True,
            keywords=["openai", "gpt6"],
        )
        db.add(a)
        articles.append(a)

    await db.flush()

    for a in articles:
        db.add(EventArticle(event_id=event.id, article_id=a.id))

    # Timeline entries
    for i, a in enumerate(articles):
        db.add(TimelineEntry(
            event_id=event.id,
            article_id=a.id,
            label=["First report", "Follow-up", "Expert analysis"][i % 3],
            occurred_at=a.published_at,
        ))

    await db.commit()
    await db.refresh(event)
    return event


# ---------------------------------------------------------------------------
# Tests
# ---------------------------------------------------------------------------

@pytest.mark.asyncio
async def test_get_events_returns_list(client: AsyncClient, db_session: AsyncSession):
    """GET /events trả về list đúng format với pagination."""
    cat = await _seed_category(db_session)
    src = await _seed_source(db_session)
    await _seed_event_with_articles(db_session, cat, src)

    resp = await client.get("/api/v1/events")
    assert resp.status_code == 200

    body = resp.json()
    assert "data" in body
    assert "pagination" in body
    assert len(body["data"]) >= 1

    event = body["data"][0]
    assert "id" in event
    assert "title" in event
    assert "article_count" in event
    assert "importance_score" in event
    assert "category" in event
    assert "sources" in event


@pytest.mark.asyncio
async def test_get_events_filter_by_category(client: AsyncClient, db_session: AsyncSession):
    """Filter category=technology chỉ trả về events đúng category."""
    cat = await _seed_category(db_session)
    src = await _seed_source(db_session)
    await _seed_event_with_articles(db_session, cat, src)

    resp = await client.get("/api/v1/events?category=technology")
    assert resp.status_code == 200
    data = resp.json()["data"]
    for event in data:
        assert event["category"]["slug"] == "technology"


@pytest.mark.asyncio
async def test_get_event_by_id(client: AsyncClient, db_session: AsyncSession):
    """GET /events/:id trả về detail đầy đủ: articles, sources, timeline."""
    cat = await _seed_category(db_session)
    src = await _seed_source(db_session)
    event = await _seed_event_with_articles(db_session, cat, src, count=3)

    resp = await client.get(f"/api/v1/events/{event.id}")
    assert resp.status_code == 200

    body = resp.json()
    assert body["id"] == str(event.id)
    assert body["title"] == event.title
    assert len(body["articles"]) == 3
    assert len(body["sources"]) >= 1


@pytest.mark.asyncio
async def test_get_event_not_found(client: AsyncClient):
    """GET /events/:id với ID không tồn tại → 404 + error code."""
    resp = await client.get("/api/v1/events/00000000-0000-0000-0000-000000000000")
    assert resp.status_code == 404
    body = resp.json()
    assert body["error"]["code"] == "EVENT_NOT_FOUND"


@pytest.mark.asyncio
async def test_get_event_timeline(client: AsyncClient, db_session: AsyncSession):
    """GET /events/:id/timeline trả về entries sắp xếp đúng theo thời gian."""
    cat = await _seed_category(db_session)
    src = await _seed_source(db_session)
    event = await _seed_event_with_articles(db_session, cat, src, count=3)

    resp = await client.get(f"/api/v1/events/{event.id}/timeline")
    assert resp.status_code == 200

    body = resp.json()
    assert "entries" in body
    entries = body["entries"]
    assert len(entries) == 3

    # Kiểm tra thứ tự tăng dần
    times = [e["occurred_at"] for e in entries]
    assert times == sorted(times)


@pytest.mark.asyncio
async def test_get_categories(client: AsyncClient, db_session: AsyncSession):
    """GET /categories trả về danh sách categories."""
    await _seed_category(db_session)

    resp = await client.get("/api/v1/categories")
    assert resp.status_code == 200

    data = resp.json()
    assert isinstance(data, list)
    assert len(data) >= 1
    assert "slug" in data[0]
    assert "name" in data[0]


@pytest.mark.asyncio
async def test_search_events(client: AsyncClient, db_session: AsyncSession):
    """GET /search?q=... tìm được event theo keyword."""
    cat = await _seed_category(db_session)
    src = await _seed_source(db_session)
    await _seed_event_with_articles(db_session, cat, src)

    resp = await client.get("/api/v1/search?q=GPT")
    assert resp.status_code == 200

    body = resp.json()
    assert "data" in body
    assert "query" in body
    assert body["query"] == "GPT"


@pytest.mark.asyncio
async def test_search_short_query(client: AsyncClient):
    """GET /search?q=a (< 2 ký tự) → 400 SEARCH_QUERY_TOO_SHORT."""
    resp = await client.get("/api/v1/search?q=a")
    assert resp.status_code == 400
    assert resp.json()["error"]["code"] == "SEARCH_QUERY_TOO_SHORT"


@pytest.mark.asyncio
async def test_pagination(client: AsyncClient, db_session: AsyncSession):
    """Pagination: page_size giới hạn số lượng trả về."""
    cat = await _seed_category(db_session)
    src = await _seed_source(db_session)

    # Tạo 5 events
    for i in range(5):
        e = Event(
            title=f"Event {i}",
            category_id=cat.id,
            importance_score=float(i),
            article_count=1,
            first_seen_at=datetime.now(timezone.utc),
            last_updated_at=datetime.now(timezone.utc),
        )
        db_session.add(e)
    await db_session.commit()

    resp = await client.get("/api/v1/events?page_size=2")
    assert resp.status_code == 200
    body = resp.json()
    assert len(body["data"]) <= 2
    assert body["pagination"]["page_size"] == 2
