import asyncio
import os
from secrets import token_urlsafe
from uuid import uuid4

import httpx
import pytest
from pydantic import SecretStr

from app.linking.service import digest_code
from app.main import create_app

pytestmark = [
    pytest.mark.anyio,
    pytest.mark.skipif(
        os.getenv("ELDERMED_TEST_LOCAL_AUTH") != "1", reason="requires local Supabase"
    ),
]


@pytest.fixture
def setup_links(actors):
    settings, users, db = actors
    settings.link_token_key = SecretStr(token_urlsafe(32))
    patient = users["orang_tua"][0]
    for role, (uid, _) in users.items():
        if role != "admin":
            db.execute(
                """insert into public.profiles(id,role,name,email,phone)
                          values (%s,%s,%s,%s,'TEST')""",
                (uid, role, "TEST ONLY " + role, f"{uid}@example.invalid"),
            )
    doctor = users["dokter"][0]
    db.execute(
        """insert into public.doctor_credentials
                  (user_id,str_number,sip_number,hospital,verification_status)
                  values (%s,%s,%s,'TEST ONLY','VERIFIED')""",
        (doctor, str(doctor), str(uuid4())),
    )
    try:
        yield create_app(settings), users, db
    finally:
        db.execute("delete from public.link_tokens where patient_id=%s", (patient,))


def client(app):
    return httpx.AsyncClient(
        transport=httpx.ASGITransport(app=app), base_url="http://test/api/v1/"
    )


async def test_racing_redemptions_and_patient_consent(setup_links):
    app, users, db = setup_links
    pid, patient = users["orang_tua"]
    _, admin = users["admin"]
    async with client(app) as api:
        assert (await api.get("link-tokens/latest", headers=patient)).json()[
            "data"
        ] is None
        issued = await api.post("link-tokens", headers=patient)
        assert (
            issued.status_code == 201 and issued.headers["cache-control"] == "no-store"
        )
        token = issued.json()["data"]
        assert len(token["display_code"]) == 6 and "code_hash" not in token

        async def redeem(role, secret):
            return await api.post(
                "links",
                headers=users[role][1],
                json={"code_or_qr_payload": secret, "relation": "TEST ONLY"},
            )

        async def check(role):
            return (
                await api.post(
                    "interactions/check",
                    headers=users[role][1],
                    json={"patient_id": str(pid), "medicine_ids": []},
                )
            ).status_code

        # Hold the token lock until both independently authenticated requests
        # are waiting inside PostgreSQL, then release them together.
        with db.transaction():
            db.execute(
                "select id from public.link_tokens where id=%s for update",
                (token["id"],),
            )
            jobs = [
                asyncio.create_task(redeem("anak", token["display_code"])),
                asyncio.create_task(redeem("dokter", token["qr_payload"])),
            ]
            for _ in range(160):
                db.execute("select pg_stat_clear_snapshot()")
                observed = db.execute(
                    """select count(*) from pg_stat_activity
                       where wait_event_type='Lock' and query like '%redeem_link_token%'
                    """
                )
                waits = observed.fetchone()[0]
                if waits >= 2:
                    break
                await asyncio.sleep(0.05)
        results = await asyncio.gather(*jobs)
        assert waits >= 2
        assert sorted(r.status_code for r in results) == [201, 409]
        idx = next(i for i, r in enumerate(results) if r.status_code == 201)
        role = ["anak", "dokter"][idx]
        other = ["dokter", "anak"][idx]
        actor = users[role][1]
        link = results[idx].json()["data"]
        assert link["consent_status"] == "PENDING" and link["linked_role"] == role
        assert link["patient_name"] is None and not link["can_scan"]
        assert await check(role) == 403
        assert (await api.get("links", headers=users[other][1])).json()["data"] == []
        assert (await redeem(other, token["display_code"])).status_code == 409
        assert (await api.get("link-tokens/active", headers=patient)).json()[
            "data"
        ] is None
        latest = (await api.get("link-tokens/latest", headers=patient)).json()["data"]
        assert latest["used_by_user_id"] == str(users[role][0])
        for entry in (
            latest,
            (await api.get("admin/link-tokens", headers=admin)).json()["data"][0],
        ):
            assert entry["display_code"] is None and entry["qr_payload"] is None
            assert "code_hash" not in entry
        consent = f"links/{link['id']}/consent"
        approval = {"consent_status": "ACTIVE"}
        if role == "anak":
            approval["can_scan"] = True
        assert (
            await api.patch(consent, headers=actor, json=approval)
        ).status_code == 403
        assert (
            await api.patch(consent, headers=admin, json=approval)
        ).status_code == 403
        for _ in range(2):
            assert (
                await api.patch(consent, headers=patient, json=approval)
            ).status_code == 200
        assert await check(role) == 200
        assert (await api.get("links", headers=actor)).json()["data"][0]["patient_name"]
        for _ in range(2):
            result = await api.patch(
                consent, headers=patient, json={"consent_status": "REVOKED"}
            )
            assert result.status_code == 200 and not result.json()["data"]["can_scan"]
        assert await check(role) == 403
        assert (await api.get("links", headers=actor)).json()["data"][0][
            "patient_name"
        ] is None
        assert (
            await api.patch(consent, headers=patient, json=approval)
        ).status_code == 409
        assert (await api.get("admin/links", headers=admin)).json()["data"][0][
            "id"
        ] == link["id"]
        actions = db.execute(
            """select action from public.audit_logs
            where entity_id=%s order by timestamp""",
            (link["id"],),
        ).fetchall()
        assert [a[0] for a in actions] == [
            "REQUEST_PATIENT_LINK",
            "PATIENT_LINK_CONSENT",
            "PATIENT_LINK_CONSENT",
        ]


