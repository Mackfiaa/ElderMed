from typing import Annotated, Literal
from uuid import UUID

import psycopg
from fastapi import APIRouter, Depends, HTTPException, Request, Response
from pydantic import AwareDatetime, BaseModel

from app.auth.models import UserProfile
from app.auth.profiles import current_profile, profile_db
from app.interactions.models import Severity
from app.responses import ApiResponse

router = APIRouter(prefix="/notifications", tags=["Notifications"])
DB = Annotated[psycopg.Connection, Depends(profile_db, scope="function")]
Actor = Annotated[UserProfile, Depends(current_profile)]


class Notification(BaseModel):
    id: UUID
    recipient_id: UUID
    patient_id: UUID | None
    occurrence_id: UUID | None
    type: Literal[
        "DOSE_REMINDER",
        "DOSE_TAKEN",
        "DOSE_MISSED",
        "DANGEROUS_INTERACTION",
        "LINK_REQUEST",
        "LINK_APPROVED",
        "PRESCRIPTION_UPDATED",
        "SYSTEM",
    ]
    title: str
    body: str
    delivery_status: Literal["QUEUED", "SENT", "DELIVERED", "FAILED"]
    severity: Severity | None
    is_read: bool
    created_at: AwareDatetime


@router.get("")
def inbox(request: Request, actor: Actor, db: DB) -> ApiResponse[list[Notification]]:
    rows = db.execute(
        """select * from public.notifications where recipient_id=%s
                         order by created_at desc, id desc""",
        (actor.id,),
    )
    return ApiResponse(
        code=200,
        message="OK",
        data=[Notification.model_validate(row) for row in rows],
        request_id=request.state.request_id,
    )


@router.patch("/read-all", status_code=204)
def read_all(actor: Actor, db: DB) -> Response:
    db.execute(
        """update public.notifications set is_read=true
                  where recipient_id=%s and not is_read""",
        (actor.id,),
    )
    return Response(status_code=204)


@router.patch("/{id}/read", status_code=204)
def mark_read(id: UUID, actor: Actor, db: DB) -> Response:
    row = db.execute(
        """update public.notifications set is_read=true
                        where id=%s and recipient_id=%s returning id""",
        (id, actor.id),
    ).fetchone()
    if not row:
        raise HTTPException(404, "Notifikasi tidak ditemukan.")
    return Response(status_code=204)
