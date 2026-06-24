# RWnews — Backend Technical Documentation

## Stack

| Layer          | Technology          | Version  |
| -------------- | ------------------- | -------- |
| API Framework  | FastAPI             | 0.111+   |
| ORM            | SQLAlchemy (async)  | 2.x      |
| Validation     | Pydantic v2         | 2.x      |
| Database       | PostgreSQL          | 15+      |
| Cache          | Redis               | 7+       |
| Scheduler      | APScheduler         | 3.x      |
| Auth           | python-jose (JWT)   |          |
| Crawler        | feedparser + httpx  |          |
| HTML Parser    | BeautifulSoup4      |          |
| Migration      | Alembic             |          |
| Container      | Docker + Compose    |          |

---

## 1. Project Structure

```
backend/
├── alembic/                    # DB migrations
│   └── versions/
├── app/
│   ├── main.py                 # FastAPI entrypoint
│   ├── config.py               # Settings (pydantic-settings)
│   ├── database.py             # Async engine + session
│   │
│   ├── models/                 # SQLAlchemy ORM models
│   │   ├── article.py
│   │   ├── event.py
│   │   ├── event_article.py
│   │   ├── source.py
│   │   └── category.py
│   │
│   ├── schemas/                # Pydantic request/response schemas
│   │   ├── article.py
│   │   ├── event.py
│   │   └── common.py
│   │
│   ├── api/
│   │   ├── deps.py             # Shared dependencies (DB session, auth)
│   │   └── v1/
│   │       ├── router.py       # APIRouter aggregator
│   │       ├── events.py
│   │       ├── articles.py
│   │       └── search.py
│   │
│   ├── services/               # Business logic layer
│   │   ├── event_service.py
│   │   ├── article_service.py
│   │   ├── search_service.py
│   │   └── ranking_service.py
│   │
│   ├── crawler/
│   │   ├── manager.py          # Scheduler + job registry
│   │   ├── base_crawler.py     # Abstract crawler
│   │   ├── rss_crawler.py
│   │   └── sources/            # Per-source config
│   │       ├── vnexpress.py
│   │       ├── tuoitre.py
│   │       └── genktech.py
│   │
│   ├── clustering/
│   │   ├── engine.py           # Main clustering orchestrator
│   │   ├── similarity.py       # Title + keyword similarity
│   │   └── keyword_extractor.py
│   │
│   └── core/
│       ├── security.py         # JWT utils
│       └── exceptions.py       # Custom HTTP exceptions
│
├── tests/
│   ├── unit/
│   └── integration/
├── docker-compose.yml
├── Dockerfile
└── requirements.txt
```

---

## 2. Database Schema

### 2.1 sources

```sql
CREATE TABLE sources (
    id          SERIAL PRIMARY KEY,
    name        VARCHAR(100) NOT NULL UNIQUE,   -- "VNExpress", "Tuổi Trẻ"
    slug        VARCHAR(50) NOT NULL UNIQUE,    -- "vnexpress", "tuoitre"
    rss_urls    TEXT[] NOT NULL,                -- có thể nhiều feed
    base_url    VARCHAR(255),
    weight      FLOAT DEFAULT 1.0,             -- dùng cho ranking
    is_active   BOOLEAN DEFAULT TRUE,
    crawl_interval_minutes INT DEFAULT 15,
    created_at  TIMESTAMP DEFAULT NOW()
);
```

### 2.2 categories

```sql
CREATE TABLE categories (
    id      SERIAL PRIMARY KEY,
    name    VARCHAR(100) NOT NULL UNIQUE,   -- "Công nghệ", "Kinh tế"
    slug    VARCHAR(50) NOT NULL UNIQUE,    -- "technology", "economy"
    icon    VARCHAR(50)                     -- emoji hoặc icon name
);

-- Seed data
INSERT INTO categories (name, slug, icon) VALUES
  ('Công nghệ', 'technology', '💻'),
  ('Kinh tế',   'economy',    '📈'),
  ('Thể thao',  'sports',     '⚽'),
  ('Gaming',    'gaming',     '🎮'),
  ('Khoa học',  'science',    '🔬'),
  ('Thế giới',  'world',      '🌍');
```

