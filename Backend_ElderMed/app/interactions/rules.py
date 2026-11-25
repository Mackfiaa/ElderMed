import json
from uuid import UUID

import psycopg
from fastapi import HTTPException

from .models import CheckInput, CreateRule, Rule, UpdateRule

# A product edit requires the reviewer to consider the current catalog versions.
REVIEW_CURRENT = """r.reviewed_by is not null and r.reviewed_at <= now()
    and r.drug_a_version = a.version and r.drug_b_version = b.version
    and btrim(r.rationale) <> '' and btrim(r.source) <> ''
    and a.archived_at is null and b.archived_at is null"""
PROJECTION = f"""select r.id, r.drug_a_id, r.drug_b_id, r.severity, r.source,
    r.rationale, r.recommendation,
    case when {REVIEW_CURRENT} then r.reviewed_at end as reviewed_at,
    concat(a.brand,' (',a.generic_name,' ',a.strength,')') as drug_a_name,
    concat(b.brand,' (',b.generic_name,' ',b.strength,')') as drug_b_name
    from public.drug_interaction_rules r
    join public.drugs a on a.id=r.drug_a_id join public.drugs b on b.id=r.drug_b_id
    where r.archived_at is null"""


def list_rules(db: psycopg.Connection) -> list[Rule]:
    return [Rule.model_validate(r) for r in db.execute(PROJECTION + " order by r.id")]


def matched_rules(db: psycopg.Connection, data: CheckInput) -> list[Rule]:
    ids = []
    for value in data.medicine_ids:
        try:
            ids.append(UUID(value))
        except ValueError:
            continue
    rows = db.execute(
        PROJECTION
        + f""" and {REVIEW_CURRENT}
        and r.drug_a_id = any(%s::uuid[]) and r.drug_b_id = any(%s::uuid[])
        order by least(r.drug_a_id,r.drug_b_id), greatest(r.drug_a_id,r.drug_b_id)""",
        (ids, ids),
    )
    return [Rule.model_validate(row) for row in rows]


def audit(
    db: psycopg.Connection, actor: UUID, action: str, before: dict | None, after: dict
) -> None:
    details = json.dumps(
        {"before": before, "after": after}, default=str, ensure_ascii=False
    )
    db.execute(
        """insert into public.audit_logs(actor_id,action,entity,entity_id,details)
                  values (%s,%s,'drug_interaction_rules',%s,%s)""",
        (actor, action, after["id"], details),
    )


def locked_rule(db: psycopg.Connection, rule_id: UUID) -> dict:
    row = db.execute(
        """select * from public.drug_interaction_rules
                        where id=%s for update""",
        (rule_id,),
    ).fetchone()
    if row is None:
        raise HTTPException(404, "Aturan tidak ditemukan.")
    return row


def write_rule(
    db: psycopg.Connection,
    actor: UUID,
    data: CreateRule | UpdateRule,
    rule_id: UUID | None = None,
) -> Rule:
    old = None
    values = data.model_dump(exclude_unset=True)
    if rule_id is not None:
        old = locked_rule(db, rule_id)
        if old["archived_at"] is not None:
            raise HTTPException(404, "Aturan tidak ditemukan.")
        values = old | values
    a, b = values["drug_a_id"], values["drug_b_id"]
    if a == b:
        raise HTTPException(422, "Pilih dua obat berbeda.")
    products = db.execute(
        """select id,version from public.drugs
        where id=any(%s) and archived_at is null order by id for share""",
        ([a, b],),
    )
    versions = {row["id"]: row["version"] for row in products}
    if len(versions) != 2:
        raise HTTPException(422, "Pasangan harus menggunakan dua obat katalog aktif.")
    reviewed = bool(data.is_reviewed)
    values.update(
        reviewer=actor if reviewed else None,
        reviewed=reviewed,
        va=versions[a] if reviewed else None,
        vb=versions[b] if reviewed else None,
    )
    values.setdefault("recommendation", None)
    try:
        if old is None:
            result = db.execute(
                """insert into public.drug_interaction_rules
                (drug_a_id,drug_b_id,severity,rationale,source,recommendation,
                 reviewed_by,reviewed_at,drug_a_version,drug_b_version)
                values (%(drug_a_id)s,%(drug_b_id)s,%(severity)s,%(rationale)s,
                  %(source)s,%(recommendation)s,%(reviewer)s,
                  case when %(reviewed)s then now() end,%(va)s,%(vb)s) returning *""",
                values,
            )
        else:
            result = db.execute(
                """update public.drug_interaction_rules set
                drug_a_id=%(drug_a_id)s, drug_b_id=%(drug_b_id)s, severity=%(severity)s,
                rationale=%(rationale)s, source=%(source)s,
                recommendation=%(recommendation)s, reviewed_by=%(reviewer)s,
                reviewed_at=case when %(reviewed)s then now() end,
                drug_a_version=%(va)s, drug_b_version=%(vb)s
                where id=%(id)s returning *""",
                values,
            )
    except psycopg.errors.UniqueViolation as exc:
        if exc.diag.constraint_name == "drug_rules_pair_idx":
            raise HTTPException(
                409, "Pasangan obat sudah memiliki aturan aktif."
            ) from None
        raise
    new = result.fetchone()
    audit(db, actor, "CREATE_RULE" if old is None else "UPDATE_RULE", old, new)
    return Rule.model_validate(
        db.execute(PROJECTION + " and r.id=%s", (new["id"],)).fetchone()
    )


def archive_rule(db: psycopg.Connection, actor: UUID, rule_id: UUID) -> None:
    # Serialize simultaneous retries. Archived rows are read-only under RLS.
    row = db.execute(
        """update public.drug_interaction_rules set archived_at=now()
                        where id=%s and archived_at is null returning *""",
        (rule_id,),
    ).fetchone()
    if row:
        audit(db, actor, "DELETE_RULE", row | {"archived_at": None}, row)
    elif (
        db.execute(
            "select id from public.drug_interaction_rules where id=%s", (rule_id,)
        ).fetchone()
        is None
    ):
        raise HTTPException(404, "Aturan tidak ditemukan.")
