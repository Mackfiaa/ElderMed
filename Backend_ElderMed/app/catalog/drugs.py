from uuid import UUID

import psycopg
from fastapi import HTTPException
from psycopg import sql

from .models import CreateDrug, Drug, UpdateDrug


def list_drugs(db: psycopg.Connection, query: str) -> list[Drug]:
    rows = db.execute(
        """select * from public.drugs where archived_at is null
           and (strpos(lower(brand), lower(%(q)s)) > 0
             or strpos(lower(generic_name), lower(%(q)s)) > 0
             or strpos(lower(strength), lower(%(q)s)) > 0)
           order by lower(brand), lower(generic_name), strength, id""",
        {"q": query.strip()},
    )
    return [Drug.model_validate(row) for row in rows]


def get_drug(db: psycopg.Connection, drug_id: UUID) -> Drug:
    row = db.execute(
        "select * from public.drugs where id=%s and archived_at is null", (drug_id,)
    ).fetchone()
    if row is None:
        raise HTTPException(404, "Obat tidak ditemukan.")
    return Drug.model_validate(row)


def audit(db: psycopg.Connection, action: str, drug_id: UUID, version: int) -> None:
    db.execute(
        """insert into public.audit_logs (actor_id, action, entity, entity_id, details)
           values (current_setting('request.jwt.claim.sub')::uuid,
                   %s, 'drugs', %s, %s)""",
        (action, drug_id, f"version={version}"),
    )


def create_drug(db: psycopg.Connection, data: CreateDrug) -> Drug:
    row = db.execute(
        """insert into public.drugs
           (generic_name, brand, variant, strength, form, active_ingredients,
            description, benefits, side_effects, usage_notes, tts_script,
            source, verified_at)
           values (%(generic_name)s, %(brand)s, %(variant)s, %(strength)s,
            %(form)s, %(active_ingredients)s, %(description)s, %(benefits)s,
            %(side_effects)s, %(usage_notes)s, %(tts_script)s, %(source)s,
            case when %(is_verified)s then now() end)
           returning *""",
        data.model_dump(),
    ).fetchone()
    drug = Drug.model_validate(row)
    audit(db, "CREATE_DRUG", drug.id, drug.version)
    return drug


def update_drug(db: psycopg.Connection, drug_id: UUID, data: UpdateDrug) -> Drug:
    fields = data.model_dump(exclude_unset=True, exclude={"version"})
    verified = fields.pop("is_verified", None)
    assignments = [sql.SQL("{} = %s").format(sql.Identifier(name)) for name in fields]
    values = list(fields.values())
    if verified is not None:
        assignments.append(sql.SQL("verified_at = case when %s then now() end"))
        values.append(verified)
    row = db.execute(
        sql.SQL("""update public.drugs set {}, version = version + 1
                   where id=%s and version=%s and archived_at is null
                   returning *""").format(sql.SQL(", ").join(assignments)),
        [*values, drug_id, data.version],
    ).fetchone()
    if row is None:
        get_drug(db, drug_id)
        raise HTTPException(409, "Versi obat berubah. Muat ulang sebelum menyimpan.")
    drug = Drug.model_validate(row)
    audit(db, "UPDATE_DRUG", drug.id, drug.version)
    return drug


def archive_drug(db: psycopg.Connection, drug_id: UUID) -> None:
    try:
        row = db.execute(
            """update public.drugs set archived_at=now(), version=version+1
               where id=%s and archived_at is null returning version""",
            (drug_id,),
        ).fetchone()
    except psycopg.errors.CheckViolation as exc:
        if exc.diag.constraint_name == "drug_has_active_references":
            raise HTTPException(
                409, "Obat masih digunakan jadwal atau aturan aktif."
            ) from None
        raise
    if row:
        audit(db, "DELETE_DRUG", drug_id, row["version"])
    elif not db.execute(
        "select id from public.drugs where id=%s", (drug_id,)
    ).fetchone():
        raise HTTPException(404, "Obat tidak ditemukan.")
