import asyncio
import json
import os
from uuid import uuid4

import httpx
import pytest

from app.main import create_app

pytestmark = [
    pytest.mark.anyio,
    pytest.mark.skipif(
        os.getenv("ELDERMED_TEST_LOCAL_AUTH") != "1", reason="requires local Supabase"
    ),
]


async def test_interaction_repository_contract(actors):
    settings, users, db = actors
    patient, patient_headers = users["orang_tua"]
    admin_id, admin = users["admin"]
    for role, (uid, _) in users.items():
        if role != "admin":
            db.execute(
                """insert into public.profiles(id,role,name,email,phone)
                          values (%s,%s,'TEST ONLY',%s,'TEST')""",
                (uid, role, f"{uid}@example.invalid"),
            )
    products = [uuid4() for _ in range(3)]
    a, b, c = map(str, products)
    base = "/api/v1/admin/rules"
    check_url = "/api/v1/interactions/check"
    body = dict(
        drug_a_id=a,
        drug_b_id=b,
        severity="SAFE",
        rationale="TEST ONLY assessment",
        source="TEST ONLY source A",
        recommendation=None,
    )
    try:
        for index, product in enumerate(products):
            db.execute(
                """insert into public.drugs
                 (id,brand,generic_name,strength,form,description,source,
                  active_ingredients)
                 values (%s,%s,'TEST','TEST','TEST','TEST','PHASE6-TEST','{TEST}')""",
                (product, f"TEST ONLY {index}"),
            )
        async with httpx.AsyncClient(
            transport=httpx.ASGITransport(app=create_app(settings)),
            base_url="http://test",
        ) as api:

            async def check(ids, headers=patient_headers, target=patient):
                return await api.post(
                    check_url,
                    headers=headers,
                    json={"patient_id": str(target), "medicine_ids": ids},
                )

            async def checked(ids, status):
                reply = await check(ids)
                assert reply.status_code == 200, reply.text
                data = reply.json()["data"]
                assert data["status"] == status, data
                assert data["patient_id"] == str(patient) and data["summary_message"]
                assert not data["doctor_alert_triggered"]
                return data

            assert (await check([a, b], {})).status_code == 401
            assert (await check([a, b], admin)).status_code == 403
            assert (await check([a, b], target=uuid4())).status_code == 403
            for role in ["orang_tua", "anak", "dokter"]:
                assert (await api.get(base, headers=users[role][1])).status_code == 403
                assert (
                    await api.post(base, headers=users[role][1], json=body)
                ).status_code == 403
            for role in ["anak", "dokter"]:
                uid, headers = users[role]
                assert (await check([a, b], headers)).status_code == 403
                db.execute(
                    """insert into public.patient_links
                    (patient_id,linked_user_id,linked_role,relation,consent_status)
                    values (%s,%s,%s,'TEST ONLY','ACTIVE')""",
                    (patient, uid, role),
                )
                assert (await check([a, b], headers)).status_code == 403
                if role == "anak":
                    db.execute(
                        "update public.patient_links set can_scan=true "
                        "where linked_user_id=%s",
                        (uid,),
                    )
                else:
                    db.execute(
                        """insert into public.doctor_credentials
                        (user_id,str_number,sip_number,hospital,verification_status)
                        values (%s,%s,%s,'TEST ONLY','VERIFIED')""",
                        (uid, str(uid), str(uuid4())),
                    )
                assert (await check([a, b], headers)).status_code == 200
                db.execute(
                    "update public.patient_links set consent_status='REVOKED' "
                    "where linked_user_id=%s",
                    (uid,),
                )
                assert (await check([a, b], headers)).status_code == 403

            assert (await checked([a, b], "UNKNOWN"))["references"] == []
            for invalid in [
                body | {"drug_b_id": a},
                body | {"source": " "},
                body | {"reviewed_at": "2026-01-01"},
                body | {"drug_b_id": str(uuid4())},
            ]:
                assert (
                    await api.post(base, headers=admin, json=invalid)
                ).status_code == 422
            pair = await api.post(base, headers=admin, json=body)
            assert pair.status_code == 201, pair.text
            rule = pair.json()["data"]
            assert set(rule) == {
                "id",
                "drug_a_id",
                "drug_b_id",
                "severity",
                "rationale",
                "source",
                "reviewed_at",
                "drug_a_name",
                "drug_b_name",
                "recommendation",
            }
            assert rule["reviewed_at"] is None
            target = base + "/" + rule["id"]
            assert (await checked([a, b], "UNKNOWN"))["rules"] == []
            assert (
                await api.post(
                    base, headers=admin, json=body | {"drug_a_id": b, "drug_b_id": a}
                )
            ).status_code == 409
            ok = await api.patch(target, headers=admin, json={"is_reviewed": True})
            assert ok.status_code == 200 and ok.json()["data"]["reviewed_at"]
            data = await checked([b, a, a], "SAFE")
            assert set(data) == {
                "patient_id",
                "medicine_ids",
                "status",
                "summary_message",
                "rules",
                "references",
                "doctor_alert_triggered",
                "checked_at",
            }
            assert data["medicine_ids"] == [b, a] and data["references"] == [
                "TEST ONLY source A"
            ]
            assert data["rules"][0]["id"] == rule["id"]
            for ids in (
                [],
                [a, a],
                [a, b, c],
                [a, b, "manual-free-text"],
                [a, b, str(uuid4())],
            ):
                await checked(ids, "UNKNOWN")
            extra_rules = []
            for x, y in [(c, a), (b, c)]:
                second = await api.post(
                    base,
                    headers=admin,
                    json=body | {"drug_a_id": x, "drug_b_id": y, "is_reviewed": True},
                )
                assert second.status_code == 201
                extra_rules.append(second.json()["data"]["id"])
            complete = await checked([c, b, a], "SAFE")
            assert len(complete["rules"]) == 3 and len(complete["references"]) == 1
            for extra in extra_rules:
                assert (
                    await api.delete(base + "/" + extra, headers=admin)
                ).status_code == 204
            db.execute(
                "update public.drugs set version=version+1 where id=%s", (products[0],)
            )
            assert (await checked([a, b], "UNKNOWN"))["rules"] == []
            for severity in ["CAUTION", "DANGEROUS", "UNKNOWN"]:
                changed = await api.patch(
                    target,
                    headers=admin,
                    json={"severity": severity, "is_reviewed": True},
                )
                assert changed.status_code == 200
                data = await checked([a, b, c], severity)
                assert data["rules"][0]["severity"] == severity
            await api.patch(
                target, headers=admin, json={"source": "TEST ONLY newer source"}
            )
            assert (await checked([a, b], "UNKNOWN"))["rules"] == []
            listing = await api.get(base, headers=admin)
            assert any(r["id"] == rule["id"] for r in listing.json()["data"])
            assert (
                await api.patch(
                    target, headers=patient_headers, json={"is_reviewed": True}
                )
            ).status_code == 403
            assert (
                await api.delete(target, headers=patient_headers)
            ).status_code == 403
            deletes = await asyncio.gather(
                *(api.delete(target, headers=admin) for _ in range(2))
            )
            assert all(d.status_code == 204 and d.content == b"" for d in deletes)
            assert (
                await api.patch(target, headers=admin, json={"is_reviewed": True})
            ).status_code == 404
            assert (
                await api.delete(base + "/" + str(uuid4()), headers=admin)
            ).status_code == 404
            assert (await checked([a, b], "UNKNOWN"))["rules"] == []
            logs = db.execute(
                """select action,details from public.audit_logs
                where entity='drug_interaction_rules' and entity_id=%s and actor_id=%s
                order by timestamp""",
                (rule["id"], admin_id),
            ).fetchall()
            assert [row[0] for row in logs] == [
                "CREATE_RULE",
                *(["UPDATE_RULE"] * 5),
                "DELETE_RULE",
            ]
            assert json.loads(logs[1][1])["after"]["reviewed_by"] == str(admin_id)
            assert json.loads(logs[-2][1])["before"]["source"] == "TEST ONLY source A"
    finally:
        with db.transaction():
            db.execute(
                "delete from public.drug_interaction_rules where drug_a_id=any(%s)",
                (products,),
            )
            db.execute("delete from public.drugs where id=any(%s)", (products,))
