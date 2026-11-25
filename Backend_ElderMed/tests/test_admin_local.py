import asyncio
import os
from datetime import UTC, datetime
from uuid import uuid4

import httpx
import pytest
from pydantic import SecretStr

from app.main import create_app

pytestmark = [
    pytest.mark.anyio,
    pytest.mark.skipif(
        os.getenv("ELDERMED_TEST_LOCAL_AUTH") != "1", reason="requires local Supabase"
    ),
]


def client(settings):
    return httpx.AsyncClient(
        transport=httpx.ASGITransport(app=create_app(settings)),
        base_url="http://test/api/v1/",
    )


def address(db, uid):
    return db.execute("select email from auth.users where id=%s", (uid,)).fetchone()[0]


def user(email, role="anak"):
    return dict(name="TEST ONLY", phone="081234567890", email=email, role=role)


async def test_all_admin_operations_require_active_admin(setup_schedules):
    settings, users, db, _, _ = setup_schedules
    app = create_app(settings)
    paths = app.openapi()["paths"]
    async with client(settings) as api:
        for path, operations in paths.items():
            if not path.startswith("/api/v1/admin/"):
                continue
            endpoint = path.replace("/api/v1/", "").replace("{id}", str(uuid4()))
            for method in operations:
                for headers, expected in [
                    ({}, 401),
                    (users["orang_tua"][1], 403),
                    (users["anak"][1], 403),
                    (users["dokter"][1], 403),
                ]:
                    response = await api.request(method, endpoint, headers=headers)
                    assert response.status_code == expected, (
                        method,
                        endpoint,
                        response.text,
                    )
        doctor_id = users["dokter"][0]
        conflict = await api.patch(
            f"admin/users/{doctor_id}", headers=users["admin"][1], json={"role": "anak"}
        )
        assert conflict.status_code == 409
        assert db.execute(
            """select verification_status from public.doctor_credentials
               where user_id=%s""",
            (doctor_id,),
        ).fetchone() == ("VERIFIED",)
        assert db.execute(
            "select count(*) from public.audit_logs where entity_id=%s", (doctor_id,)
        ).fetchone() == (0,)
        db.execute(
            "update public.profiles set is_active=false where id=%s",
            (users["admin"][0],),
        )
        assert (
            await api.get("admin/audit-logs", headers=users["admin"][1])
        ).status_code == 403


async def test_users_hospitals_and_audit(actors):
    settings, users, db = actors
    admin_id, admin = users["admin"]
    doctor_id, doctor = users["dokter"]
    hospital_body = dict(
        name="TEST hospital",
        type="RS",
        address="TEST",
        city="TEST city",
        phone="TEST",
        specialties=["GeriatriTEST"],
        operating_hours="TEST",
    )
    async with client(settings) as api:
        hospital = await api.post(
            "admin/partner-hospitals", headers=admin, json=hospital_body
        )
        assert hospital.status_code == 201, hospital.text
        hid = hospital.json()["data"]["id"]
        path = "admin/partner-hospitals/" + hid
        public = "partner-hospitals/" + hid
        try:
            assert (await api.get(public)).status_code == 404
            assert (
                await api.get("partner-hospitals", params={"query": "GeriatriTEST"})
            ).json()["data"] == []
            assert any(
                r["id"] == hid
                for r in (
                    await api.get("admin/partner-hospitals", headers=admin)
                ).json()["data"]
            )
            for _ in range(2):
                assert (
                    await api.patch(
                        path, headers=admin, json={"is_verified_partner": True}
                    )
                ).status_code == 200
            assert (await api.get(public)).json()["data"]["specialties"] == [
                "GeriatriTEST"
            ]
            assert [
                r["id"]
                for r in (
                    await api.get("partner-hospitals", params={"query": "geriatritest"})
                ).json()["data"]
            ] == [hid]
            creds = dict(
                str_number="STR-" + str(uuid4()),
                sip_number="SIP-TEST",
                hospital="TEST hospital",
                partner_hospital_id=hid,
            )
            body = user(address(db, doctor_id), "dokter") | creds
            created = await api.post("admin/users", headers=admin, json=body)
            assert created.status_code == 201, created.text
            assert (
                created.json()["data"]["doctor_credential"]["verification_status"]
                == "PENDING"
            )
            assert created.json()["data"]["consent_accepted_at"] is None
            own_form = {k: v for k, v in body.items() if k != "email"}
            own_form["consent_accepted_at"] = datetime.now(UTC).isoformat()
            for _ in range(2):
                result = await api.post(
                    "auth/register-profile", headers=doctor, json=own_form
                )
                assert result.status_code == 200, result.text
                assert result.json()["data"]["consent_accepted_at"]
            assert (
                await api.post("admin/users", headers=admin, json=body)
            ).status_code == 409
            target = f"admin/users/{doctor_id}"
            verify = {"verification_status": "VERIFIED"}
            for _ in range(2):
                assert (
                    await api.patch(
                        target + "/verification", headers=admin, json=verify
                    )
                ).status_code == 200
            assert (
                await api.patch(
                    target, headers=admin, json={"verification_status": "VERIFIED"}
                )
            ).status_code == 422
            assert (await api.delete(path, headers=admin)).status_code == 409
            patched = await api.patch(
                target, headers=admin, json={"sip_number": "SIP-NEW"}
            )
            assert (
                patched.json()["data"]["doctor_credential"]["verification_status"]
                == "PENDING"
            )
            listed = (
                await api.get("admin/users", params={"role": "dokter"}, headers=admin)
            ).json()["data"]
            assert str(doctor_id) in {p["id"] for p in listed}
            assert all(p["role"] == "dokter" for p in listed)
            assert (
                await api.patch(
                    target, headers=admin, json={"email": "wrong@example.invalid"}
                )
            ).status_code == 409
            for _ in range(2):
                assert (await api.delete(target, headers=admin)).status_code == 204
            assert (await api.get("auth/me", headers=doctor)).status_code == 403
            assert (
                await api.patch(
                    target,
                    headers=admin,
                    json={"role": "anak", "is_active": True, "family_relation": "TEST"},
                )
            ).status_code == 200
            assert (await api.get("auth/me", headers=doctor)).json()["data"][
                "role"
            ] == "anak"
            assert (await api.delete(path, headers=admin)).status_code == 204
            assert (await api.get(public)).status_code == 404
            logs = (await api.get("admin/audit-logs", headers=admin)).json()["data"]
            logs = [r for r in logs if r["entity_id"] in (hid, str(doctor_id))]
            consent = [r for r in logs if r["action"] == "PROFILE_CONSENT_ACCEPTED"]
            assert len(consent) == 1 and consent[0]["actor_id"] == str(doctor_id)
            assert consent[0]["actor_role"] == "dokter"
            assert all(
                row["actor_id"] == str(admin_id)
                and row["actor_role"] == "admin"
                and row["actor_name"] == "Fixture admin"
                for row in logs
                if row["action"] != "PROFILE_CONSENT_ACCEPTED"
            )
            assert sum(r["action"] == "DOCTOR_VERIFICATION" for r in logs) == 1
            assert [
                r["details"] for r in logs if r["action"] == "CREDENTIAL_REVIEW_RESET"
            ] == ["VERIFIED->PENDING"]
            assert [r["action"] for r in logs if r["entity_id"] == hid] == [
                "DELETE_HOSPITAL",
                "UPDATE_HOSPITAL",
                "CREATE_HOSPITAL",
            ]
            filtered = (
                await api.get(
                    "admin/audit-logs", headers=admin, params={"entity": "profiles"}
                )
            ).json()["data"]
            assert all(r["entity"] == "profiles" for r in filtered)
            filtered = [r for r in filtered if r["entity_id"] == str(doctor_id)]
            assert [r["action"] for r in filtered] == ["UPDATE_USER"] * 3 + [
                "PROFILE_CONSENT_ACCEPTED",
                "CREATE_USER",
            ]
            assert not any(
                secret in str(logs)
                for secret in (body["email"], body["str_number"], body["sip_number"])
            )
        finally:
            db.execute(
                """update public.doctor_credentials set partner_hospital_id=null
                   where user_id=%s""",
                (doctor_id,),
            )
            db.execute("delete from public.partner_hospitals where id=%s", (hid,))