async def test_rotation_expiry_and_durable_limit(setup_links):
    app, users, db = setup_links
    pid, patient = users["orang_tua"]
    uid, family = users["anak"]
    async with client(app) as api:
        assert (await api.post("link-tokens")).status_code == 401
        assert (await api.post("link-tokens", headers=family)).status_code == 403
        assert (await api.get("admin/link-tokens", headers=patient)).status_code == 403
        rotations = await asyncio.gather(
            *(api.post("link-tokens", headers=patient) for _ in range(2))
        )
        assert all(r.status_code == 201 for r in rotations)
        active = (await api.get("link-tokens/active", headers=patient)).json()["data"]
        old, new = sorted(
            [r.json()["data"] for r in rotations], key=lambda t: t["id"] == active["id"]
        )
        assert new["display_code"] != old["display_code"]
        material = db.execute(
            """select code_hash,expires_at-created_at from public.link_tokens
                                 where id=%s""",
            (new["id"],),
        ).fetchone()
        assert material[0] == digest_code(
            new["display_code"], app.state.settings.link_token_key
        )
        assert material[1].total_seconds() == 900
        expired = next(
            f"{n:06d}"
            for n in range(3)
            if f"{n:06d}" not in {new["display_code"], old["display_code"]}
        )
        db.execute(
            """insert into public.link_tokens
                      (patient_id,code_hash,created_at,expires_at)
                      values(%s,%s,now()-interval '15 minutes',now())""",
            (pid, digest_code(expired, app.state.settings.link_token_key)),
        )
        wrong_qr = new["qr_payload"].replace(new["id"], str(uuid4()))

        async def redeem(value):
            return await api.post(
                "links",
                headers=family,
                json={"code_or_qr_payload": value, "relation": "Anak"},
            )

        for bad in [
            expired,
            old["display_code"],
            wrong_qr,
            "malformed",
            old["qr_payload"],
        ]:
            response = await redeem(bad)
            assert response.status_code == 409
            assert response.json()["message"] == "Kode atau QR tidak dapat ditukar."
        denied = await redeem(new["display_code"])
        assert denied.status_code == 429 and int(denied.headers["retry-after"]) > 0
        db.execute(
            """update eldermed_private.link_redemption_limits set until_at=now()
                      where actor_id=%s""",
            (uid,),
        )
        accepted = await redeem(new["qr_payload"])
        assert accepted.status_code == 201
        link_id = accepted.json()["data"]["id"]
        consent = f"links/{link_id}/consent"
        assert (
            await api.patch(
                consent, headers=patient, json={"consent_status": "REJECTED"}
            )
        ).status_code == 200
        assert (
            await api.patch(consent, headers=patient, json={"consent_status": "ACTIVE"})
        ).status_code == 409
        assert (await api.get("links", headers=family)).json()["data"][0][
            "patient_name"
        ] is None


