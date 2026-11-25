import asyncio
import os
from uuid import uuid4

import httpx
import psycopg
import pytest

from app.main import create_app

pytestmark = [
    pytest.mark.anyio,
    pytest.mark.skipif(
        os.getenv("ELDERMED_TEST_LOCAL_AUTH") != "1", reason="requires local Supabase"
    ),
]


async def test_catalog_crud_and_permissions(actors):
    settings, users, db = actors
    for role, (uid, _) in users.items():
        if role != "admin":
            db.execute(
                """insert into public.profiles (id,role,name,email,phone)
                          values (%s,%s,'Fixture',%s,'TEST')""",
                (uid, role, f"{uid}@example.invalid"),
            )
    marker = uuid4().hex
    body = dict(
        generic_name="Generik-" + marker,
        brand="Merek%_" + marker,
        strength="Uji-" + marker,
        form="TEST",
        active_ingredients=["TEST"],
        description="Data sintetis",
        source="TEST ONLY",
        tts_script="TEST",
        variant="TEST",
        benefits=["TEST"],
    )
    drug_ids = []
    sid, rid = uuid4(), uuid4()
    base = "/api/v1/drugs"
    manage = "/api/v1/admin/drugs"
    _, admin = users["admin"]
    patient_id, patient = users["orang_tua"]
    try:
        async with httpx.AsyncClient(
            transport=httpx.ASGITransport(app=create_app(settings)),
            base_url="http://test",
        ) as api:
            assert (await api.get(base)).status_code == 401
            assert (await api.post(manage, json=body)).status_code == 401
            for record in [
                body,
                body | {"brand": "Pembanding " + marker, "is_verified": True},
            ]:
                result = await api.post(manage, json=record, headers=admin)
                assert result.status_code == result.json()["code"] == 201, result.text
                drug_ids.append(result.json()["data"]["id"])
            drug_id, other = drug_ids
            item = f"{base}/{drug_id}"
            target = f"{manage}/{drug_id}"
            assert result.json()["data"]["verified_at"] is not None
            with db.transaction():
                db.execute("set local role eldermed_auth_api")
                db.execute(
                    "select set_config('request.jwt.claim.sub', %s, true)",
                    (str(patient_id),),
                )
                changed = db.execute(
                    "update public.drugs set brand='TEST' where id=%s", (drug_id,)
                )
                assert changed.rowcount == 0
                with pytest.raises(psycopg.errors.InsufficientPrivilege):
                    with db.transaction():
                        db.execute("delete from public.drugs where id=%s", (drug_id,))
            unfiltered = await api.get(base, headers=patient)
            assert unfiltered.status_code == 200
            assert set(drug_ids) <= {d["id"] for d in unfiltered.json()["data"]}
            for role, (_, headers) in users.items():
                detail = await api.get(item, headers=headers)
                assert detail.status_code == 200
                drug = detail.json()["data"]
                assert set(drug) == {
                    "id",
                    "generic_name",
                    "brand",
                    "variant",
                    "strength",
                    "form",
                    "active_ingredients",
                    "description",
                    "benefits",
                    "side_effects",
                    "usage_notes",
                    "tts_script",
                    "source",
                    "verified_at",
                    "version",
                }
                assert (
                    drug["id"] == drug_id
                    and drug["version"] == 1
                    and drug["verified_at"] is None
                )
                for query in [
                    body["generic_name"].upper(),
                    body["strength"],
                    " %_" + marker + " ",
                ]:
                    listed = await api.get(
                        base, params={"query": query}, headers=headers
                    )
                    assert listed.status_code == 200
                    ids = [d["id"] for d in listed.json()["data"]]
                    assert drug_id in ids
                    if "%" in query:
                        assert other not in ids
                if role != "admin":
                    assert (
                        await api.post(manage, json=body, headers=headers)
                    ).status_code == 403
                    assert (
                        await api.patch(
                            target, json={"version": 1, "brand": "X"}, headers=headers
                        )
                    ).status_code == 403
                    assert (
                        await api.delete(target, headers=headers)
                    ).status_code == 403
            assert (
                await api.get(
                    base, params={"query": "missing-" + marker}, headers=patient
                )
            ).json()["data"] == []
            assert (
                await api.get(f"{base}/{uuid4()}", headers=patient)
            ).status_code == 404
            assert (
                await api.patch(
                    target, headers=admin, json={"version": 1, "source": None}
                )
            ).status_code == 422
            changes = {
                "version": 1,
                "variant": None,
                "benefits": [],
                "is_verified": True,
            }
            responses = await asyncio.gather(
                *(api.patch(target, json=changes, headers=admin) for _ in range(2))
            )
            assert sorted(r.status_code for r in responses) == [200, 409]
            saved = next(r.json()["data"] for r in responses if r.is_success)
            assert (
                saved["version"] == 2
                and saved["verified_at"]
                and saved["variant"] is None
            )
            assert saved["tts_script"] == "TEST" and saved["benefits"] == []
            db.execute(
                """insert into public.schedules
                   (id,patient_id,source,drug_id,drug_name,dose,meal_rule,start_date)
                   values (%s,%s,'MANUAL',%s,'TEST','TEST','ANYTIME',current_date)""",
                (sid, patient_id, drug_id),
            )
            assert (await api.delete(target, headers=admin)).status_code == 409
            db.execute("update public.schedules set active=false where id=%s", (sid,))
            db.execute(
                """insert into public.drug_interaction_rules
                          (id,drug_a_id,drug_b_id,severity,rationale,source)
                          values (%s,%s,%s,'UNKNOWN','TEST','TEST ONLY')""",
                (rid, other, drug_id),
            )
            assert (await api.delete(target, headers=admin)).status_code == 409
            db.execute(
                "update public.drug_interaction_rules set archived_at=now() "
                "where id=%s",
                (rid,),
            )
            for _ in range(2):
                result = await api.delete(target, headers=admin)
                assert result.status_code == 204 and result.content == b""
            assert (await api.get(item, headers=patient)).status_code == 404
            assert (
                await api.patch(target, headers=admin, json=changes)
            ).status_code == 404
            assert (
                await api.delete(f"{manage}/{uuid4()}", headers=admin)
            ).status_code == 404
            listed = (
                await api.get(base, params={"query": marker}, headers=admin)
            ).json()["data"]
            assert [d["id"] for d in listed] == [other]
            with pytest.raises(psycopg.errors.CheckViolation):
                db.execute(
                    "update public.schedules set active=true where id=%s", (sid,)
                )
            with pytest.raises(psycopg.errors.CheckViolation):
                db.execute(
                    "update public.drug_interaction_rules set archived_at=null "
                    "where id=%s",
                    (rid,),
                )
            events = db.execute(
                """select action,details from public.audit_logs
                                   where entity='drugs' and entity_id=%s and actor_id=%s
                                   order by timestamp""",
                (drug_id, users["admin"][0]),
            ).fetchall()
            assert events == [
                ("CREATE_DRUG", "version=1"),
                ("UPDATE_DRUG", "version=2"),
                ("DELETE_DRUG", "version=3"),
            ]
            db.execute(
                "update public.profiles set is_active=false where id=%s", (patient_id,)
            )
            assert (await api.get(base, headers=patient)).status_code == 403
    finally:
        with db.transaction():
            db.execute("delete from public.schedules where id=%s", (sid,))
            db.execute("delete from public.drug_interaction_rules where id=%s", (rid,))
            for drug_id in drug_ids:
                db.execute("delete from public.drugs where id=%s", (drug_id,))
