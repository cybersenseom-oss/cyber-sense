import logging
import sys
from contextlib import asynccontextmanager

from fastapi import FastAPI, Request
from fastapi.exceptions import RequestValidationError
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from starlette.exceptions import HTTPException as StarletteHTTPException

from app.api.v1.audit import router as audit_router
from app.api.v1.gmail import router as gmail_router
from app.api.v1.guests import router as guest_router
from app.api.v1.intel import router as intel_router
from app.api.v1.routes import router
from app.api.v1.scans import router as scan_router
from app.api.v1.security_news import router as security_news_router
from app.api.v1.tips import router as tips_router
from app.core.config import settings
from app.core.database import SessionLocal
from app.core.errors import AppError
from app.core.logging import configure_logging
from app.core.request_context import get_request_id
from app.middleware import RateLimitMiddleware, RequestContextMiddleware, SecurityHeadersMiddleware
from app.models import entities as _entities  # noqa: F401
from app.services.accounts import seed
from app.services.guests import GuestService

_SECURITY_APP_CODES = frozenset(
    {
        "INVALID_CREDENTIALS",
        "UNAUTHORIZED",
        "FORBIDDEN",
        "ACCOUNT_BANNED",
        "ACCOUNT_INACTIVE",
        "OTP_INVALID",
        "OTP_EXPIRED",
        "OTP_LOCKED",
        "ACCOUNT_LOCKED",
        "SESSION_EXPIRED",
        "RESEND_COOLDOWN",
        "RESEND_LIMIT",
        "RATE_LIMITED",
        "CONSENT_REQUIRED",
    }
)

settings.assert_safe()
configure_logging(debug=settings.debug)
logger = logging.getLogger("cybersense.app")

_docs = "/docs" if settings.debug else None
_redoc = "/redoc" if settings.debug else None
_openapi = "/openapi.json" if settings.debug else None


def _run_startup() -> None:
    from app.core.database import engine
    from app.core.schema_compat import SchemaCompatibilityError, check_schema_compatibility

    # Names only — never secret values.
    settings.log_integration_status()

    # Schema changes belong to Alembic with DATABASE_URL. The API process uses the
    # limited role and must never create or alter tables, even if the flag is set.
    if settings.auto_create_tables:
        if not settings.debug:
            raise RuntimeError(
                "AUTO_CREATE_TABLES cannot be enabled when DEBUG=false. "
                "Apply schema changes with Alembic using DATABASE_URL."
            )
        if "pytest" not in sys.modules:
            raise RuntimeError(
                "AUTO_CREATE_TABLES is not allowed for the API process. "
                "Apply schema changes with Alembic using DATABASE_URL. "
                "Set AUTO_CREATE_TABLES=false."
            )

    # Refuse to run against an older schema (e.g. 008 without erasure/outbox objects).
    # Skip under pytest so unit suites can control their own fixtures.
    if "pytest" not in sys.modules:
        try:
            check_schema_compatibility(engine)
        except SchemaCompatibilityError:
            raise

    if settings.intel_sync_enabled and "pytest" not in sys.modules:
        from app.services.intel.scheduler import start_scheduler

        start_scheduler()
    if settings.seed_on_startup:
        db = SessionLocal()
        try:
            seed(db)
            GuestService(db).expire_due()
        finally:
            db.close()


@asynccontextmanager
async def lifespan(_app: FastAPI):
    _run_startup()
    try:
        yield
    finally:
        if settings.intel_sync_enabled and "pytest" not in sys.modules:
            from app.services.intel.scheduler import stop_scheduler

            stop_scheduler()