### 2.3 articles

```sql
CREATE TABLE articles (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    title           TEXT NOT NULL,
    summary         TEXT,                       -- excerpt, tối đa 500 chars
    source_id       INT REFERENCES sources(id),
    url             TEXT NOT NULL UNIQUE,
    thumbnail_url   TEXT,
    published_at    TIMESTAMP NOT NULL,
    created_at      TIMESTAMP DEFAULT NOW(),
    is_clustered    BOOLEAN DEFAULT FALSE,      -- đã được xử lý clustering chưa
    keywords        TEXT[]                      -- extracted keywords
);

CREATE INDEX idx_articles_published_at ON articles(published_at DESC);
CREATE INDEX idx_articles_is_clustered ON articles(is_clustered) WHERE is_clustered = FALSE;
CREATE INDEX idx_articles_source_id ON articles(source_id);
```

### 2.4 events

```sql
CREATE TABLE events (
    id                UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    title             TEXT NOT NULL,
    summary           TEXT,                     -- auto-generated từ article đầu tiên
    category_id       INT REFERENCES categories(id),
    importance_score  FLOAT DEFAULT 0.0,
    article_count     INT DEFAULT 0,            -- denormalized, cập nhật khi cluster
    first_seen_at     TIMESTAMP,               -- published_at của article sớm nhất
    last_updated_at   TIMESTAMP,               -- published_at của article mới nhất
    is_active         BOOLEAN DEFAULT TRUE,
    created_at        TIMESTAMP DEFAULT NOW(),
    updated_at        TIMESTAMP DEFAULT NOW()
);

CREATE INDEX idx_events_importance ON events(importance_score DESC);
CREATE INDEX idx_events_last_updated ON events(last_updated_at DESC);
CREATE INDEX idx_events_category ON events(category_id);
CREATE INDEX idx_events_active ON events(is_active) WHERE is_active = TRUE;
```

### 2.5 event_articles

```sql
CREATE TABLE event_articles (
    event_id    UUID REFERENCES events(id) ON DELETE CASCADE,
    article_id  UUID REFERENCES articles(id) ON DELETE CASCADE,
    added_at    TIMESTAMP DEFAULT NOW(),
    PRIMARY KEY (event_id, article_id)
);
```

### 2.6 timeline_entries

```sql
CREATE TABLE timeline_entries (
    id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    event_id    UUID REFERENCES events(id) ON DELETE CASCADE,
    article_id  UUID REFERENCES articles(id),
    label       TEXT NOT NULL,      -- "Official announcement", "Market reaction"
    occurred_at TIMESTAMP NOT NULL,
    created_at  TIMESTAMP DEFAULT NOW()
);

CREATE INDEX idx_timeline_event_id ON timeline_entries(event_id, occurred_at ASC);
```

---

## 3. API Design

### Base URL

```
/api/v1
```

### Error Response Format

```json
{
  "error": {
    "code": "EVENT_NOT_FOUND",
    "message": "Event with id 'abc' not found",
    "detail": null
  }
}
```

---

### 3.1 Events

#### GET /events — Event Feed

Query params:

| Param      | Type   | Default | Description                       |
| ---------- | ------ | ------- | --------------------------------- |
| category   | string | null    | filter by category slug           |
| period     | string | "today" | "today" / "week" / "trending"     |
| page       | int    | 1       |                                   |
| page_size  | int    | 20      | max 50                            |

Response `200`:

```json
{
  "data": [
    {
      "id": "uuid",
      "title": "OpenAI releases GPT-6",
      "summary": "OpenAI vừa ra mắt GPT-6 với khả năng...",
      "category": { "slug": "technology", "name": "Công nghệ", "icon": "💻" },
      "importance_score": 42.5,
      "article_count": 12,
      "sources": ["VNExpress", "GenK", "Tinhte"],
      "thumbnail_url": "https://...",
      "first_seen_at": "2024-01-15T08:00:00Z",
      "last_updated_at": "2024-01-15T18:30:00Z"
    }
  ],
  "pagination": {
    "page": 1,
    "page_size": 20,
    "total": 87
  }
}
```

