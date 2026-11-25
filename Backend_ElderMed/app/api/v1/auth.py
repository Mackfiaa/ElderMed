from uuid import UUID

import psycopg
from fastapi import APIRouter, Depends, Request, Response

from app.auth.identity import Identity, current_identity
from app.auth.models import Registration, UserProfile, Verification
from app.auth.profiles import (
    current_profile,
    profile_db,
    register_profile,
    require_role,
    verify_doctor,
)
from app.responses import ApiResponse

router = APIRouter(tags=["Authentication"])


@router.get("/auth/me")
def me(
    request: Request, profile: UserProfile = Depends(current_profile)
) -> ApiResponse[UserProfile]:
    return ApiResponse(
        code=200, message="OK", data=profile, request_id=request.state.request_id
    )


@router.post(
    "/auth/register-profile",
    status_code=201,
    responses={200: {"model": ApiResponse[UserProfile]}},
)
def register(
    data: Registration,
    request: Request,
    response: Response,
    identity: Identity = Depends(current_identity),
    db: psycopg.Connection = Depends(profile_db, scope="function"),
) -> ApiResponse[UserProfile]:
    profile, created = register_profile(db, identity, data)
    response.status_code = 201 if created else 200
    return ApiResponse(
        code=response.status_code,
        message="Profil terdaftar.",
        data=profile,
        request_id=request.state.request_id,
    )


@router.patch("/admin/users/{id}/verification")
def verification(
    id: UUID,
    data: Verification,
    request: Request,
    admin: UserProfile = Depends(require_role("admin")),
    db: psycopg.Connection = Depends(profile_db, scope="function"),
) -> ApiResponse[UserProfile]:
    profile = verify_doctor(db, admin.id, id, data)
    return ApiResponse(
        code=200,
        message="Status verifikasi tersimpan.",
        data=profile,
        request_id=request.state.request_id,
    )
