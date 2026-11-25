from typing import Annotated
from uuid import UUID

import psycopg
from fastapi import APIRouter, Depends, Request, Response

from app.auth.models import UserProfile
from app.auth.profiles import profile_db, require_role
from app.linking import service
from app.linking.models import Decision, PatientLink, Redeem, Token
from app.responses import ApiResponse, error_response

router = APIRouter(tags=["Patient linking"])
DB = Annotated[psycopg.Connection, Depends(profile_db, scope="function")]
Patient = Annotated[UserProfile, Depends(require_role("orang_tua"))]
Requester = Annotated[UserProfile, Depends(require_role("anak", "dokter"))]
Participant = Annotated[
    UserProfile, Depends(require_role("orang_tua", "anak", "dokter"))
]
Admin = Annotated[UserProfile, Depends(require_role("admin"))]


@router.post("/link-tokens", status_code=201)
def issue(
    request: Request, response: Response, patient: Patient, db: DB
) -> ApiResponse[Token]:
    response.headers["Cache-Control"] = "no-store"
    token = service.issue(db, request.app.state.settings.link_token_key)
    return ApiResponse(
        code=201,
        message="Kode diterbitkan.",
        data=token,
        request_id=request.state.request_id,
    )


@router.get("/link-tokens/latest")
def latest(request: Request, patient: Patient, db: DB) -> ApiResponse[Token | None]:
    return ApiResponse(
        code=200,
        message="OK",
        data=service.current_token(db, patient.id, active=False),
        request_id=request.state.request_id,
    )


@router.get("/link-tokens/active")
def active(request: Request, patient: Patient, db: DB) -> ApiResponse[Token | None]:
    return ApiResponse(
        code=200,
        message="OK",
        data=service.current_token(db, patient.id, active=True),
        request_id=request.state.request_id,
    )


@router.get("/admin/link-tokens")
def history(request: Request, admin: Admin, db: DB) -> ApiResponse[list[Token]]:
    return ApiResponse(
        code=200,
        message="OK",
        data=service.token_history(db),
        request_id=request.state.request_id,
    )


@router.post(
    "/links",
    status_code=201,
    response_model=ApiResponse[PatientLink],
    responses={409: {"model": ApiResponse[None]}, 429: {"model": ApiResponse[None]}},
)
def redeem(request: Request, data: Redeem, actor: Requester, db: DB):
    result = service.redeem(db, data, request.app.state.settings.link_token_key)
    # Return ordinary responses so the transaction commits the attempt counter.
    if result["result_code"] == 429:
        return error_response(
            request,
            429,
            "Terlalu banyak percobaan. Coba lagi nanti.",
            {"Retry-After": str(result["retry_after"])},
        )
    if result["result_code"] == 409:
        return error_response(request, 409, "Kode atau QR tidak dapat ditukar.")
    return ApiResponse(
        code=201,
        message="Menunggu persetujuan pasien.",
        data=service.get_link(db, result["link_id"]),
        request_id=request.state.request_id,
    )


@router.get("/links")
def my_links(
    request: Request, actor: Participant, db: DB
) -> ApiResponse[list[PatientLink]]:
    return ApiResponse(
        code=200,
        message="OK",
        data=service.links(db),
        request_id=request.state.request_id,
    )


@router.get("/admin/links")
def all_links(request: Request, admin: Admin, db: DB) -> ApiResponse[list[PatientLink]]:
    return ApiResponse(
        code=200,
        message="OK",
        data=service.links(db),
        request_id=request.state.request_id,
    )


@router.patch("/links/{id}/consent")
def consent(
    id: UUID, request: Request, data: Decision, patient: Patient, db: DB
) -> ApiResponse[PatientLink]:
    return ApiResponse(
        code=200,
        message="Persetujuan tautan tersimpan.",
        data=service.decide(db, id, data),
        request_id=request.state.request_id,
    )