---

#### GET /events/:id — Event Detail

Response `200`:

```json
{
  "id": "uuid",
  "title": "OpenAI releases GPT-6",
  "summary": "...",
  "category": { "slug": "technology", "name": "Công nghệ" },
  "importance_score": 42.5,
  "article_count": 12,
  "first_seen_at": "2024-01-15T08:00:00Z",
  "last_updated_at": "2024-01-15T18:30:00Z",
  "articles": [
    {
      "id": "uuid",
      "title": "...",
      "summary": "...",
      "source": { "name": "VNExpress", "slug": "vnexpress" },
      "url": "https://...",
      "thumbnail_url": "https://...",
      "published_at": "2024-01-15T10:00:00Z"
    }
  ],
  "sources": [
    { "name": "VNExpress", "article_count": 3 },
    { "name": "GenK", "article_count": 2 }
  ],
  "related_events": [
    { "id": "uuid", "title": "...", "article_count": 5 }
  ]
}
```

---

#### GET /events/:id/timeline — Event Timeline

Response `200`:

```json
{
  "event_id": "uuid",
  "entries": [
    {
      "id": "uuid",
      "label": "Leak appears",
      "occurred_at": "2024-01-15T08:00:00Z",
      "article": {
        "id": "uuid",
        "title": "...",
        "source": "VNExpress",
        "url": "https://..."
      }
    },
    {
      "id": "uuid",
      "label": "Official announcement",
      "occurred_at": "2024-01-15T10:00:00Z",
      "article": { ... }
    }
  ]
}
```

---

### 3.2 Search

#### GET /search

Query params:

| Param  | Type   | Required | Description     |
| ------ | ------ | -------- | --------------- |
| q      | string | yes      | search query    |
| type   | string | no       | "events" / "articles" (default: "events") |
| page   | int    | no       | default 1       |

Response `200`:

```json
{
  "query": "GPT-6",
  "type": "events",
  "data": [
    {
      "id": "uuid",
      "title": "OpenAI releases GPT-6",
      "article_count": 12,
      "last_updated_at": "..."
    }
  ],
  "pagination": { "page": 1, "page_size": 20, "total": 3 }
}
```

---

### 3.3 Categories

#### GET /categories

Response `200`:

```json
[
  { "id": 1, "name": "Công nghệ", "slug": "technology", "icon": "💻" },
  { "id": 2, "name": "Kinh tế", "slug": "economy", "icon": "📈" }
]
```

---

## 4. Service Layer

### 4.1 EventService

```python
class EventService:
    async def get_feed(
        self,
        db: AsyncSession,
        category: str | None,
        period: str,
        page: int,
        page_size: int,
    ) -> tuple[list[Event], int]: ...

    async def get_by_id(self, db: AsyncSession, event_id: UUID) -> Event: ...

    async def get_timeline(self, db: AsyncSession, event_id: UUID) -> list[TimelineEntry]: ...

    async def get_related(self, db: AsyncSession, event_id: UUID, limit: int = 5) -> list[Event]: ...
```

### 4.2 RankingService

Công thức `importance_score`:

```
importance_score =
    (article_count × 2.0)
  + (unique_source_count × 3.0)
  + (source_weight_sum)
  + recency_bonus
```

`recency_bonus`:
- trong 1 giờ qua: +10
- trong 6 giờ qua: +5
- trong 24 giờ qua: +2
- cũ hơn: 0

Cập nhật lại `importance_score` mỗi khi có article mới được cluster vào event.

---

## 5. Crawler System

### 5.1 Source Config

Mỗi source được định nghĩa trong DB (bảng `sources`) và có một Python config class tương ứng:

