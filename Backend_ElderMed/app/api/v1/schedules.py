from typing import Annotated
from uuid import UUID

import psycopg
from fastapi import APIRouter, Depends, HTTPException, Request, Response
from psycopg.types.json import Jsonb
from pydantic import AwareDatetime

from app.auth.models import UserProfile
from app.auth.profiles import profile_db, require_patient_access, require_role
from app.responses import ApiResponse, error_response
from app.schedules.models import CreateSchedule, Dose, Schedule, Taken, UpdateSchedule
from app.schedules.occurrences import DOSES, dose

router = APIRouter(tags=["Schedules and doses"])
DB = Annotated[psycopg.Connection, Depends(profile_db, scope="function")]
Actor = Annotated[UserProfile, Depends(require_role("orang_tua", "anak", "dokter"))]
Patient = Annotated[UserProfile, Depends(require_role("orang_tua"))]


def mutate(
    db: psycopg.Connection,
    wanted: UUID | None,
    data: CreateSchedule | UpdateSchedule | None,
    *,
    retire: bool = False,
) -> UUID:
    payload = data.model_dump(mode="json", exclude_unset=True) if data else {}
    if data and data.schedule_times:
        payload["schedule_times"] = [s.model_dump() for s in data.schedule_times]
    try:
        return db.execute(
            "select eldermed_private.save_schedule(%s,%s,%s) as id",
            (wanted, Jsonb(payload), retire),
        ).fetchone()["id"]
    except psycopg.errors.NoDataFound:
        raise HTTPException(404, "Jadwal tidak ditemukan.") from None
    except psycopg.errors.InsufficientPrivilege:
        raise HTTPException(403, "Tidak berwenang mengubah jadwal.") from None
    except psycopg.errors.RaiseException:
        raise HTTPException(409, "Versi resep sudah berubah.") from None
    except (
        psycopg.errors.InvalidParameterValue,
        psycopg.errors.CheckViolation,
        psycopg.errors.NotNullViolation,
    ):
        raise HTTPException(
            422, "Identitas obat, periode atau slot tidak valid."
        ) from None


def saved(db: psycopg.Connection, wanted: UUID) -> Schedule:
    row = db.execute(
        "select * from eldermed_private.schedule_list(null,%s) as item", (wanted,)
    ).fetchone()
    if not row:
        raise HTTPException(403, "Akses jadwal tidak tersedia.")
    return Schedule.model_validate(row["item"])


@router.get("/schedules")
def schedules(
    patient_id: UUID, request: Request, actor: Actor, db: DB
) -> ApiResponse[list[Schedule]]:
    require_patient_access(patient_id, actor, db)
    rows = db.execute(
        "select * from eldermed_private.schedule_list(%s) as item", (patient_id,)
    )
    return ApiResponse(
        code=200,
        message="OK",
        data=[Schedule.model_validate(r["item"]) for r in rows],
        request_id=request.state.request_id,
    )


@router.post("/schedules", status_code=201)
def create(
    data: CreateSchedule, request: Request, actor: Actor, db: DB
) -> ApiResponse[Schedule]:
    sid = mutate(db, None, data)
    return ApiResponse(
        code=201,
        message="Jadwal dibuat.",
        data=saved(db, sid),
        request_id=request.state.request_id,
    )


@router.patch("/schedules/{id}")
def update(
    id: UUID, data: UpdateSchedule, request: Request, actor: Actor, db: DB
) -> ApiResponse[Schedule]:
    mutate(db, id, data)
    return ApiResponse(
        code=200,
        message="Jadwal diperbarui.",
        data=saved(db, id),
        request_id=request.state.request_id,
    )


@router.delete("/schedules/{id}", status_code=204)
def archive(id: UUID, actor: Actor, db: DB) -> Response:
    mutate(db, id, None, retire=True)
    return Response(status_code=204)


@router.get("/dose-occurrences")
def occurrences(
    patient_id: UUID,
    start_date: AwareDatetime,
    end_date: AwareDatetime,
    request: Request,
    actor: Actor,
    db: DB,
) -> ApiResponse[list[Dose]]:
    if end_date < start_date:
        raise HTTPException(422, "Interval waktu tidak valid.")
    try:
        db.execute(
            "select eldermed_private.refresh_patient_doses(%s,%s)",
            (patient_id, end_date),
        )
    except psycopg.errors.InsufficientPrivilege:
        raise HTTPException(403, "Akses pasien ditolak.") from None
    except psycopg.errors.InvalidParameterValue:
        raise HTTPException(422, "Proyeksi maksimal 366 hari ke depan.") from None
    rows = db.execute(
        DOSES
        + """ where o.patient_id=%s and not o.cancelled
                   and o.due_at between %s and %s order by o.due_at,o.id""",
        (patient_id, start_date, end_date),
    )
    return ApiResponse(
        code=200,
        message="OK",
        data=[dose(r) for r in rows],
        request_id=request.state.request_id,
    )


@router.post(
    "/dose-occurrences/{id}/taken",
    response_model=ApiResponse[Dose],
    responses={409: {"model": ApiResponse[None]}},
)
def taken(id: UUID, data: Taken, request: Request, patient: Patient, db: DB):
    try:
        code = db.execute(
            "select eldermed_private.take_dose(%s,%s) as code",
            (id, data.idempotency_key),
        ).fetchone()["code"]
    except psycopg.errors.InsufficientPrivilege:
        raise HTTPException(403, "Akses pasien ditolak.") from None
    if code == 404:
        raise HTTPException(404, "Dosis tidak ditemukan.")
    if code == 409:
        # A late request may have finalized MISSED; commit that transition.
        return error_response(
            request, 409, "Kunci atau waktu konfirmasi dosis tidak sesuai."
        )
    row = db.execute(DOSES + " where o.id=%s", (id,)).fetchone()
    return ApiResponse(
        code=200,
        message="Dosis tercatat.",
        data=dose(row),
        request_id=request.state.request_id,
    )
