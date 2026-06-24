from __future__ import annotations

import hashlib
import json
import logging
from typing import Any

import redis.asyncio as redis

from app.config import get_settings

logger = logging.getLogger(__name__)
settings = get_settings()

TTL_FEED = 120
TTL_EVENT = 300
TTL_CATEGORIES = 3600
TTL_SEARCH = 60


class CacheService:
    def __init__(self):
        self._redis: redis.Redis | None = None
        self._available = True

    async def _get_redis(self) -> redis.Redis | None:
        if not self._available:
            return None
        try:
            if self._redis is None:
                self._redis = redis.from_url(settings.REDIS_URL, decode_responses=True)
                await self._redis.ping()
            return self._redis
        except Exception:
            logger.warning("Redis unavailable, falling back to DB")
            self._available = False
            return None

    async def get(self, key: str) -> Any | None:
        r = await self._get_redis()
        if not r:
            return None
        try:
            data = await r.get(key)
            return json.loads(data) if data else None
        except Exception:
            return None

    async def set(self, key: str, value: Any, ttl: int) -> None:
        r = await self._get_redis()
        if not r:
            return
        try:
            await r.setex(key, ttl, json.dumps(value, default=str))
        except Exception:
            pass

    async def delete_pattern(self, pattern: str) -> None:
        r = await self._get_redis()
        if not r:
            return
        try:
            keys = []
            async for key in r.scan_iter(match=pattern):
                keys.append(key)
            if keys:
                await r.delete(*keys)
        except Exception:
            pass

    async def invalidate_feeds(self) -> None:
        await self.delete_pattern("feed:*")
        await self.delete_pattern("event:*")
        await self.delete_pattern("search:*")

    @staticmethod
    def feed_key(category: str | None, period: str, page: int) -> str:
        return f"feed:{category or 'all'}:{period}:{page}"

    @staticmethod
    def event_key(event_id: str) -> str:
        return f"event:{event_id}"

    @staticmethod
    def search_key(query: str, page: int) -> str:
        h = hashlib.md5(query.encode()).hexdigest()[:12]
        return f"search:{h}:{page}"
