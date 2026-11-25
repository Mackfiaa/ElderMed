from uuid import UUID

import psycopg
from fastapi import HTTPException
from psycopg.types.json import Jsonb

from .models import Candidate, Confirmation, Outcome, Scan


def check_access(db: psycopg.Connection, patient_id: UUID) -> None:
    allowed = db.execute(
        "select eldermed_private.can_scan_patient(%s) as ok", (patient_id,)
    ).fetchone()
    if not allowed["ok"]:
        raise HTTPException(403, "Izin pemindaian pasien tidak tersedia.")


def catalog(db: psycopg.Connection) -> list[dict]:
    return db.execute("""select id as drug_id, brand, generic_name, variant, strength
                         from public.drugs where archived_at is null""").fetchall()


def response(row: dict) -> Scan:
    confirmed = row["status"] == "CONFIRMED"
    candidates = [Candidate.model_validate(item) for item in row["candidates_json"]]
    if confirmed:
        candidates = [
            item for item in candidates if item.drug_id == row["confirmed_drug_id"]
        ]
    return Scan.model_validate(
        row
        | {
            "scan_id": row["id"],
            "candidate_drugs": candidates,
            "confidence": candidates[0].confidence
            if confirmed and candidates
            else row["confidence"],
            "needs_confirmation": row["status"] == "PENDING_CONFIRMATION",
            "quality_message": None if confirmed else row["quality_message"],
        }
    )


def save(db: psycopg.Connection, actor: UUID, patient: UUID, outcome: Outcome) -> Scan:
    values = outcome.model_dump(mode="json")
    values["candidates"] = Jsonb(values["candidate_drugs"])
    try:
        row = db.execute(
            """insert into public.scan_events (actor_id, patient_id, ocr_text,
                   candidates_json, confidence, status, package_count_detected,
                   image_quality_ok, quality_message)
               values (%(actor)s, %(patient)s, %(ocr_text)s, %(candidates)s,
                   %(confidence)s, %(status)s, %(package_count_detected)s,
                   %(image_quality_ok)s, %(quality_message)s) returning *""",
            values | {"actor": actor, "patient": patient},
        ).fetchone()
    except psycopg.errors.InsufficientPrivilege:
        raise HTTPException(403, "Izin pemindaian pasien tidak tersedia.") from None
    return response(row)


def confirm(
    db: psycopg.Connection, actor: UUID, scan_id: UUID, data: Confirmation
) -> Scan:
    check_access(db, data.patient_id)
    row = db.execute(
        """select * from public.scan_events
                        where id=%s and patient_id=%s and actor_id=%s for update""",
        (scan_id, data.patient_id, actor),
    ).fetchone()
    if row is None:
        raise HTTPException(404, "Pemindaian tidak ditemukan.")
    if row["status"] == "CONFIRMED":
        if (
            row["confirmed_drug_id"] == data.drug_id
            and row["confirmed_strength"] == data.strength
        ):
            return response(row)
        raise HTTPException(409, "Pemindaian sudah dikonfirmasi dengan pilihan lain.")
    if row["status"] != "PENDING_CONFIRMATION":
        raise HTTPException(409, "Hasil pemindaian tidak dapat dikonfirmasi.")
    candidate = next(
        (c for c in row["candidates_json"] if c["drug_id"] == str(data.drug_id)), None
    )
    if not candidate or candidate["strength"] != data.strength:
        raise HTTPException(
            409, "Pilihan tidak cocok dengan kandidat dan kekuatan hasil scan."
        )
    updated = db.execute(
        """update public.scan_events s
           set status='CONFIRMED', confirmed_drug_id=d.id, confirmed_strength=d.strength
           from public.drugs d where s.id=%(scan)s and d.id=%(drug_id)s
           and d.archived_at is null and d.strength=%(strength)s
           and d.brand=%(brand)s and d.generic_name=%(generic_name)s
           and d.variant is not distinct from %(variant)s returning s.*""",
        candidate | {"scan": scan_id},
    ).fetchone()
    if updated is None:
        check_access(db, data.patient_id)
        raise HTTPException(409, "Katalog berubah. Pindai ulang kemasan.")
    db.execute(
        """insert into public.audit_logs (actor_id,action,entity,entity_id)
                  values (%s,'CONFIRM_SCAN','scan_events',%s)""",
        (actor, scan_id),
    )
    return response(updated)