```python
@dataclass
class SourceConfig:
    slug: str
    rss_urls: list[str]
    crawl_interval_minutes: int
    weight: float = 1.0

SOURCES = [
    SourceConfig(
        slug="vnexpress",
        rss_urls=[
            "https://vnexpress.net/rss/tin-moi-nhat.rss",
            "https://vnexpress.net/rss/khoa-hoc.rss",
        ],
        crawl_interval_minutes=5,
        weight=2.0,
    ),
    SourceConfig(
        slug="tuoitre",
        rss_urls=["https://tuoitre.vn/rss/tin-moi-nhat.rss"],
        crawl_interval_minutes=5,
        weight=2.0,
    ),
    SourceConfig(
        slug="genk",
        rss_urls=["https://genk.vn/feed/"],
        crawl_interval_minutes=15,
        weight=1.5,
    ),
]
```

### 5.2 RSS Crawler Logic

```
1. Fetch RSS feed (feedparser)
2. Với mỗi item:
   a. Kiểm tra URL đã tồn tại trong DB chưa (UNIQUE constraint)
   b. Nếu mới: extract title, summary, thumbnail, published_at
   c. Extract keywords từ title (underthesea hoặc simple tokenizer)
   d. INSERT vào articles với is_clustered = FALSE
3. Trigger clustering pipeline cho các articles mới
```

### 5.3 Duplicate Detection

Ưu tiên theo thứ tự:
1. URL exact match (UNIQUE index)
2. Title hash (normalized, lowercase, strip diacritics) — bắt duplicate khi cùng bài đăng lại

---

## 6. Clustering Engine

### 6.1 Thuật toán Phase 1 (MVP)

```
Input: batch articles có is_clustered = FALSE

Với mỗi article mới:
1. Lấy danh sách events active trong 48h gần nhất
2. Tính similarity score giữa article và mỗi event:
   - title_similarity = jaccard_similarity(keywords(article.title), keywords(event.title))
   - keyword_overlap = |article.keywords ∩ event.keywords| / |article.keywords ∪ event.keywords|
   - score = 0.6 × title_similarity + 0.4 × keyword_overlap
3. Nếu max(score) >= THRESHOLD (0.35):
   - Thêm article vào event đó
   - Cập nhật event.last_updated_at, article_count, importance_score
4. Nếu không có event nào đủ ngưỡng:
   - Tạo event mới từ article này
5. Đánh dấu article.is_clustered = TRUE
```

### 6.2 Keyword Extraction

```python
import re
from collections import Counter

STOPWORDS_VI = {"là", "và", "của", "có", "trong", "với", "cho", "các", ...}

def extract_keywords(title: str) -> list[str]:
    # normalize
    title = title.lower().strip()
    # tokenize (simple split — Phase 2 dùng underthesea)
    tokens = re.findall(r'\w+', title)
    # filter stopwords + short tokens
    keywords = [t for t in tokens if t not in STOPWORDS_VI and len(t) > 2]
    return keywords
```

### 6.3 Jaccard Similarity

```python
def jaccard_similarity(set_a: set[str], set_b: set[str]) -> float:
    if not set_a or not set_b:
        return 0.0
    intersection = len(set_a & set_b)
    union = len(set_a | set_b)
    return intersection / union
```

### 6.4 Timeline Generation

Sau khi cluster, timeline được tạo tự động:
- Sắp xếp articles theo `published_at` ASC
- Label được assign theo rule đơn giản:
  - Article đầu tiên: "First report"
  - Article sau trong 2h: tiêu đề rút gọn
  - Article sau 6h+: "Follow-up"
  - Article có từ "official / chính thức": "Official statement"

---

## 7. Scheduler

Dùng APScheduler với AsyncIOScheduler:

```python
scheduler = AsyncIOScheduler()

# Breaking news sources
scheduler.add_job(crawl_vnexpress, "interval", minutes=5)
scheduler.add_job(crawl_tuoitre, "interval", minutes=5)

# Standard sources
scheduler.add_job(crawl_genk, "interval", minutes=15)
scheduler.add_job(crawl_tinhte, "interval", minutes=15)

# Clustering batch (sau mỗi crawl cycle)
scheduler.add_job(run_clustering_batch, "interval", minutes=5)

# Score recalculation
scheduler.add_job(recalculate_scores, "interval", hours=1)

# Archive old events (> 7 ngày, is_active = FALSE)
scheduler.add_job(archive_old_events, "cron", hour=2, minute=0)
```

