"""Opt-in HTTP integration suite for the local eldermed-dev stack."""

import os
from datetime import UTC, datetime
from uuid import uuid4

import httpx
import pytest
from fastapi import Depends

from app.auth.profiles import require_patient_access, require_verified_doctor
from app.main import create_app

pytestmark = [
    pytest.mark.anyio,
    pytest.mark.skipif(
        os.getenv("ELDERMED_TEST_LOCAL_AUTH") != "1",
        reason="requires dedicated local Supabase development services",
    ),
]


async def test_supabase_sessions_and_authorization(actors):
    settings, users, db = actors
    app = create_app(settings)

    # Exercise reusable dependencies without exposing clinical endpoints in the app.
    @app.get(
        "/test/patient/{patient_id}", dependencies=[Depends(require_patient_access)]
    )
    def patient_probe():
        return True

    @app.get("/test/clinical", dependencies=[Depends(require_verified_doctor)])
    def clinical_probe():
        return True

    async with httpx.AsyncClient(
        transport=httpx.ASGITransport(app=app), base_url="http://test"
    ) as api:
        me = "/api/v1/auth/me"
        register = "/api/v1/auth/register-profile"
        patient_id, patient = users["orang_tua"]
        family_id, family = users["anak"]
        doctor_id, doctor = users["dokter"]
        _, admin = users["admin"]
        target = f"/api/v1/admin/users/{doctor_id}/verification"
        decision = {"verification_status": "VERIFIED"}
        assert (await api.get(me)).status_code == 401
        assert (
            await api.get(me, headers={"Authorization": "Bearer invalid"})
        ).status_code == 401
        token = patient["Authorization"].split()[1]
        header, claims, signature = token.split(".")
        changed = ("A" if signature[0] != "A" else "B") + signature[1:]
        denied = await api.get(
            me, headers={"Authorization": f"Bearer {header}.{claims}.{changed}"}
        )
        assert denied.status_code == 401
        assert (await api.get(me, headers=patient)).status_code == 404
        forbidden_profile = {
            "role": "admin",
            "name": "Fixture",
            "phone": "081234567890",
            "consent_accepted_at": datetime.now(UTC).isoformat(),
        }
        refused = await api.post(register, headers=patient, json=forbidden_profile)
        assert refused.status_code == refused.json()["code"] == 422
        assert (await api.get(me, headers=patient)).status_code == 404
        for role, (uid, headers) in users.items():
            if role != "admin":
                payload = dict(
                    role=role,
                    name="Fixture " + role,
                    phone="081234567890",
                    consent_accepted_at=datetime.now(UTC).isoformat(),
                )
                if role == "dokter":
                    payload.update(
                        str_number=str(uid), sip_number="TEST-SIP", hospital="TEST"
                    )
                    bad = await api.post(
                        register,
                        headers=headers,
                        json=payload | {"partner_hospital_id": str(uuid4())},
                    )
                    assert bad.status_code == 422
                    assert (await api.get(me, headers=headers)).status_code == 404
                result = await api.post(register, headers=headers, json=payload)
                assert result.status_code == result.json()["code"] == 201, result.text
                assert (
                    await api.post(register, headers=headers, json=payload)
                ).status_code == 200
                assert (
                    await api.post(
                        register, headers=headers, json=payload | {"name": "Other"}
                    )
                ).status_code == 409
            result = await api.get(me, headers=headers)
            assert result.status_code == 200
            profile = result.json()["data"]
            assert profile["id"] == str(uid) and profile["role"] == role
            if role == "dokter":
                assert profile["doctor_credential"]["verification_status"] == "PENDING"
        assert (await api.get("/test/clinical", headers=doctor)).status_code == 403
        for headers in [patient, family, doctor]:
            assert (
                await api.patch(target, headers=headers, json=decision)
            ).status_code == 403
        for _ in range(2):
            result = await api.patch(target, headers=admin, json=decision)
            assert result.status_code == 200
            assert (
                result.json()["data"]["doctor_credential"]["verification_status"]
                == "VERIFIED"
            )
        assert (
            db.execute(
                """select count(*) from public.audit_logs where entity_id=%s
                             and action='DOCTOR_VERIFICATION'""",
                (doctor_id,),
            ).fetchone()[0]
            == 1
        )
        assert (await api.get("/test/clinical", headers=doctor)).status_code == 200
        probe = f"/test/patient/{patient_id}"
        assert (await api.get(probe, headers=patient)).status_code == 200
        for headers in [family, doctor, admin]:
            assert (await api.get(probe, headers=headers)).status_code == 403
        db.execute(
            """insert into public.patient_links
                   (patient_id,linked_user_id,linked_role,relation,consent_status)
               values (%s,%s,'anak','TEST','ACTIVE'), (%s,%s,'dokter','TEST','ACTIVE')
            """,
            (patient_id, family_id, patient_id, doctor_id),
        )
        for headers in [family, doctor]:
            assert (await api.get(probe, headers=headers)).status_code == 200
        db.execute(
            "update public.patient_links set consent_status='REVOKED' "
            "where linked_user_id=%s",
            (family_id,),
        )
        assert (await api.get(probe, headers=family)).status_code == 403
        assert (
            await api.patch(
                target, headers=admin, json={"verification_status": "REJECTED"}
            )
        ).status_code == 200
        assert (await api.get(probe, headers=doctor)).status_code == 403
        db.execute(
            "update public.profiles set is_active=false where id=%s", (family_id,)
        )
        assert (await api.get(me, headers=family)).status_code == 403
