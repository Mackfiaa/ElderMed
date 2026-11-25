from typing import Annotated
from uuid import UUID

import psycopg
from fastapi import APIRouter, Depends, Request, Response

from app.auth.models import UserProfile
from app.auth.profiles import profile_db, require_patient_access, require_role
from app.interactions import rules
from app.interactions.engine import evaluate
from app.interactions.models import (
    CheckInput,
    CheckResult,
    CreateRule,
    Rule,
    UpdateRule,
)
from app.responses import ApiResponse
from app.scans.events import check_access

router = APIRouter(tags=["Drug interactions"])
DB = Annotated[psycopg.Connection, Depends(profile_db, scope="function")]
Admin = Annotated[UserProfile, Depends(require_role("admin"))]
CheckActor = Annotated[
    UserProfile, Depends(require_role("dokter", "orang_tua", "anak"))
]


@router.post("/interactions/check")
def check(
    data: CheckInput, request: Request, actor: CheckActor, db: DB
) -> ApiResponse[CheckResult]:
    if actor.role == "dokter":
        require_patient_access(data.patient_id, actor, db)
    else:
        check_access(db, data.patient_id)
    result = evaluate(data, rules.matched_rules(db, data))
    return ApiResponse(
        code=200,
        message="Pemeriksaan selesai.",
        data=result,
        request_id=request.state.request_id,
    )


@router.get("/admin/rules")
def list_rules(request: Request, actor: Admin, db: DB) -> ApiResponse[list[Rule]]:
    return ApiResponse(
        code=200,
        message="OK",
        data=rules.list_rules(db),
        request_id=request.state.request_id,
    )


@router.post("/admin/rules", status_code=201)
def create(
    data: CreateRule, request: Request, actor: Admin, db: DB
) -> ApiResponse[Rule]:
    return ApiResponse(
        code=201,
        message="Aturan dibuat.",
        data=rules.write_rule(db, actor.id, data),
        request_id=request.state.request_id,
    )


@router.patch("/admin/rules/{id}")
def update(
    id: UUID, data: UpdateRule, request: Request, actor: Admin, db: DB
) -> ApiResponse[Rule]:
    return ApiResponse(
        code=200,
        message="Aturan diperbarui.",
        data=rules.write_rule(db, actor.id, data, id),
        request_id=request.state.request_id,
    )


@router.delete("/admin/rules/{id}", status_code=204)
def archive(id: UUID, actor: Admin, db: DB) -> Response:
    rules.archive_rule(db, actor.id, id)
    return Response(status_code=204)
