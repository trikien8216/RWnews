# RWnews — Intelligent Event-Based News Platform

## Project Vision

RWnews là nền tảng đọc tin tức theo hướng:

* event-centric
* timeline-based
* information compression

Thay vì người dùng phải:

* đọc hàng trăm bài báo
* lặp nội dung
* bị nhiễu thông tin

RWnews sẽ:

* gom các bài báo thành “sự kiện”
* hiển thị diễn biến theo thời gian
* giúp người dùng nắm bắt tình hình chỉ trong vài phút

---

# 1. Product Overview

## Problem Statement

Người dùng hiện nay gặp các vấn đề:

| Problem              | Description                  |
| -------------------- | ---------------------------- |
| Information overload | quá nhiều bài viết           |
| Duplicate news       | nhiều báo viết cùng nội dung |
| Time consuming       | mất nhiều thời gian đọc      |
| Lack of structure    | khó theo dõi diễn biến       |
| No event grouping    | không có khái niệm “sự kiện” |

---

## Solution

RWnews cung cấp:

```text id="8myj0h"
100 bài báo
↓
10 sự kiện
↓
3 phút đọc
```

Thông qua:

* automatic news aggregation
* event clustering
* timeline visualization
* multi-source comparison

---

# 2. Product Goals

## Primary Goals

| Goal                     | Description                  |
| ------------------------ | ---------------------------- |
| Reduce reading time      | giảm thời gian cập nhật tin  |
| Organize information     | tổ chức tin tức theo sự kiện |
| Improve readability      | đọc nhanh, dễ hiểu           |
| Multi-source perspective | nhiều góc nhìn từ nhiều báo  |
| Timeline tracking        | theo dõi diễn biến           |

---

## Non-Goals (MVP)

| Not Included           | Reason      |
| ---------------------- | ----------- |
| AI chatbot             | chưa cần    |
| Social network         | ngoài scope |
| User-generated content | ngoài scope |
| Full article hosting   | legal risk  |
| Realtime streaming     | chưa cần    |

---

# 3. Target Users

## Primary Users

### Busy Professionals

Người:

* ít thời gian
* muốn nắm tình hình nhanh
* không đọc báo liên tục

---

## Secondary Users

| User Type        | Use Case              |
| ---------------- | --------------------- |
| Tech enthusiasts | cập nhật AI/công nghệ |
| Investors        | theo dõi kinh tế      |
| Gamers           | gaming news           |
| Developers       | industry trends       |

---

# 4. Core Features

# 4.1 Event Feed

Hiển thị:

* Today
* This Week
* Trending Events

Ví dụ:

```text id="r52zvl"
🔥 OpenAI releases GPT-6
📈 Bitcoin surges above 120k
🎮 Riot announces Arcane MMO
```

---

# 4.2 Event Detail Page

Mỗi event gồm:

| Component      | Description       |
| -------------- | ----------------- |
| Event summary  | mô tả ngắn        |
| Timeline       | diễn biến         |
| Articles       | danh sách bài báo |
| Sources        | nguồn báo         |
| Related events | sự kiện liên quan |

---

# 4.3 Timeline Engine

Ví dụ:

```text id="0w1vvy"
08:00 — Leak appears
10:00 — Official announcement
13:00 — Market reaction
18:00 — Expert analysis
```

---

# 4.4 Multi-source Aggregation

Một event có thể chứa:

* VNExpress
* Tuổi Trẻ
* GenK
* Tinhte
* Vietnamnet
* CafeF

---

# 4.5 Search

Cho phép tìm:

* event
* keyword
* topic
* company
* people

---

# 5. System Architecture

# High-Level Architecture

```text id="ob53zm"
News Sources
    ↓
Crawler Engine
    ↓
Article Processing
    ↓
Event Clustering
    ↓
PostgreSQL
    ↓
FastAPI Backend
    ↓
Flutter Mobile App
```

---

# 6. Technical Stack

# 6.1 Mobile

| Layer            | Technology |
| ---------------- | ---------- |
| Framework        | Flutter    |
| State Management | Riverpod   |
| Routing          | go_router  |
| Local Cache      | Hive       |
| Networking       | Dio        |

---

# 6.2 Backend

| Layer          | Technology  |
| -------------- | ----------- |
| API Framework  | FastAPI     |
| ORM            | SQLAlchemy  |
| Validation     | Pydantic    |
| Authentication | JWT         |
| Scheduler      | APScheduler |

---

# 6.3 Crawling System

| Component          | Technology            |
| ------------------ | --------------------- |
| Language           | Python                |
| HTML Parser        | BeautifulSoup         |
| RSS Parser         | feedparser            |
| Browser Automation | Playwright (optional) |

---

# 6.4 Database

| Database   | Usage            |
| ---------- | ---------------- |
| PostgreSQL | primary database |
| Redis      | optional cache   |

---

# 7. System Components

# 7.1 Crawler Service

## Responsibilities

* fetch RSS feeds
* extract article metadata
* normalize content
* avoid duplicates

---

## Input

```text id="63ng9s"
RSS feeds
Article URLs
```

---

## Output

```json id="r6w0gn"
{
  "title": "OpenAI releases GPT-6",
  "summary": "...",
  "source": "VNExpress",
  "url": "...",
  "published_at": "..."
}
```

---

# 7.2 Event Clustering Engine

## Responsibilities

