from __future__ import annotations

import json
import logging
from datetime import datetime, timezone

from app.services.cache_service import CacheService

logger = logging.getLogger(__name__)

_METRICS_REQUESTS = "metrics:requests:total"
_METRICS_ERRORS = "metrics:errors:total"
_METRICS_RESPONSE_TIMES = "metrics:response_times"
_CRAWLER_LAST_RUN = "crawler:last_run"
_MAX_SAMPLES = 500


class MetricsService:
    def __init__(self) -> None:
        self._cache = CacheService()
        self._memory: dict[str, int | list[float]] = {
            "requests": 0,
            "errors": 0,
            "response_times": [],
        }

    async def record_request(self, path: str, status_code: int, response_time_ms: float) -> None:
        is_error = status_code >= 500
        r = await self._cache._get_redis()

        if r:
            try:
                pipe = r.pipeline()
                pipe.incr(_METRICS_REQUESTS)
                if is_error:
                    pipe.incr(_METRICS_ERRORS)
                pipe.lpush(_METRICS_RESPONSE_TIMES, response_time_ms)
                pipe.ltrim(_METRICS_RESPONSE_TIMES, 0, _MAX_SAMPLES - 1)
                await pipe.execute()
                return
            except Exception:
                logger.debug("Redis metrics unavailable, using memory")

        self._memory["requests"] = int(self._memory["requests"]) + 1
        if is_error:
            self._memory["errors"] = int(self._memory["errors"]) + 1
        times = self._memory["response_times"]
        if isinstance(times, list):
            times.append(response_time_ms)
            if len(times) > _MAX_SAMPLES:
                self._memory["response_times"] = times[-_MAX_SAMPLES:]

        logger.info(
            json.dumps(
                {
                    "event": "request_metrics",
                    "path": path,
                    "status_code": status_code,
                    "response_time_ms": round(response_time_ms, 2),
                }
            )
        )

    async def record_crawler_run(self) -> None:
        now = datetime.now(timezone.utc).isoformat()
        r = await self._cache._get_redis()
        if r:
            try:
                await r.set(_CRAWLER_LAST_RUN, now)
                return
            except Exception:
                pass
        self._memory["crawler_last_run"] = now  # type: ignore[assignment]

    async def get_snapshot(self) -> dict:
        r = await self._cache._get_redis()
        requests = errors = 0
        response_times: list[float] = []
        crawler_last_run: str | None = None

        if r:
            try:
                requests = int(await r.get(_METRICS_REQUESTS) or 0)
                errors = int(await r.get(_METRICS_ERRORS) or 0)
                raw_times = await r.lrange(_METRICS_RESPONSE_TIMES, 0, -1)
                response_times = [float(t) for t in raw_times]
                crawler_last_run = await r.get(_CRAWLER_LAST_RUN)
            except Exception:
                pass

        if not response_times and isinstance(self._memory.get("response_times"), list):
            response_times = list(self._memory["response_times"])  # type: ignore[arg-type]
            requests = int(self._memory.get("requests", 0))
            errors = int(self._memory.get("errors", 0))
            crawler_last_run = self._memory.get("crawler_last_run")  # type: ignore[assignment]

        avg_ms = sum(response_times) / len(response_times) if response_times else 0.0
        p95_ms = 0.0
        if response_times:
            sorted_times = sorted(response_times)
            idx = int(len(sorted_times) * 0.95) - 1
            p95_ms = sorted_times[max(0, idx)]

        error_rate = (errors / requests * 100) if requests else 0.0

        return {
            "requests_total": requests,
            "errors_total": errors,
            "error_rate_percent": round(error_rate, 2),
            "response_time_avg_ms": round(avg_ms, 2),
            "response_time_p95_ms": round(p95_ms, 2),
            "crawler_last_run": crawler_last_run,
        }
