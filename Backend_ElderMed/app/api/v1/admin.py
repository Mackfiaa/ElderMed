from typing import Annotated
from uuid import UUID

import psycopg
from fastapi import APIRouter, Depends, HTTPException, Query, Request, Response

from app.admin.models import (
    AuditLog,
    CreateHospital,
    CreateUser,
    Hospital,
    UpdateHospital,
    UpdateUser,
)
from app.admin.service import audit, insert, update, write_user
from app.auth.models import Role, UserProfile
from app.auth.profiles import directory_db, profile_db, require_role
from app.responses import ApiResponse

router = APIRouter(
    prefix="/admin",
    tags=["Administration"],
    dependencies=[Depends(require_role("admin"))],
)
directory = APIRouter(tags=["Partner hospitals"])
DB = Annotated[psycopg.Connection, Depends(profile_db, scope="function")]
PublicDB = Annotated[psycopg.Connection, Depends(directory_db, scope="function")]
Search = Annotated[str, Query(pattern=r"^[^\x00]*$")]


def reply(request, data, code=200):
    return ApiResponse(
        code=code, message="OK", data=data, request_id=request.state.request_id
    )


@router.get("/users")
def users(
    request: Request, db: DB, role: Role | None = None
) -> ApiResponse[list[UserProfile]]:
    rows = db.execute(
        """select p.*,to_jsonb(c)-'doctor_role' as doctor_credential
        from public.profiles p left join public.doctor_credentials c on c.user_id=p.id
        where (%s::public.eldermed_role is null or p.role=%s)
        order by lower(p.name),p.id""",
        (role, role),
    )
    return reply(request, [UserProfile.model_validate(row) for row in rows])


@router.post("/users", status_code=201)
def create_user(data: CreateUser, request: Request, db: DB) -> ApiResponse[UserProfile]:
    return reply(request, write_user(db, request.app.state.settings, data), 201)


@router.patch("/users/{id}")
def edit_user(
    id: UUID, data: UpdateUser, request: Request, db: DB
) -> ApiResponse[UserProfile]:
    return reply(request, write_user(db, request.app.state.settings, data, id))


@router.delete("/users/{id}", status_code=204)
def deactivate_user(id: UUID, request: Request, db: DB) -> Response:
    write_user(db, request.app.state.settings, UpdateUser(is_active=False), id)
    return Response(status_code=204)


@router.get("/audit-logs")
def audit_logs(
    request: Request, db: DB, entity: Search | None = None
) -> ApiResponse[list[AuditLog]]:
    rows = db.execute(
        """select * from public.audit_logs where (%s::text is null or entity=%s)
                       order by timestamp desc,id desc""",
        (entity, entity),
    )
    return reply(request, [AuditLog.model_validate(row) for row in rows])


def hospitals(db, query, public):
    rows = db.execute(
        """select * from public.partner_hospitals
        where (not %(public)s or is_verified_partner) and
          (strpos(lower(name),lower(%(q)s))>0 or strpos(lower(city),lower(%(q)s))>0
           or exists(select from unnest(specialties) s
                     where strpos(lower(s),lower(%(q)s))>0))
        order by lower(name),id""",
        {"public": public, "q": query.strip()},
    )
    return [Hospital.model_validate(row) for row in rows]


@directory.get("/partner-hospitals")
def public_hospitals(
    request: Request, db: PublicDB, query: Search = ""
) -> ApiResponse[list[Hospital]]:
    return reply(request, hospitals(db, query, True))


@directory.get("/partner-hospitals/{id}")
def public_hospital(id: UUID, request: Request, db: PublicDB) -> ApiResponse[Hospital]:
    row = db.execute(
        "select * from public.partner_hospitals where id=%s and is_verified_partner",
        (id,),
    ).fetchone()
    if not row:
        raise HTTPException(404, "RS mitra tidak ditemukan.")
    return reply(request, Hospital.model_validate(row))


@router.get("/partner-hospitals")
def all_hospitals(
    request: Request, db: DB, query: Search = ""
) -> ApiResponse[list[Hospital]]:
    return reply(request, hospitals(db, query, False))


@router.post("/partner-hospitals", status_code=201)
def create_hospital(
    data: CreateHospital, request: Request, db: DB
) -> ApiResponse[Hospital]:
    row = insert(db, "partner_hospitals", data.model_dump())
    audit(db, "CREATE_HOSPITAL", "partner_hospitals", row["id"])
    return reply(request, Hospital.model_validate(row), 201)


@router.patch("/partner-hospitals/{id}")
def edit_hospital(
    id: UUID, data: UpdateHospital, request: Request, db: DB
) -> ApiResponse[Hospital]:
    row = db.execute(
        "select * from public.partner_hospitals where id=%s for update", (id,)
    ).fetchone()
    if not row:
        raise HTTPException(404, "RS tidak ditemukan.")
    old = Hospital.model_validate(row)
    changes = {
        k: v
        for k, v in data.model_dump(exclude_unset=True).items()
        if getattr(old, k) != v
    }
    if changes:
        row = update(db, "partner_hospitals", "id", id, changes)
        audit(
            db, "UPDATE_HOSPITAL", "partner_hospitals", id, ", ".join(sorted(changes))
        )
    return reply(request, Hospital.model_validate(row))


@router.delete("/partner-hospitals/{id}", status_code=204)
def delete_hospital(id: UUID, db: DB) -> Response:
    try:
        deleted = db.execute(
            "delete from public.partner_hospitals where id=%s returning id", (id,)
        ).fetchone()
    except psycopg.errors.ForeignKeyViolation:
        raise HTTPException(409, "RS masih dirujuk oleh kredensial dokter.") from None
    if not deleted:
        raise HTTPException(404, "RS tidak ditemukan.")
    audit(db, "DELETE_HOSPITAL", "partner_hospitals", id)
    return Response(status_code=204)
