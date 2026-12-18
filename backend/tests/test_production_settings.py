from fastapi.testclient import TestClient

from app.core.config import Settings


def test_assert_safe_rejects_wildcard_cors_when_debug_is_false():
    settings = Settings(
        debug=False,
        expose_dev_otp=False,
        auto_create_tables=False,
        jwt_secret="x" * 40,
        otp_pepper="y" * 40,
        cors_origins="*",
        otp_provider="mock",
        app_database_url="postgresql+psycopg://cybersense_app:x@localhost:5432/cybersense",
    )
    try:
        settings.assert_safe()
        raise AssertionError("expected RuntimeError")
    except RuntimeError as exc:
        assert "CORS_ORIGINS" in str(exc)


def test_assert_safe_accepts_explicit_cors_when_debug_is_false():
    settings = Settings(
        debug=False,
        expose_dev_otp=False,
        auto_create_tables=False,
        jwt_secret="x" * 40,
        otp_pepper="y" * 40,
        cors_origins="https://app.cybersense.example,https://admin.cybersense.example",
        otp_provider="mock",
        app_database_url="postgresql+psycopg://cybersense_app:x@localhost:5432/cybersense",
    )
    settings.assert_safe()
    assert settings.cors_origin_list() == [
        "https://app.cybersense.example",
        "https://admin.cybersense.example",
    ]


def test_docs_follow_debug_flag():
    from fastapi import FastAPI

    open_app = FastAPI(
        title="open",
        docs_url="/docs",
        redoc_url="/redoc",
        openapi_url="/openapi.json",
    )
    open_client = TestClient(open_app)
    assert open_client.get("/docs").status_code == 200
    assert open_client.get("/openapi.json").status_code == 200

    closed_app = FastAPI(
        title="closed",
        docs_url=None,
        redoc_url=None,
        openapi_url=None,
    )
    closed_client = TestClient(closed_app)
    assert closed_client.get("/docs").status_code == 404
    assert closed_client.get("/redoc").status_code == 404
    assert closed_client.get("/openapi.json").status_code == 404