async def test_family_delegation_and_doctor_verification(setup_links):
    app, users, db = setup_links
    pid, patient = users["orang_tua"]
    _, family = users["anak"]
    doctor_id, doctor = users["dokter"]
    target = {"patient_id": str(pid), "medicine_ids": []}
    async with client(app) as api:

        async def issue():
            issued = await api.post("link-tokens", headers=patient)
            assert issued.status_code == 201
            return issued.json()["data"]["qr_payload"]

        async def claim(headers, qr):
            return await api.post(
                "links",
                headers=headers,
                json={"code_or_qr_payload": qr, "relation": "TEST ONLY"},
            )

        first = await claim(family, await issue())
        assert first.status_code == 201
        link_id = first.json()["data"]["id"]
        consent = f"links/{link_id}/consent"
        accept = {"consent_status": "ACTIVE"}
        assert (
            await api.patch(consent, headers=patient, json=accept)
        ).status_code == 200
        assert (
            await api.post("interactions/check", headers=family, json=target)
        ).status_code == 403
        for allowed in (True, False):
            result = await api.patch(
                consent, headers=patient, json=accept | {"can_scan": allowed}
            )
            assert result.json()["data"]["can_scan"] is allowed
            status = (
                await api.post("interactions/check", headers=family, json=target)
            ).status_code
            assert status == (200 if allowed else 403)

        second_qr = await issue()
        assert (await claim(family, second_qr)).status_code == 409
        db.execute(
            """update public.doctor_credentials set verification_status='PENDING'
                      where user_id=%s""",
            (doctor_id,),
        )
        pending = await claim(doctor, second_qr)
        assert pending.status_code == 201
        consent = f"links/{pending.json()['data']['id']}/consent"
        assert (
            await api.patch(consent, headers=patient, json=accept)
        ).status_code == 409
        assert (
            await api.post("interactions/check", headers=doctor, json=target)
        ).status_code == 403
        db.execute(
            """update public.doctor_credentials set verification_status='VERIFIED'
                      where user_id=%s""",
            (doctor_id,),
        )
        assert (
            await api.patch(consent, headers=patient, json=accept)
        ).status_code == 200
        assert (
            await api.post("interactions/check", headers=doctor, json=target)
        ).status_code == 200

        # Another authenticated patient cannot list, hydrate, or approve this link.
        outsider = uuid4()
        with db.transaction(force_rollback=True):
            db.execute("insert into auth.users(id) values(%s)", (outsider,))
            db.execute(
                """insert into public.profiles(id,role,name,email,phone)
                          values (%s,'orang_tua','TEST ONLY',%s,'TEST')""",
                (outsider, f"{outsider}@example.invalid"),
            )
            db.execute("set local role eldermed_auth_api")
            db.execute(
                "select set_config('request.jwt.claim.sub',%s,true)", (str(outsider),)
            )
            assert (
                db.execute(
                    "select * from eldermed_private.visible_patient_links(%s)",
                    (link_id,),
                ).fetchone()
                is None
            )
            assert (
                db.execute(
                    "select eldermed_private.decide_patient_link(%s,'REVOKED',null)",
                    (link_id,),
                ).fetchone()[0]
                == 404
            )
            assert (
                db.execute(
                    "select id from public.link_tokens where patient_id=%s", (pid,)
                ).fetchone()
                is None
            )
