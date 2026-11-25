from datetime import UTC, datetime, timedelta
from secrets import token_bytes
from uuid import uuid4

import httpx
import jwt
import pytest
from fastapi import HTTPException
from pydantic import ValidationError

from app.auth.identity import verify_token
from app.auth.models import Registration
from app.config import Settings

ORIGIN = "http://localhost:55431"
SUBJECT = str(uuid4())


def session(**changes) -> str:
    now = datetime.now(UTC)
    claims = dict(
        sub=SUBJECT,
        role="authenticated",
        aud="authenticated",
        iss=ORIGIN + "/auth/v1",
        exp=now + timedelta(minutes=5),
        iat=now,
    )
    return jwt.encode(claims | changes, token_bytes(32), algorithm="HS256")


@pytest.fixture
def settings() -> Settings:
    return Settings(
        _env_file=None, supabase_url=ORIGIN, supabase_publishable_key="test-only"
    )


@pytest.mark.parametrize(
    "changes",
    [
        {"exp": 1},
        {"aud": "different"},
        {"iss": "https://other.invalid/auth/v1"},
        {"role": "service_role"},
        {"sub": "invalid"},
        {"is_anonymous": True},
        {"nbf": datetime.now(UTC) + timedelta(hours=1)},
    ],
)
def test_claim_policy(settings, changes):
    with pytest.raises(HTTPException) as err:
        verify_token(session(**changes), settings)
    assert err.value.status_code == 401


@pytest.mark.parametrize(
    ("provider_status", "expected"), [(401, 401), (403, 401), (503, 503), (429, 503)]
)
def test_requires_provider_verification(
    monkeypatch, settings, provider_status, expected
):
    monkeypatch.setattr(httpx, "get", lambda *a, **kw: httpx.Response(provider_status))
    with pytest.raises(HTTPException) as err:
        verify_token(session(), settings)
    assert err.value.status_code == expected


def test_subject_must_match_provider(monkeypatch, settings):
    monkeypatch.setattr(
        httpx, "get", lambda *a, **kw: httpx.Response(200, json={"id": str(uuid4())})
    )
    with pytest.raises(HTTPException) as err:
        verify_token(session(), settings)
    assert err.value.status_code == 401


def test_unsupported_algorithm(settings):
    token = jwt.encode({"sub": SUBJECT}, token_bytes(64), algorithm="HS512")
    with pytest.raises(HTTPException) as err:
        verify_token(token, settings)
    assert err.value.status_code == 401


def test_unreadable_auth_response(monkeypatch, settings):
    monkeypatch.setattr(httpx, "get", lambda *a, **kw: httpx.Response(200, text=""))
    with pytest.raises(HTTPException) as err:
        verify_token(session(), settings)
    assert err.value.status_code == 503


@pytest.mark.parametrize(
    "extra",
    [
        {"role": "admin"},
        {"actor_id": SUBJECT},
        {"verification_status": "VERIFIED"},
        {"role": "dokter"},
        {"timezone": "Unknown/Place"},
        {"str_number": "123456"},
        {"consent_accepted_at": "2026-01-01T00:00:00"},
    ],
)
def test_registration_schema(extra):
    with pytest.raises(ValidationError):
        Registration.model_validate(
            {
                "role": "anak",
                "name": "Test",
                "phone": "081234567890",
                "consent_accepted_at": datetime.now(UTC),
            }
            | extra
        )