---

## 8. Configuration

Dùng `pydantic-settings` để load từ env:

```python
class Settings(BaseSettings):
    DATABASE_URL: str
    REDIS_URL: str = "redis://localhost:6379"
    SECRET_KEY: str
    ACCESS_TOKEN_EXPIRE_MINUTES: int = 60 * 24 * 7

    CLUSTERING_THRESHOLD: float = 0.35
    EVENT_ACTIVE_WINDOW_HOURS: int = 48
    MAX_ARTICLES_PER_EVENT: int = 50

    CORS_ORIGINS: list[str] = ["*"]

    model_config = SettingsConfigDict(env_file=".env")

settings = Settings()
```

---

## 9. Caching Strategy

Redis cache cho:

| Endpoint         | TTL    | Key pattern                     |
| ---------------- | ------ | ------------------------------- |
| GET /events      | 2 min  | `feed:{category}:{period}:{page}` |
| GET /events/:id  | 5 min  | `event:{id}`                    |
| GET /categories  | 1 hour | `categories`                    |
| GET /search      | 1 min  | `search:{hash(q+type+page)}`    |

Invalidate cache khi clustering thêm article mới vào event.

---

## 10. Authentication (Optional MVP)

JWT-based, chỉ cần cho admin endpoints:

```
POST /auth/token          → trả về access_token
GET  /admin/sources       → CRUD sources
POST /admin/sources
PUT  /admin/sources/:id
```

User-facing endpoints đều public (không cần auth).

---

## 11. Performance Targets

| Endpoint         | Target  | Strategy                        |
| ---------------- | ------- | ------------------------------- |
| GET /events      | < 300ms | Redis cache + DB index          |
| GET /events/:id  | < 500ms | Redis cache                     |
| GET /search      | < 500ms | PostgreSQL full-text search     |
| Crawl cycle      | < 10min | Async HTTP + batch insert       |
| Clustering batch | < 30s   | Indexed query + early exit      |

---

## 12. Error Codes

| Code                    | HTTP | Description                    |
| ----------------------- | ---- | ------------------------------ |
| EVENT_NOT_FOUND         | 404  | event không tồn tại            |
| INVALID_CATEGORY        | 400  | category slug không hợp lệ     |
| INVALID_PERIOD          | 400  | period không hợp lệ            |
| SEARCH_QUERY_TOO_SHORT  | 400  | query < 2 ký tự                |
| RATE_LIMIT_EXCEEDED     | 429  | quá nhiều request              |

---

## 13. Deployment

### docker-compose.yml (Development)

```yaml
services:
  api:
    build: .
    ports:
      - "8000:8000"
    env_file: .env
    depends_on:
      - postgres
      - redis

  postgres:
    image: postgres:15-alpine
    environment:
      POSTGRES_DB: rwnews
      POSTGRES_USER: rwnews
      POSTGRES_PASSWORD: secret
    volumes:
      - postgres_data:/var/lib/postgresql/data

  redis:
    image: redis:7-alpine
    volumes:
      - redis_data:/data

volumes:
  postgres_data:
  redis_data:
```

### Production (Single VPS)

```
Nginx (SSL termination)
  → Gunicorn/Uvicorn (4 workers)
    → FastAPI app
      → PostgreSQL (same host)
      → Redis (same host)
```

---

## 14. Database Migrations

```bash
# Tạo migration
alembic revision --autogenerate -m "add sources table"

# Apply
alembic upgrade head

# Rollback
alembic downgrade -1
```

---

## 15. Testing Strategy

| Layer       | Tool                | Coverage target |
| ----------- | ------------------- | --------------- |
| Unit        | pytest              | Services, clustering logic |
| Integration | pytest + testcontainers | API endpoints + real DB |
| Crawler     | pytest + httpx mock | RSS parsing, dedup |

Quan trọng nhất: test clustering engine với các edge case:
- Article giống nhau 100% (dedup)
- Article tương tự nhưng khác event
- Event cũ không được nhận article mới sau 48h
