import hmac
import re
import secrets
from typing import LiteralString
from uuid import UUID

import psycopg
from fastapi import HTTPException
from pydantic import SecretStr

from .models import Decision, PatientLink, Redeem, Token

QR = re.compile(
    r"eldermed://link\?token=([a-fA-F0-9-]{36})&code=([0-9]{6})&single_use=true"
)
METADATA = """select t.id,t.patient_id,t.created_at,t.expires_at,t.used_at,
    t.used_by_user_id,t.invalidated_at,p.name as patient_name,
    u.name as used_by_user_name
    from public.link_tokens t left join public.profiles p on p.id=t.patient_id
    left join public.profiles u on u.id=t.used_by_user_id"""
ORDER = " order by t.created_at desc,t.id desc"


def parse_code(value: str) -> tuple[str | None, UUID | None]:
    value = value.strip()
    if re.fullmatch(r"[0-9]{3}-?[0-9]{3}", value):
        return value.replace("-", ""), None
    match = QR.fullmatch(value)
    if match:
        try:
            return match[2], UUID(match[1])
        except ValueError:
            pass
    return None, None


def digest_code(code: str, key: SecretStr | None) -> str:
    if not key:
        raise HTTPException(503, "Konfigurasi kode tautan belum tersedia.")
    return hmac.digest(
        key.get_secret_value().encode(), code.encode("ascii"), "sha256"
    ).hex()


def _transition(
    db: psycopg.Connection, statement: LiteralString, params: tuple
) -> dict:
    try:
        return db.execute(statement, params).fetchone()
    except psycopg.errors.InsufficientPrivilege:
        # The actor can be deactivated after the HTTP role check.
        raise HTTPException(403, "Izin tautan tidak tersedia.") from None


def issue(db: psycopg.Connection, key: SecretStr | None) -> Token:
    for _ in range(16):
        code = f"{secrets.randbelow(1_000_000):06d}"
        row = _transition(
            db,
            "select eldermed_private.issue_link_token(%s) as id",
            (digest_code(code, key),),
        )
        if row["id"] is not None:
            token = db.execute(METADATA + " where t.id=%s", (row["id"],)).fetchone()
            if token is None:
                raise HTTPException(403, "Izin tautan tidak tersedia.")
            return Token(
                **token,
                display_code=code,
                qr_payload=f"eldermed://link?token={row['id']}&code={code}&single_use=true",
            )
    raise HTTPException(503, "Kode sementara belum tersedia.")


def current_token(
    db: psycopg.Connection, patient: UUID, *, active: bool
) -> Token | None:
    query = METADATA + " where t.patient_id=%s"
    if active:
        query += """ and t.used_at is null and t.invalidated_at is null
                     and t.expires_at>clock_timestamp()"""
    row = db.execute(query + ORDER + " limit 1", (patient,)).fetchone()
    return Token(**row) if row else None


def token_history(db: psycopg.Connection) -> list[Token]:
    return [Token(**row) for row in db.execute(METADATA + ORDER)]


LINKS = """select l.*, p.can_manage_schedules
    from eldermed_private.visible_patient_links(%s) l
    join public.patient_links p on p.id=l.id"""


def links(db: psycopg.Connection) -> list[PatientLink]:
    return [
        PatientLink(**row)
        for row in db.execute(LINKS + " order by l.created_at desc,l.id", (None,))
    ]


def get_link(db: psycopg.Connection, link_id: UUID) -> PatientLink:
    row = db.execute(LINKS, (link_id,)).fetchone()
    if row is None:
        raise HTTPException(404, "Tautan tidak ditemukan.")
    return PatientLink(**row)


def redeem(db: psycopg.Connection, data: Redeem, key: SecretStr | None) -> dict:
    code, token_id = parse_code(data.code_or_qr_payload)
    digest = digest_code(code, key) if code is not None else None
    return _transition(
        db,
        "select * from eldermed_private.redeem_link_token(%s,%s,%s)",
        (digest, token_id, data.relation),
    )


def decide(db: psycopg.Connection, link_id: UUID, data: Decision) -> PatientLink:
    status = _transition(
        db,
        "select eldermed_private.decide_patient_link(%s,%s,%s) as code",
        (link_id, data.consent_status, data.can_scan),
    )["code"]
    if status != 200:
        messages = {
            404: "Tautan tidak ditemukan.",
            409: "Perubahan status tidak tersedia.",
            422: "Delegasi scan hanya tersedia untuk tautan keluarga aktif.",
        }
        raise HTTPException(status, messages[status])
    if data.can_manage_schedules is not None:
        try:
            db.execute(
                "select eldermed_private.set_schedule_permission(%s,%s)",
                (link_id, data.can_manage_schedules),
            )
        except psycopg.errors.InvalidParameterValue:
            raise HTTPException(
                422, "Delegasi jadwal memerlukan tautan keluarga aktif."
            ) from None
    return get_link(db, link_id)
