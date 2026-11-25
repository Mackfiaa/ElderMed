import json
import logging
from collections.abc import AsyncIterator
from uuid import UUID

import httpx
import pytest
from fastapi import FastAPI
from pydantic import ValidationError

from app.api.v1.router import router
from app.config import Settings
from app.main import create_app
from app.request_logging import logger

pytestmark = pytest.mark.anyio


@pytest.fixture
def anyio_backend() -> str:
    return "asyncio"


@pytest.fixture
def app() -> FastAPI:
    return create_app(Settings(_env_file=None, cors_origins=["http://localhost:3000"]))


@pytest.fixture
async def client(app: FastAPI) -> AsyncIterator[httpx.AsyncClient]:
    async with httpx.AsyncClient(
        transport=httpx.ASGITransport(app=app), base_url="http://test"
    ) as client:
        yield client


async def test_health(client: httpx.AsyncClient) -> None:
    response = await client.get("/health")
    assert response.status_code == 200
    request_id = response.headers["x-request-id"]
    assert UUID(request_id).version == 4
    assert response.json() == {
        "code": 200,
        "message": "OK",
        "data": {"status": "ok"},
        "request_id": request_id,
    }
    assert (await client.get("/health")).headers["x-request-id"] != request_id


async def test_openapi_and_docs(client: httpx.AsyncClient) -> None:
    docs = await client.get("/docs")
    assert docs.status_code == 200
    assert "SwaggerUIBundle" in docs.text and "/openapi.json" in docs.text
    response = await client.get("/openapi.json")
    assert response.status_code == 200
    schema = response.json()
    assert schema["info"]["title"] == "ElderMed API"
    assert schema["paths"].keys() == {
        "/health",
        "/api/v1/auth/me",
        "/api/v1/auth/register-profile",
        "/api/v1/admin/users/{id}/verification",
        "/api/v1/admin/users",
        "/api/v1/admin/users/{id}",
        "/api/v1/admin/audit-logs",
        "/api/v1/admin/partner-hospitals",
        "/api/v1/admin/partner-hospitals/{id}",
        "/api/v1/partner-hospitals",
        "/api/v1/partner-hospitals/{id}",
        "/api/v1/drugs",
        "/api/v1/drugs/{id}",
        "/api/v1/admin/drugs",
        "/api/v1/admin/drugs/{id}",
        "/api/v1/ai/recognize",
        "/api/v1/scans/{id}/confirm",
        "/api/v1/interactions/check",
        "/api/v1/admin/rules",
        "/api/v1/admin/rules/{id}",
        "/api/v1/link-tokens",
        "/api/v1/link-tokens/latest",
        "/api/v1/link-tokens/active",
        "/api/v1/links",
        "/api/v1/links/{id}/consent",
        "/api/v1/admin/links",
        "/api/v1/admin/link-tokens",
        "/api/v1/schedules",
        "/api/v1/schedules/{id}",
        "/api/v1/dose-occurrences",
        "/api/v1/dose-occurrences/{id}/taken",
        "/api/v1/adherence/history",
        "/api/v1/adherence/stats",
        "/api/v1/notifications",
        "/api/v1/notifications/read-all",
        "/api/v1/notifications/{id}/read",
    }
    assert (
        "application/json"
        in schema["paths"]["/health"]["get"]["responses"]["200"]["content"]
    )
    assert router.prefix == "/api/v1"
    public = {"/health", "/api/v1/partner-hospitals", "/api/v1/partner-hospitals/{id}"}
    for path, operations in schema["paths"].items():
        for operation in operations.values():
            if path in public:
                assert not operation.get("security")
            else:
                assert operation["security"] == [{"HTTPBearer": []}]
    validation = schema["paths"]["/api/v1/schedules"]["post"]["responses"]["422"]
    model = validation["content"]["application/json"]["schema"]["$ref"].split("/")[-1]
    assert set(schema["components"]["schemas"][model]["required"]) == {
        "code",
        "message",
        "data",
        "request_id",
    }


@pytest.mark.parametrize(
    ("method", "path", "status"), [("GET", "/missing", 404), ("POST", "/health", 405)]
)
async def test_http_errors(
    client: httpx.AsyncClient, method: str, path: str, status: int
) -> None:
    response = await client.request(method, path)
    body = response.json()
    assert body["code"] == response.status_code == status
    assert body["data"] is None and body["message"]
    assert body["request_id"] == response.headers["x-request-id"]
    if status == 405:
        assert "GET" in response.headers["allow"]


async def test_validation_error(app: FastAPI, client: httpx.AsyncClient) -> None:
    @app.get("/test/number")
    def number(value: int) -> int:
        return value

    response = await client.get("/test/number", params={"value": "private-value"})
    assert response.status_code == response.json()["code"] == 422
    assert response.json()["request_id"] == response.headers["x-request-id"]
    assert "private-value" not in response.text


async def test_server_error_log(
    app: FastAPI, client: httpx.AsyncClient, caplog: pytest.LogCaptureFixture
) -> None:
    @app.get("/test/failure/{item}")
    def failure(item: str) -> None:
        raise RuntimeError(item)

    logger.addHandler(caplog.handler)
    try:
        response = await client.get(
            "/test/failure/private-value", params={"search": "private-query"}
        )
    finally:
        logger.removeHandler(caplog.handler)
    assert response.status_code == response.json()["code"] == 500
    record = next(entry for entry in caplog.records if entry.name == logger.name)
    event = json.loads(record.getMessage())
    assert record.levelno == logging.ERROR
    assert event["status"] == 500 and event["error_type"] == "RuntimeError"
    assert (
        event["request_id"]
        == response.headers["x-request-id"]
        == response.json()["request_id"]
    )
    assert event["route"] == "/test/failure/{item}"
    assert "private-" not in response.text + record.getMessage()


async def test_development_cors(client: httpx.AsyncClient) -> None:
    headers = {
        "Origin": "http://localhost:3000",
        "Access-Control-Request-Method": "GET",
    }
    preflight = await client.options("/health", headers=headers)
    assert preflight.status_code == 200
    assert preflight.headers["access-control-allow-origin"] == headers["Origin"]
    headers["Origin"] = "http://localhost:4000"
    denied = await client.options("/health", headers=headers)
    assert denied.status_code == 400
    assert "access-control-allow-origin" not in denied.headers


def test_settings_from_environment(monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.delenv("ELDERMED_CORS_ORIGINS", raising=False)
    assert not Settings(_env_file=None).cors_origins
    monkeypatch.setenv("ELDERMED_CORS_ORIGINS", '["http://localhost:4567"]')
    assert Settings(_env_file=None).cors_origins[0].port == 4567
    monkeypatch.setenv("ELDERMED_CORS_ORIGINS", '["*"]')
    with pytest.raises(ValidationError):
        Settings(_env_file=None)


def test_invalid_secret_is_redacted_from_startup_error(monkeypatch):
    monkeypatch.setenv("ELDERMED_LINK_TOKEN_KEY", "short-private-value")
    with pytest.raises(ValidationError) as error:
        Settings(_env_file=None)
    assert "link_token_key" in str(error.value)
    assert "short-private-value" not in str(error.value)
