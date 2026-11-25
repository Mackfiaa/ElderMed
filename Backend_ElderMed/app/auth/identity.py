from dataclasses import dataclass
from uuid import UUID

import httpx
import jwt
from fastapi import Depends, HTTPException, Request
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer

from app.config import Settings

bearer = HTTPBearer(auto_error=False)


@dataclass(frozen=True)
class Identity:
    id: UUID
    email: str | None


def unauthorized() -> HTTPException:
    return HTTPException(
        401, "Sesi tidak valid.", headers={"WWW-Authenticate": "Bearer"}
    )


def verify_token(token: str, settings: Settings) -> Identity:
    if not settings.supabase_url or not settings.supabase_publishable_key:
        raise HTTPException(503, "Supabase Auth belum tersedia.")
    issuer = str(settings.supabase_url).rstrip("/") + "/auth/v1"
    try:
        if jwt.get_unverified_header(token).get("alg") not in {
            "RS256",
            "ES256",
            "HS256",
        }:
            raise unauthorized()
        # GoTrue verifies the signature of these same bytes below. Here we additionally
        # enforce ElderMed's claim policy, including project and audience binding.
        claims = jwt.decode(
            token,
            issuer=issuer,
            audience="authenticated",
            options={
                "verify_signature": False,
                "verify_exp": True,
                "verify_iss": True,
                "verify_aud": True,
                "verify_nbf": True,
                "verify_iat": True,
                "require": ["exp", "iss", "aud", "sub", "role"],
            },
        )
        subject = UUID(claims["sub"])
        if claims["role"] != "authenticated" or claims.get("is_anonymous"):
            raise unauthorized()
    except (jwt.PyJWTError, ValueError, TypeError, AttributeError, OverflowError):
        raise unauthorized() from None
    try:
        response = httpx.get(
            issuer + "/user",
            headers={
                "apikey": settings.supabase_publishable_key.get_secret_value(),
                "Authorization": "Bearer " + token,
            },
            timeout=5,
            follow_redirects=False,
        )
    except httpx.RequestError:
        raise HTTPException(503, "Supabase Auth tidak terjangkau.") from None
    if response.status_code in {401, 403}:
        raise unauthorized()
    if response.status_code != 200:
        raise HTTPException(503, "Supabase Auth tidak tersedia.")
    try:
        user = response.json()
        if not isinstance(user, dict) or not isinstance(user.get("id"), str):
            raise ValueError("Invalid Auth user response")
    except ValueError:
        raise HTTPException(503, "Respons Supabase Auth tidak valid.") from None
    if user.get("id") != str(subject) or user.get("is_anonymous"):
        raise unauthorized()
    return Identity(
        subject, user.get("email") if user.get("email_confirmed_at") else None
    )


def current_identity(
    request: Request, credentials: HTTPAuthorizationCredentials | None = Depends(bearer)
) -> Identity:
    if credentials is None:
        raise unauthorized()
    return verify_token(credentials.credentials, request.app.state.settings)
