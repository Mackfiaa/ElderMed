from secrets import token_urlsafe
from uuid import UUID

import httpx
import psycopg
from fastapi import HTTPException
from psycopg import sql

from app.admin.models import CreateUser, UpdateUser
from app.auth.models import UserProfile
from app.auth.profiles import find_profile
from app.config import Settings

DOCTOR = {
    "str_number",
    "sip_number",
    "hospital",
    "partner_hospital_id",
    "specialization",
}
PROFILE = {"name", "role", "email", "phone", "timezone", "family_relation", "is_active"}


def audit(db, action, entity, target, details=None):
    db.execute(
        """insert into public.audit_logs(actor_id,action,entity,entity_id,details)
                  values(current_setting('request.jwt.claim.sub')::uuid,%s,%s,%s,%s)""",
        (action, entity, target, details),
    )


def insert(db, table, values):
    columns = sql.SQL(",").join(map(sql.Identifier, values))
    query = sql.SQL("insert into public.{} ({}) values ({}) returning *").format(
        sql.Identifier(table),
        columns,
        sql.SQL(",").join(sql.Placeholder() for _ in values),
    )
    return db.execute(query, tuple(values.values())).fetchone()


def update(db, table, key, target, changes):
    assignments = sql.SQL(",").join(
        sql.SQL("{}=%s").format(sql.Identifier(name)) for name in changes
    )
    query = sql.SQL("update public.{} set {} where {}=%s returning *").format(
        sql.Identifier(table), assignments, sql.Identifier(key)
    )
    return db.execute(query, (*changes.values(), target)).fetchone()


def auth_id(db, email):
    return db.execute(
        "select eldermed_private.admin_identity(%s) as id", (email,)
    ).fetchone()["id"]


def provision(db, settings: Settings, email: str) -> UUID:
    existing = auth_id(db, email)
    if existing:
        return existing
    if not settings.supabase_admin_key or not settings.supabase_url:
        raise HTTPException(503, "Provisioning Supabase Auth belum dikonfigurasi.")
    key = settings.supabase_admin_key.get_secret_value()
    try:
        response = httpx.post(
            str(settings.supabase_url).rstrip("/") + "/auth/v1/admin/users",
            headers={"apikey": key, "Authorization": "Bearer " + key},
            json={
                "email": email,
                "password": token_urlsafe(48),
                "email_confirm": False,
                "app_metadata": {"eldermed_provisioned": True},
            },
            timeout=8,
        )
    except httpx.RequestError:
        raise HTTPException(
            503, "Provisioning Auth tidak terjangkau. Coba ulang."
        ) from None
    if response.status_code in (409, 422):
        existing = auth_id(db, email)
        if existing:
            return existing
        raise HTTPException(409, "Identitas Auth belum dapat diprovisikan.")
    if not response.is_success:
        raise HTTPException(503, "Provisioning Supabase Auth gagal.")
    # The confirmed email or server-owned marker allows recovery after a partial write.
    target = auth_id(db, email)
    if target is None:
        raise HTTPException(503, "Identitas Auth belum tersedia. Coba ulang.")
    return target


