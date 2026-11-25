import asyncio
import os
from io import BytesIO
from uuid import uuid4

import httpx
import pytest
from PIL import Image, ImageDraw, ImageFont

from app.main import create_app
from app.scans import ocr

pytestmark = [
    pytest.mark.anyio,
    pytest.mark.skipif(
        os.getenv("ELDERMED_TEST_LOCAL_AUTH") != "1", reason="requires local Supabase"
    ),
]


def package_photo():
    image = Image.new("RGB", (680, 240), "white")
    drawing = ImageDraw.Draw(image)
    drawing.rectangle((10, 10, 669, 229), outline="black", width=3)
    font = ImageFont.load_default(size=52)
    drawing.text((42, 45), "DEMOTEST", font=font, fill="black")
    drawing.text((42, 122), "25 mg", font=font, fill="black")
    buffer = BytesIO()
    image.save(buffer, "PNG")
    return ("package.png", buffer.getvalue(), "image/png")


@pytest.fixture
def scan_setup(actors):
    settings, users, db = actors
    patient = users["orang_tua"][0]
    for role, (uid, _) in users.items():
        if role != "admin":
            db.execute(
                """insert into public.profiles (id,role,name,email,phone)
                          values (%s,%s,'Fixture',%s,'TEST')""",
                (uid, role, f"{uid}@example.invalid"),
            )
    product = uuid4()
    db.execute(
        """insert into public.drugs
            (id,brand,generic_name,strength,form,description,source,active_ingredients)
            values (%s,'DEMOTEST','Fixture','25 mg','TEST','TEST',
                    'PHASE5-TEST','{TEST}')""",
        (product,),
    )
    try:
        yield create_app(settings), users, db, patient, product
    finally:
        with db.transaction():
            db.execute("delete from public.scan_events where patient_id=%s", (patient,))
            db.execute("delete from public.drugs where id=%s", (product,))


@pytest.mark.skipif(
    os.getenv("ELDERMED_TEST_REAL_OCR") != "1",
    reason="requires official EasyOCR weights",
)
async def test_real_ocr_to_confirm(scan_setup):
    app, users, db, patient, drug = scan_setup
    headers = users["orang_tua"][1]
    async with httpx.AsyncClient(
        transport=httpx.ASGITransport(app=app), base_url="http://test"
    ) as api:
        result = await api.post(
            "/api/v1/ai/recognize", headers=headers, files={"file": package_photo()}
        )
        assert result.status_code == 200, result.text
        scan = result.json()["data"]
        assert set(scan) == {
            "scan_id",
            "actor_id",
            "patient_id",
            "image_path",
            "ocr_text",
            "candidate_drugs",
            "confidence",
            "needs_confirmation",
            "status",
            "package_count_detected",
            "image_quality_ok",
            "quality_message",
            "created_at",
        }
        assert "DEMOTEST" in scan["ocr_text"].upper()
        assert scan["status"] == "PENDING_CONFIRMATION" and scan["needs_confirmation"]
        assert scan["image_quality_ok"] and scan["image_path"] is None
        assert scan["patient_id"] == scan["actor_id"] == str(patient)
        candidate = next(
            c for c in scan["candidate_drugs"] if c["drug_id"] == str(drug)
        )
        assert set(candidate) == {
            "drug_id",
            "brand",
            "generic_name",
            "variant",
            "strength",
            "confidence",
        }
        assert 0.5 <= candidate["confidence"] <= 1
        url = f"/api/v1/scans/{scan['scan_id']}/confirm"
        body = dict(patient_id=str(patient), drug_id=str(drug), strength="25 mg")
        assert (
            await api.post(url, headers=headers, json=body | {"strength": "5 mg"})
        ).status_code == 409
        actions = await asyncio.gather(
            *(api.post(url, headers=headers, json=body) for _ in range(2))
        )
        for action in actions:
            assert action.status_code == 200, action.text
            assert action.json()["data"]["status"] == "CONFIRMED"
            assert action.json()["data"]["needs_confirmation"] is False
        saved = db.execute(
            """select confirmed_drug_id, confirmed_strength, status
               from public.scan_events where id=%s""",
            (scan["scan_id"],),
        ).fetchone()
        assert saved == (drug, "25 mg", "CONFIRMED")
        assert (
            db.execute(
                """select count(*) from public.audit_logs where action='CONFIRM_SCAN'
                             and entity_id=%s""",
                (scan["scan_id"],),
            ).fetchone()[0]
            == 1
        )


