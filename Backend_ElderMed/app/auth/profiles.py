from collections.abc import Callable, Iterator
from uuid import UUID

import psycopg
from fastapi import Depends, HTTPException, Request
from psycopg.rows import dict_row

from .identity import Identity, current_identity
from .models import Registration, Role, UserProfile, Verification


def profile_db(
    request: Request, identity: Identity = Depends(current_identity)
) -> Iterator[psycopg.Connection]:
    yield from _api_db(request, str(identity.id))


def directory_db(request: Request) -> Iterator[psycopg.Connection]:
    yield from _api_db(request, "")


def _api_db(request: Request, subject: str) -> Iterator[psycopg.Connection]:
    dsn = request.app.state.settings.database_url
    if not dsn:
        raise HTTPException(503, "Database profil belum tersedia.")
    try:
        with psycopg.connect(
            dsn.get_secret_value(),
            row_factory=dict_row,
            connect_timeout=5,
            autocommit=True,
        ) as db:
            # Transaction-scoped role and identity also work with transaction poolers.
            with db.transaction():
                db.execute("set local role eldermed_auth_api")
                db.execute(
                    "select set_config('request.jwt.claim.sub', %s, true)",
                    (subject,),
                )
                yield db
    except psycopg.OperationalError:
        raise HTTPException(503, "Database profil tidak tersedia.") from None


def find_profile(db: psycopg.Connection, user_id: UUID) -> UserProfile | None:
    row = db.execute(
        """select p.*, to_jsonb(c) - 'doctor_role' as doctor_credential
           from public.profiles p
           left join public.doctor_credentials c on c.user_id=p.id
           where p.id=%s""",
        (user_id,),
    ).fetchone()
    return UserProfile.model_validate(row) if row else None


def current_profile(
    identity: Identity = Depends(current_identity),
    db: psycopg.Connection = Depends(profile_db, scope="function"),
) -> UserProfile:
    profile = find_profile(db, identity.id)
    if profile is None:
        raise HTTPException(404, "Profil belum terdaftar.")
    if not profile.is_active:
        raise HTTPException(403, "Akun tidak aktif.")
    return profile


def require_role(*roles: Role) -> Callable[..., UserProfile]:
    def check(profile: UserProfile = Depends(current_profile)) -> UserProfile:
        if profile.role not in roles:
            raise HTTPException(403, "Role tidak memiliki izin.")
        return profile

    return check


def require_verified_doctor(
    profile: UserProfile = Depends(require_role("dokter")),
) -> UserProfile:
    if (
        not profile.doctor_credential
        or profile.doctor_credential.verification_status != "VERIFIED"
    ):
        raise HTTPException(403, "Verifikasi dokter diperlukan.")
    return profile


def require_patient_access(
    patient_id: UUID,
    profile: UserProfile = Depends(current_profile),
    db: psycopg.Connection = Depends(profile_db, scope="function"),
) -> UserProfile:
    row = db.execute(
        "select eldermed_private.can_read_patient(%s) as allowed", (patient_id,)
    ).fetchone()
    if not row["allowed"]:
        raise HTTPException(403, "Akses pasien ditolak.")
    return profile


def register_profile(
    db: psycopg.Connection, identity: Identity, data: Registration
) -> tuple[UserProfile, bool]:
    if not identity.email:
        raise HTTPException(403, "Verifikasi email terlebih dahulu.")
    try:
        created = (
            db.execute(
                """insert into public.profiles
                       (id, role, name, email, phone, timezone,
                        consent_accepted_at, family_relation)
                   values (%s,%s,%s,%s,%s,%s,%s,%s)
                   on conflict (id) do nothing returning id""",
                (
                    identity.id,
                    data.role,
                    data.name,
                    identity.email,
                    data.phone,
                    data.timezone,
                    data.consent_accepted_at,
                    data.family_relation,
                ),
            ).fetchone()
            is not None
        )
        if created and data.role == "dokter":
            if (
                data.partner_hospital_id
                and not db.execute(
                    "select id from public.partner_hospitals where id=%s",
                    (data.partner_hospital_id,),
                ).fetchone()
            ):
                raise HTTPException(422, "RS mitra tidak tersedia.")
            db.execute(
                """insert into public.doctor_credentials
                   (user_id,str_number,sip_number,hospital,partner_hospital_id,specialization)
                   values (%s,%s,%s,%s,%s,%s)""",
                (
                    identity.id,
                    data.str_number,
                    data.sip_number,
                    data.hospital,
                    data.partner_hospital_id,
                    data.specialization,
                ),
            )
        if created:
            db.execute(
                """insert into public.audit_logs (actor_id,action,entity,entity_id)
                   values (%s,'USER_REGISTERED','profiles',%s)""",
                (identity.id, identity.id),
            )
    except psycopg.errors.UniqueViolation:
        raise HTTPException(
            409, "Email atau kredensial dokter sudah digunakan."
        ) from None

    profile = find_profile(db, identity.id)
    if not profile or not profile.is_active:
        raise HTTPException(403, "Akun tidak aktif.")
    if not created:
        saved = profile.model_dump()
        saved.update(
            profile.doctor_credential.model_dump() if profile.doctor_credential else {}
        )
        supplied = data.model_dump()
        accepted = supplied.pop("consent_accepted_at")
        if any(saved.get(key) != value for key, value in supplied.items()):
            raise HTTPException(409, "Profil sudah terdaftar dengan data berbeda.")
        if profile.consent_accepted_at is None:
            db.execute(
                "select eldermed_private.accept_profile_consent(%s)", (accepted,)
            )
            profile = find_profile(db, identity.id)
        if profile.consent_accepted_at != accepted:
            raise HTTPException(409, "Waktu persetujuan sudah tercatat.")
    return profile, created


def verify_doctor(
    db: psycopg.Connection, actor: UUID, target: UUID, data: Verification
) -> UserProfile:
    updated = db.execute(
        """update public.doctor_credentials set verification_status=%s
           where user_id=%s and verification_status<>%s returning user_id""",
        (data.verification_status, target, data.verification_status),
    ).fetchone()
    profile = find_profile(db, target)
    if not profile or profile.role != "dokter" or not profile.doctor_credential:
        raise HTTPException(404, "Kredensial dokter tidak ditemukan.")
    if updated:
        db.execute(
            """insert into public.audit_logs (actor_id,action,entity,entity_id,details)
               values (%s,'DOCTOR_VERIFICATION','doctor_credentials',%s,%s)""",
            (actor, target, data.verification_status),
        )
    return profile
