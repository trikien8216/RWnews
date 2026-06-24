# RWnews

Intelligent event-based news platform — aggregates articles from Vietnamese news sources into events with timelines.

## Project structure

```
RWnews/
├── backend/          # FastAPI + PostgreSQL + Redis
├── mobile/           # Flutter app
├── doc.md            # Product overview
├── doc_backend.md    # Backend technical spec
├── doc_mobile.md     # Mobile technical spec
└── doc_checklist.md  # Production readiness checklist
```

## Prerequisites

- Python 3.11+
- Docker & Docker Compose
- Flutter 3.22+ (for mobile)
- PostgreSQL 15+ and Redis 7+ (or use Docker Compose)

## Quick start — Backend

```bash
cd backend
cp ../.env.example ../.env
# Edit .env with your values

# Start PostgreSQL + Redis
docker compose up -d postgres redis

# Install dependencies
python -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt

# Run migrations
alembic upgrade head

# Start API server
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

API docs: http://localhost:8000/docs

## Quick start — Mobile

```bash
cd mobile
flutter pub get
dart run build_runner build --delete-conflicting-outputs

# Android emulator (API at host localhost)
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1

# iOS simulator
flutter run --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1
```

## Run tests

```bash
# Backend
cd backend && pytest

# Mobile
cd mobile && flutter test
```

## Docker (full stack)

```bash
cd backend
docker compose up --build
```

## Documentation

See `doc_checklist.md` for the full production readiness checklist.