async def test_scan_boundaries_and_delegation(scan_setup, monkeypatch, tmp_path):
    app, users, db, patient, drug = scan_setup
    parent, family = users["orang_tua"][1], users["anak"][1]
    files = {"file": package_photo()}
    url = "/api/v1/ai/recognize"
    async with httpx.AsyncClient(
        transport=httpx.ASGITransport(app=app), base_url="http://test"
    ) as api:
        assert (await api.post(url, files=files)).status_code == 401
        for role in ["dokter", "admin"]:
            assert (
                await api.post(url, headers=users[role][1], files=files)
            ).status_code == 403
        assert (
            await api.post(url, headers=parent, files=[("file", files["file"])] * 2)
        ).status_code == 422
        assert (
            await api.post(
                url, headers=parent, files={"file": ("bad", b"x", "image/png")}
            )
        ).status_code == 422
        assert (
            await api.post(
                url, headers=parent, files={"file": ("bad", b"x", "text/plain")}
            )
        ).status_code == 415
        assert (
            await api.post(
                url,
                headers=parent,
                files={"file": ("big", b"x" * 8_030_000, "image/png")},
            )
        ).status_code == 413
        target = {"patient_id": str(patient)}
        assert (
            await api.post(url, headers=family, files=files, data=target)
        ).status_code == 403
        db.execute(
            """insert into public.patient_links
               (patient_id,linked_user_id,linked_role,relation,consent_status)
               values (%s,%s,'anak','TEST','ACTIVE')""",
            (patient, users["anak"][0]),
        )
        assert (
            await api.post(url, headers=family, files=files, data=target)
        ).status_code == 403
        db.execute(
            "update public.patient_links set can_scan=true where patient_id=%s",
            (patient,),
        )
        app.state.settings.ocr_model_dir = tmp_path
        assert (
            await api.post(url, headers=family, files=files, data=target)
        ).status_code == 503
        assert (
            db.execute(
                "select count(*) from public.scan_events where patient_id=%s",
                (patient,),
            ).fetchone()[0]
            == 0
        )
        monkeypatch.setattr(
            ocr, "extract", lambda *_: [ocr.TextBlock(text="Unmatched", confidence=0.8)]
        )
        fallback = await api.post(url, headers=family, files=files, data=target)
        assert fallback.json()["data"]["status"] == "FALLBACK_CATALOG"
        blank = BytesIO()
        Image.new("L", (64, 64)).save(blank, "PNG")
        retry = await api.post(
            url,
            headers=parent,
            files={"file": ("blank", blank.getvalue(), "image/png")},
        )
        assert retry.json()["data"]["status"] == "RETAKE_REQUIRED"
        monkeypatch.setattr(
            ocr, "extract", lambda *_: [ocr.TextBlock(text="DEMOTEST", confidence=0.84)]
        )
        result = await api.post(url, headers=family, files=files, data=target)
        scan = result.json()["data"]
        assert scan["actor_id"] == str(users["anak"][0])
        confirm = f"/api/v1/scans/{scan['scan_id']}/confirm"
        body = target | {"drug_id": str(drug), "strength": "25 mg"}
        assert (await api.post(confirm, headers=parent, json=body)).status_code == 404
        assert (
            await api.post(
                confirm, headers=family, json=body | {"drug_id": str(uuid4())}
            )
        ).status_code == 409
        db.execute("update public.drugs set archived_at=now() where id=%s", (drug,))
        assert (await api.post(confirm, headers=family, json=body)).status_code == 409
        db.execute(
            "update public.patient_links set consent_status='REVOKED' "
            "where patient_id=%s",
            (patient,),
        )
        assert (await api.post(confirm, headers=family, json=body)).status_code == 403
