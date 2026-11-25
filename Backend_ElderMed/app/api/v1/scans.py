from typing import Annotated
from uuid import UUID

import psycopg
from fastapi import APIRouter, Depends, HTTPException, Request

from app.auth.models import UserProfile
from app.auth.profiles import profile_db, require_role
from app.responses import ApiResponse
from app.scans import events, ocr
from app.scans.matching import recognize_blocks
from app.scans.models import Confirmation, Outcome, Scan
from app.scans.upload import Photo, read_photo

router = APIRouter(tags=["Medicine recognition"])
Actor = Annotated[UserProfile, Depends(require_role("orang_tua", "anak"))]
DB = Annotated[psycopg.Connection, Depends(profile_db, scope="function")]
photo_schema = {
    "requestBody": {
        "required": True,
        "content": {
            "multipart/form-data": {
                "schema": {
                    "type": "object",
                    "required": ["file"],
                    "additionalProperties": False,
                    "properties": {
                        "file": {"type": "string", "format": "binary"},
                        "patient_id": {"type": "string", "format": "uuid"},
                    },
                }
            }
        },
    }
}


@router.post("/ai/recognize", openapi_extra=photo_schema)
def recognize(
    request: Request, actor: Actor, db: DB, photo: Annotated[Photo, Depends(read_photo)]
) -> ApiResponse[Scan]:
    if photo.patient_id is None and actor.role != "orang_tua":
        raise HTTPException(422, "Pilih pasien yang memberikan delegasi.")
    patient = photo.patient_id or actor.id
    events.check_access(db, patient)
    image, readable = ocr.preprocess(photo.data, photo.mime)
    if readable:
        blocks = ocr.extract(image, request.app.state.settings.ocr_model_dir)
        outcome = recognize_blocks(blocks, events.catalog(db))
    else:
        outcome = Outcome(
            status="RETAKE_REQUIRED",
            image_quality_ok=False,
            quality_message="Foto ulang dengan cahaya dan resolusi yang cukup.",
        )
    scan = events.save(db, actor.id, patient, outcome)
    return ApiResponse(
        code=200,
        message="Pemindaian tersimpan.",
        data=scan,
        request_id=request.state.request_id,
    )


@router.post("/scans/{id}/confirm")
def confirm(
    id: UUID, data: Confirmation, request: Request, actor: Actor, db: DB
) -> ApiResponse[Scan]:
    scan = events.confirm(db, actor.id, id, data)
    return ApiResponse(
        code=200,
        message="Pemindaian dikonfirmasi.",
        data=scan,
        request_id=request.state.request_id,
    )