app = FastAPI(
    title="Cyber Sense",
    version="1.0.0",
    description="Accounts, sessions, and role-based access for Cyber Sense.",
    docs_url=_docs,
    redoc_url=_redoc,
    openapi_url=_openapi,
    lifespan=lifespan,
)
origins = settings.cors_origin_list()
# Middleware order: last added runs first on the request.
app.add_middleware(SecurityHeadersMiddleware)
app.add_middleware(RateLimitMiddleware)
app.add_middleware(RequestContextMiddleware)
app.add_middleware(
    CORSMiddleware,
    allow_origins=origins,
    allow_credentials=origins != ["*"],
    allow_methods=["*"],
    allow_headers=["*"],
    expose_headers=["X-Request-ID"],
)
app.include_router(router, prefix="/api/v1")
app.include_router(scan_router, prefix="/api/v1")
app.include_router(guest_router, prefix="/api/v1")
app.include_router(intel_router, prefix="/api/v1")
app.include_router(security_news_router, prefix="/api/v1")
app.include_router(security_news_router, prefix="/api")
app.include_router(tips_router, prefix="/api/v1")
app.include_router(audit_router, prefix="/api/v1")
app.include_router(gmail_router, prefix="/api/v1")
app.include_router(gmail_router, prefix="/api")


def _client_http_message(status_code: int) -> tuple[str, str]:
    """Generic client envelope for Starlette/FastAPI HTTPException."""
    mapping = {
        401: ("UNAUTHORIZED", "Authentication required"),
        403: ("FORBIDDEN", "Access denied"),
        404: ("NOT_FOUND", "Not found"),
        405: ("METHOD_NOT_ALLOWED", "Method not allowed"),
        409: ("CONFLICT", "Request conflict"),
        429: ("RATE_LIMITED", "Too many requests. Wait and try again."),
    }
    if status_code in mapping:
        return mapping[status_code]
    if status_code >= 500:
        return ("INTERNAL", "Something went wrong")
    return (f"HTTP_{status_code}", "Request could not be completed")


@app.exception_handler(AppError)
def app_error(request: Request, exc: AppError) -> JSONResponse:
    level = logging.WARNING if exc.code in _SECURITY_APP_CODES else logging.INFO
    logger.log(
        level,
        "app_error code=%s status=%s path=%s method=%s",
        exc.code,
        exc.status_code,
        request.url.path,
        request.method,
        extra={
            "error_category": exc.code,
            "status_code": exc.status_code,
            "path": request.url.path,
            "method": request.method,
        },
    )
    return JSONResponse(
        status_code=exc.status_code,
        content={"detail": {"code": exc.code, "message": exc.message, **exc.extra}},
        headers={"X-Request-ID": get_request_id() or ""},
    )


@app.exception_handler(StarletteHTTPException)
def http_error(request: Request, exc: StarletteHTTPException) -> JSONResponse:
    code, message = _client_http_message(exc.status_code)
    logger.warning(
        "http_error status=%s path=%s method=%s",
        exc.status_code,
        request.url.path,
        request.method,
        extra={
            "error_category": code,
            "status_code": exc.status_code,
            "path": request.url.path,
            "method": request.method,
        },
    )
    return JSONResponse(
        status_code=exc.status_code,
        content={"detail": {"code": code, "message": message}},
        headers={"X-Request-ID": get_request_id() or ""},
    )


@app.exception_handler(RequestValidationError)
def validation_error(request: Request, exc: RequestValidationError) -> JSONResponse:
    logger.info(
        "validation_error path=%s method=%s",
        request.url.path,
        request.method,
        extra={
            "error_category": "VALIDATION",
            "status_code": 422,
            "path": request.url.path,
            "method": request.method,
            "error_count": len(exc.errors()),
        },
    )
    return JSONResponse(
        status_code=422,
        content={"detail": {"code": "VALIDATION", "message": "Check the submitted fields"}},
        headers={"X-Request-ID": get_request_id() or ""},
    )


@app.exception_handler(Exception)
def unhandled_error(request: Request, exc: Exception) -> JSONResponse:
    logger.exception(
        "unhandled_error path=%s method=%s",
        request.url.path,
        request.method,
        extra={
            "error_category": "INTERNAL",
            "status_code": 500,
            "path": request.url.path,
            "method": request.method,
            "exc_type": type(exc).__name__,
        },
    )
    return JSONResponse(
        status_code=500,
        content={"detail": {"code": "INTERNAL", "message": "Something went wrong"}},
        headers={"X-Request-ID": get_request_id() or ""},
    )

