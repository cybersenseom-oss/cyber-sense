"""Simple in-process rate limiting for sensitive and general API routes.

Multi-worker deployments need a shared store; this protects a single API process
and complements the existing OTP IP counters in the database.
"""

from __future__ import annotations

import logging
import time
from collections import defaultdict, deque
from threading import Lock
from typing import Deque, Dict, Tuple

from starlette.middleware.base import BaseHTTPMiddleware
from starlette.requests import Request
from starlette.responses import JSONResponse, Response

from app.core.config import settings

logger = logging.getLogger("cybersense.rate_limit")

# path prefix -> (max_requests, window_seconds) overrides for auth-ish routes
_STRICT_PREFIXES = (
    "/api/v1/auth/login",
    "/api/v1/auth/register",
    "/api/v1/auth/verify-otp",
    "/api/v1/auth/resend-otp",
    "/api/v1/auth/forgot-password",
    "/api/v1/auth/reset-password",
    "/api/v1/auth/refresh",
    "/api/v1/auth/biometric/login",
    "/api/v1/auth/biometric/enable",
    "/api/v1/guests",
)


class RateLimitMiddleware(BaseHTTPMiddleware):
    def __init__(self, app) -> None:
        super().__init__(app)
        self._events: Dict[Tuple[str, str], Deque[float]] = defaultdict(deque)
        self._lock = Lock()

    async def dispatch(self, request: Request, call_next) -> Response:
        if not settings.rate_limit_enabled:
            return await call_next(request)
        path = request.url.path
        if path in {"/api/v1/health", "/health"} or request.method == "OPTIONS":
            return await call_next(request)
        if not path.startswith("/api"):
            return await call_next(request)

        client = request.client.host if request.client else "unknown"
        limit, window = self._limits_for(path)
        key = (client, "strict" if self._is_strict(path) else "general")
        now = time.monotonic()
        with self._lock:
            bucket = self._events[key]
            while bucket and now - bucket[0] > window:
                bucket.popleft()
            if len(bucket) >= limit:
                retry_after = max(1, int(window - (now - bucket[0])))
                bucket_kind = "strict" if self._is_strict(path) else "general"
                logger.warning(
                    "rate_limited path=%s method=%s kind=%s",
                    path,
                    request.method,
                    bucket_kind,
                    extra={
                        "error_category": "RATE_LIMITED",
                        "status_code": 429,
                        "path": path,
                        "method": request.method,
                        "limit_kind": bucket_kind,
                        "retry_after": retry_after,
                    },
                )
                return JSONResponse(
                    status_code=429,
                    content={
                        "detail": {
                            "code": "RATE_LIMITED",
                            "message": "Too many requests. Wait and try again.",
                            "retry_after": retry_after,
                        }
                    },
                    headers={"Retry-After": str(retry_after)},
                )
            bucket.append(now)

        return await call_next(request)

    def _is_strict(self, path: str) -> bool:
        return any(path.startswith(prefix) for prefix in _STRICT_PREFIXES)

    def _limits_for(self, path: str) -> Tuple[int, int]:
        if self._is_strict(path):
            return settings.rate_limit_auth_max, settings.rate_limit_auth_window_seconds
        return settings.rate_limit_max, settings.rate_limit_window_seconds
