from datetime import datetime
from decimal import ROUND_HALF_UP, Decimal
from typing import Annotated, Literal
from uuid import UUID

import psycopg
from fastapi import APIRouter, Depends, HTTPException, Request
from pydantic import BaseModel

from app.auth.models import UserProfile
from app.auth.profiles import current_profile, profile_db
from app.responses import ApiResponse
from app.schedules.models import Dose
from app.schedules.occurrences import DOSES, dose

router = APIRouter(prefix="/adherence", tags=["Adherence"])
Range = Literal["daily", "weekly", "monthly"]
DAYS = {"daily": 1, "weekly": 7, "monthly": 28}
DB = Annotated[psycopg.Connection, Depends(profile_db, scope="function")]
FILTER = """ where o.patient_id=%s and not o.cancelled
             and o.due_at>=%s and o.due_at<%s"""


class AdherenceStats(BaseModel):
    patient_id: UUID
    range: Range
    numerator: int
    denominator: int
    percentage: float


def window(
    patient_id: UUID,
    range: Range,
    db: DB,
    actor: Annotated[UserProfile, Depends(current_profile)],
) -> tuple[UUID, datetime, datetime]:
    try:
        bounds = db.execute(
            "select * from eldermed_private.prepare_adherence(%s,%s)",
            (patient_id, DAYS[range]),
        ).fetchone()
    except psycopg.errors.InsufficientPrivilege:
        raise HTTPException(403, "Akses pasien ditolak.") from None
    return patient_id, bounds["start_at"], bounds["end_at"]


@router.get("/history")
def history(
    request: Request, db: DB, period: Annotated[tuple, Depends(window)]
) -> ApiResponse[list[Dose]]:
    rows = db.execute(DOSES + FILTER + " order by o.due_at,o.id", period)
    return ApiResponse(
        code=200,
        message="OK",
        data=[dose(row) for row in rows],
        request_id=request.state.request_id,
    )


@router.get("/stats")
def stats(
    request: Request, range: Range, db: DB, period: Annotated[tuple, Depends(window)]
) -> ApiResponse[AdherenceStats]:
    counts = db.execute(
        """select count(*) filter (where o.status='ON_TIME') as numerator,
               count(*) filter (where o.status in ('ON_TIME','MISSED')) as denominator
           from public.dose_occurrences o"""
        + FILTER,
        period,
    ).fetchone()
    n, d = counts["numerator"], counts["denominator"]
    percentage = (
        (Decimal(100 * n) / d).quantize(Decimal("0.1"), ROUND_HALF_UP) if d else 0
    )
    data = AdherenceStats(
        patient_id=period[0], range=range, **counts, percentage=percentage
    )
    return ApiResponse(
        code=200, message="OK", data=data, request_id=request.state.request_id
    )
