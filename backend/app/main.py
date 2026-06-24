from __future__ import annotations

import logging
import time
import traceback
from contextlib import asynccontextmanager

from fastapi import FastAPI, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from slowapi import Limiter, _rate_limit_exceeded_handler
from slowapi.errors import RateLimitExceeded
from slowapi.util import get_remote_address
from sqlalchemy import text

from app.api.v1.router import api_router
from app.config import get_settings
from app.core.exceptions import AppException, app_exception_handler
from app.core.middleware import HTTPSRedirectMiddleware
from app.crawler.manager import setup_scheduler
from app.database import engine
from app.services.cache_service import CacheService
from app.services.metrics_service import MetricsService

settings = get_settings()

logging.basicConfig(
    level=getattr(logging, settings.LOG_LEVEL.upper(), logging.INFO),
    format='{"level":"%(levelname)s","message":"%(message)s","logger":"%(name)s"}',
)
logger = logging.getLogger("rwnews")

limiter = Limiter(key_func=get_remote_address, default_limits=[f"{settings.RATE_LIMIT_PER_MINUTE}/minute"])


@asynccontextmanager
async def lifespan(app: FastAPI):
    if settings.ENVIRONMENT != "test":
        setup_scheduler()
    yield


app = FastAPI(title="RWnews API", version="1.0.0", lifespan=lifespan)
app.state.limiter = limiter
app.add_exception_handler(RateLimitExceeded, _rate_limit_exceeded_handler)
app.add_exception_handler(AppException, app_exception_handler)

app.add_middleware(HTTPSRedirectMiddleware)
app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.cors_origins_list if settings.ENVIRONMENT == "production" else settings.cors_origins_list,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


@app.middleware("http")
async def request_logging_middleware(request: Request, call_next):
    start = time.perf_counter()
    response = await call_next(request)
    elapsed_ms = (time.perf_counter() - start) * 1000
    path = request.url.path
    status = response.status_code

    if not path.startswith("/docs") and path != "/openapi.json":
        await MetricsService().record_request(path, status, elapsed_ms)

    logger.info(
        '{"event":"http_request","method":"%s","path":"%s","status_code":%d,"response_time_ms":%.2f}',
        request.method,
        path,
        status,
        elapsed_ms,
    )
    return response


@app.exception_handler(Exception)
async def global_exception_handler(request: Request, exc: Exception):
    logger.error("Unhandled exception: %s\n%s", exc, traceback.format_exc())
    return JSONResponse(
        status_code=500,
        content={
            "error": {
                "code": "INTERNAL_ERROR",
                "message": "An internal error occurred",
                "detail": None,
            }
        },
    )


@app.get("/health")
async def health():
    db_status = "ok"
    redis_status = "ok"
    crawler_status = "unknown"

    try:
        async with engine.connect() as conn:
            await conn.execute(text("SELECT 1"))
    except Exception:
        db_status = "error"

    try:
        cache = CacheService()
        r = await cache._get_redis()
        if r is None:
            redis_status = "unavailable"
    except Exception:
        redis_status = "error"

    metrics = await MetricsService().get_snapshot()
    last_run = metrics.get("crawler_last_run")
    if last_run:
        from datetime import datetime, timedelta, timezone

        try:
            last_dt = datetime.fromisoformat(last_run.replace("Z", "+00:00"))
            age = datetime.now(timezone.utc) - last_dt
            crawler_status = "ok" if age < timedelta(minutes=30) else "stale"
        except ValueError:
            crawler_status = "unknown"
    else:
        crawler_status = "never_run"

    overall = "ok" if db_status == "ok" and crawler_status != "stale" else "degraded"
    if db_status == "error":
        overall = "error"

    return {
        "status": overall,
        "db": db_status,
        "redis": redis_status,
        "crawler": crawler_status,
        "crawler_last_run": last_run,
    }


app.include_router(api_router, prefix="/api/v1")