async def test_new_identity_and_recoverable_provisioning(actors):
    settings, users, db = actors
    settings.supabase_admin_key = SecretStr(os.environ["ELDERMED_TEST_ADMIN_KEY"])
    admin = users["admin"][1]
    stranger = f"eldermed-test-{uuid4().hex}@example.invalid"
    async with client(settings) as api:
        try:
            # Fail after Auth has committed, then resume with the same GoTrue identity.
            number = str(uuid4())
            info = dict(str_number=number, sip_number="SIP-TEST", hospital="TEST ONLY")
            original = user(address(db, users["dokter"][0]), "dokter") | info
            assert (
                await api.post("admin/users", headers=admin, json=original)
            ).status_code == 201
            body = user(stranger, "dokter") | info
            failed = await api.post("admin/users", headers=admin, json=body)
            assert failed.status_code == 409, failed.text
            uid = db.execute(
                "select id from auth.users where email=%s", (stranger,)
            ).fetchone()[0]
            assert db.execute(
                "select count(*) from public.profiles where id=%s", (uid,)
            ).fetchone() == (0,)
            saved = await api.post(
                "admin/users", headers=admin, json=body | {"str_number": str(uuid4())}
            )
            assert saved.status_code == 201, saved.text
            assert saved.json()["data"]["id"] == str(uid)
            assert db.execute(
                "select count(*) from public.audit_logs where entity_id=%s", (uid,)
            ).fetchone() == (1,)
        finally:
            row = db.execute(
                "select id from auth.users where email=%s", (stranger,)
            ).fetchone()
            if row:
                with db.transaction():
                    db.execute("delete from public.audit_logs where entity_id=%s", row)
                    db.execute(
                        "delete from public.doctor_credentials where user_id=%s", row
                    )
                    db.execute("delete from public.profiles where id=%s", row)
                key = settings.supabase_admin_key.get_secret_value()
                resp = httpx.delete(
                    str(settings.supabase_url).rstrip("/")
                    + "/auth/v1/admin/users/"
                    + str(row[0]),
                    headers={"apikey": key, "Authorization": "Bearer " + key},
                )
                assert resp.is_success


async def test_two_admins_cannot_remove_each_other(actors):
    settings, users, db = actors
    a, first = users["admin"]
    b, second = users["anak"]
    existing = db.execute(
        """select count(*) from public.profiles
           where role='admin' and is_active and id<>%s""",
        (a,),
    ).fetchone()[0]
    async with client(settings) as api:
        assert (
            await api.post(
                "admin/users", headers=first, json=user(address(db, b), "admin")
            )
        ).status_code == 201
        responses = await asyncio.gather(
            api.delete(f"admin/users/{b}", headers=first),
            api.delete(f"admin/users/{a}", headers=second),
        )
        assert sorted(r.status_code for r in responses) == [204, 403]
        assert db.execute(
            "select count(*) from public.profiles where role='admin' and is_active"
        ).fetchone() == (existing + 1,)
        winner, headers = (a, first) if responses[0].status_code == 204 else (b, second)
        result = await api.delete(f"admin/users/{winner}", headers=headers)
        assert result.status_code == (204 if existing else 409)