def prepare_user(db, old: UserProfile | None, fields: dict) -> tuple[dict, dict]:
    merged = old.model_dump() if old else {}
    if old and old.doctor_credential:
        merged.update(old.doctor_credential.model_dump())
    merged.update(fields)
    role = merged["role"]
    if role != "anak":
        if fields.get("family_relation"):
            raise HTTPException(422, "Relasi keluarga khusus role anak.")
        merged["family_relation"] = None
    credentials = {k: merged.get(k) for k in DOCTOR}
    if role == "dokter":
        if not all(credentials[k] for k in ("str_number", "sip_number", "hospital")):
            raise HTTPException(422, "STR, SIP dan rumah sakit wajib untuk dokter.")
        partner = credentials["partner_hospital_id"]
        if partner and (
            not old
            or not old.doctor_credential
            or partner != old.doctor_credential.partner_hospital_id
        ):
            if not db.execute(
                """select id from public.partner_hospitals
                where id=%s and is_verified_partner for share""",
                (partner,),
            ).fetchone():
                raise HTTPException(422, "RS mitra tidak tersedia.")
    elif any(fields.get(k) is not None for k in DOCTOR):
        raise HTTPException(422, "Kredensial khusus role dokter.")

    values = {k: merged.get(k) for k in PROFILE}
    values["email"] = merged["email"].strip().lower()
    if (
        old
        and values["email"] != old.email.lower()
        and auth_id(db, values["email"]) != old.id
    ):
        raise HTTPException(
            409, "Perubahan email harus diverifikasi oleh Supabase Auth."
        )
    return values, credentials


def write_user(
    db, settings, data: CreateUser | UpdateUser, target: UUID | None = None
) -> UserProfile:
    # Serialize admin account changes, including two admins demoting each other.
    db.execute("select pg_advisory_xact_lock(21417,10)")
    if (
        db.execute("select eldermed_private.active_role() as r").fetchone()["r"]
        != "admin"
    ):
        raise HTTPException(403, "Izin admin diperlukan.")
    old = None
    if target:
        db.execute("select id from public.profiles where id=%s for update", (target,))
        old = find_profile(db, target)
        if not old:
            raise HTTPException(404, "Pengguna tidak ditemukan.")
    fields = data.model_dump(exclude_unset=target is not None)
    values, credentials = prepare_user(db, old, fields)
    role = values["role"]
    if (
        old
        and old.role == "admin"
        and old.is_active
        and (role != "admin" or not values["is_active"])
    ):
        other = db.execute(
            """select id from public.profiles where role='admin'
                                  and is_active and id<>%s limit 1""",
            (target,),
        ).fetchone()
        if not other:
            raise HTTPException(409, "Admin aktif terakhir harus dipertahankan.")

    try:
        if not old:
            target = provision(db, settings, values["email"])
            insert(db, "profiles", values | {"id": target})
            audit(db, "CREATE_USER", "profiles", target, "role=" + role)
        else:
            changes = {k: v for k, v in values.items() if getattr(old, k) != v}
            old_creds = old.doctor_credential
            credential_change = role == "dokter" and (
                not old_creds
                or any(getattr(old_creds, k) != v for k, v in credentials.items())
            )
            if changes or credential_change:
                detail = sorted(changes)
                if credential_change:
                    detail.append("doctor_credentials")
                if "role" in changes:
                    detail.append(f"{old.role}->{role}")
                if "is_active" in changes:
                    detail.append("active" if values["is_active"] else "inactive")
                audit(db, "UPDATE_USER", "profiles", target, ", ".join(detail))
            if old_creds and role != "dokter":
                db.execute(
                    "delete from public.doctor_credentials where user_id=%s", (target,)
                )
            if changes:
                update(db, "profiles", "id", target, changes)
        if role == "dokter":
            if not old or not old.doctor_credential:
                insert(db, "doctor_credentials", credentials | {"user_id": target})
            elif credential_change:
                previous = old.doctor_credential.verification_status
                if previous != "PENDING":
                    audit(
                        db,
                        "CREDENTIAL_REVIEW_RESET",
                        "doctor_credentials",
                        target,
                        f"{previous}->PENDING",
                    )
                update(
                    db,
                    "doctor_credentials",
                    "user_id",
                    target,
                    credentials | {"verification_status": "PENDING"},
                )
    except psycopg.errors.UniqueViolation:
        raise HTTPException(
            409, "Profil atau nomor registrasi sudah terdaftar."
        ) from None
    except psycopg.errors.ForeignKeyViolation:
        raise HTTPException(
            409, "Referensi yang ada menghalangi perubahan role."
        ) from None
    return find_profile(db, target)