* detect similar articles
* group into events
* update existing events

---

## Clustering Strategy (MVP)

### Phase 1

```text id="4ew2dj"
Title similarity
+
Keyword extraction
```

---

## Future Upgrade

### Phase 2

```text id="f4x7c2"
Semantic embedding
+
Vector similarity
```

---

# 7.3 Timeline Engine

## Responsibilities

* sort articles chronologically
* generate event timeline
* identify key updates

---

# 8. Database Design

# 8.1 Articles Table

```sql id="1m8f8d"
CREATE TABLE articles (
    id UUID PRIMARY KEY,
    title TEXT,
    summary TEXT,
    source VARCHAR(50),
    url TEXT UNIQUE,
    thumbnail TEXT,
    published_at TIMESTAMP,
    created_at TIMESTAMP
);
```

---

# 8.2 Events Table

```sql id="08jlwm"
CREATE TABLE events (
    id UUID PRIMARY KEY,
    title TEXT,
    category VARCHAR(50),
    importance_score FLOAT,
    created_at TIMESTAMP,
    updated_at TIMESTAMP
);
```

---

# 8.3 Event Articles Mapping

```sql id="0toz0w"
CREATE TABLE event_articles (
    event_id UUID,
    article_id UUID,
    PRIMARY KEY(event_id, article_id)
);
```

---

# 9. API Design

# Base URL

```text id="klvjl2"
/api/v1
```

---

# 9.1 Get Event Feed

```http id="7kr0o6"
GET /events
```

Response:

```json id="agjlwm"
[
  {
    "id": "123",
    "title": "OpenAI releases GPT-6",
    "article_count": 12
  }
]
```

---

# 9.2 Get Event Detail

```http id="e81o0e"
GET /events/:id
```

---

# 9.3 Get Event Timeline

```http id="2isj0q"
GET /events/:id/timeline
```

---

# 10. Mobile App Architecture

# Recommended Structure

```text id="mbdgmv"
lib/
 ├── core/
 ├── shared/
 ├── features/
 │    ├── home/
 │    ├── event_detail/
 │    ├── search/
 │    └── settings/
 └── main.dart
```

---

# 11. UI/UX Principles

## Design Philosophy

RWnews tập trung:

* fast scanning
* low cognitive load
* event-first navigation

---

## Key UX Principles

| Principle           | Description         |
| ------------------- | ------------------- |
| Minimal UI          | ít nhiễu            |
| Fast reading        | đọc nhanh           |
| Timeline focus      | tập trung diễn biến |
| Source transparency | rõ nguồn báo        |
| Dark mode support   | đọc ban đêm         |

---

# 12. Infrastructure

# MVP Deployment

## Single VPS Architecture

```text id="fnyav9"
Nginx
 ↓
FastAPI
 ↓
PostgreSQL
```

---

# Recommended VPS

| Provider     | Recommendation |
| ------------ | -------------- |
| Hetzner      | recommended    |
| DigitalOcean | alternative    |

---

# 13. Scheduler Design

Crawler chạy mỗi:

| Source Type     | Frequency |
| --------------- | --------- |
| Breaking news   | 5 phút    |
| Standard news   | 15 phút   |
| Slow categories | 30 phút   |

---

# 14. Ranking System

Event ranking dựa trên:

```text id="y7hrwe"
importance_score =
article_count
+
source_weight
+
recency
```

---

# 15. Security

# MVP Security

| Feature                  | Status      |
| ------------------------ | ----------- |
| HTTPS                    | required    |
| Rate limiting            | recommended |
| JWT auth                 | optional    |
| SQL injection prevention | required    |

---

# 16. Legal Considerations

RWnews:

* KHÔNG lưu full article
* KHÔNG copy nội dung đầy đủ

Chỉ lưu:

* title
* summary
* thumbnail
* source link

Người dùng sẽ:

* redirect tới nguồn báo gốc

---

# 17. Performance Goals

| Metric          | Target    |
| --------------- | --------- |
| Feed load time  | < 1s      |
| Event detail    | < 1.5s    |
| Search response | < 500ms   |
| Crawl delay     | < 10 mins |

---

# 18. MVP Scope

# Included

| Feature        | Status |
| -------------- | ------ |
| RSS crawling   | ✅      |
| Event grouping | ✅      |
| Timeline       | ✅      |
| Search         | ✅      |
| Flutter app    | ✅      |

---

# Excluded

| Feature               | Reason |
| --------------------- | ------ |
| AI summary            | future |
| Recommendation system | future |
| Multi-language        | future |
| Web app               | future |

---

# 19. Future Roadmap

# Phase 2

* semantic embeddings
* AI-generated summaries
* personalized feeds
* trending detection

---

# Phase 3

* realtime event tracking
* multilingual support
* advanced recommendation engine
* social sentiment analysis

---

# 20. Engineering Philosophy

RWnews được xây dựng theo nguyên tắc:

```text id="5ay5vq"
Simple
Maintainable
Scalable
Practical
```

Ưu tiên:

* architecture rõ ràng
* dễ maintain
* low operational cost
* high information value

---

# 21. Final Vision

RWnews không phải:

* một app báo thông thường

RWnews là:

```text id="9gdyie"
An intelligent information compression platform
```

Mục tiêu cuối cùng:

```text id="zvb7r3"
Giúp người dùng hiểu thế giới
mà không cần đọc cả thế giới.
```
