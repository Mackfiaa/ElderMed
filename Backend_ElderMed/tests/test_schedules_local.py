import asyncio
import os
from datetime import UTC, datetime, timedelta
from uuid import uuid4
from zoneinfo import ZoneInfo

import httpx
import psycopg
import pytest

from app.main import create_app
from app.schedules.worker import run_once

pytestmark = [
    pytest.mark.anyio,
    pytest.mark.skipif(
        os.getenv("ELDERMED_TEST_LOCAL_AUTH") != "1", reason="requires local Supabase"
    ),
]


def base_body(pid):
    day = datetime.now(ZoneInfo("Asia/Jakarta")).date() + timedelta(days=1)
    return dict(
        patient_id=str(pid),
        source="MANUAL",
        dose="TEST",
        meal_rule="ANYTIME",
        drug_name="TEST ONLY free",
        start_date=day.isoformat(),
        end_date=day.isoformat(),
        schedule_times=[{"local_time": "00:05"}],
    )


def client(settings):
    return httpx.AsyncClient(
        transport=httpx.ASGITransport(app=create_app(settings)),
        base_url="http://test/api/v1/",
    )


async def test_schedule_ownership_and_projection(setup_schedules):
    settings, users, db, link, product = setup_schedules
    pid, patient = users["orang_tua"]
    doc_id, doctor = users["dokter"]
    _, family = users["anak"]
    body = base_body(pid)
    async with client(settings) as api:
        assert (
            await api.get("schedules", params={"patient_id": str(pid)})
        ).status_code == 401
        assert (
            await api.post("schedules", headers=family, json=body)
        ).status_code == 403
        assert (
            await api.post("schedules", headers=doctor, json=body)
        ).status_code == 403
        assert (
            await api.post(
                "schedules",
                headers=patient,
                json=body | {"source": "DOCTOR", "drug_id": str(product)},
            )
        ).status_code == 403
        grant = await api.patch(
            f"links/{link}/consent",
            headers=patient,
            json={"consent_status": "ACTIVE", "can_manage_schedules": True},
        )
        assert grant.status_code == 200 and grant.json()["data"]["can_manage_schedules"]
        manual = await api.post("schedules", headers=family, json=body)
        assert manual.status_code == 201, manual.text
        schedule = manual.json()["data"]
        assert schedule["drug_id"] == "manual-" + schedule["id"]
        assert schedule["schedule_times"][0]["weekday_pattern"] == list(range(1, 8))
        path = "schedules/" + schedule["id"]
        slot_key = """select unique_key from public.dose_occurrences
                      where schedule_id=%s and not cancelled"""
        old_key = db.execute(slot_key, (schedule["id"],)).fetchone()[0]
        assert (
            await api.patch(path, headers=family, json={"dose": "REVISED"})
        ).status_code == 200
        new_key = db.execute(slot_key, (schedule["id"],)).fetchone()[0]
        assert new_key != old_key
        rx = await api.post(
            "schedules",
            headers=doctor,
            json=body | {"source": "DOCTOR", "drug_id": str(product)},
        )
        assert rx.status_code == 201, rx.text
        prescription = rx.json()["data"]
        assert (
            prescription["doctor_id"] == str(doc_id)
            and prescription["prescription_version"] == 1
        )
        rp = "schedules/" + prescription["id"]
        # This doctor can read the patient but cannot revise another doctor's order.
        with db.transaction(force_rollback=True):
            other = uuid4()
            db.execute("insert into auth.users(id) values (%s)", (other,))
            db.execute(
                """insert into public.profiles(id,role,name,email,phone)
                   values (%s,'dokter','TEST ONLY',%s,'TEST')""",
                (other, f"{other}@example.invalid"),
            )
            db.execute(
                """insert into public.doctor_credentials
                   (user_id,str_number,sip_number,hospital,verification_status)
                   values (%s,%s,%s,'TEST ONLY','VERIFIED')""",
                (other, str(other), str(uuid4())),
            )
            db.execute(
                """insert into public.patient_links
                   (patient_id,linked_user_id,linked_role,relation,consent_status)
                   values (%s,%s,'dokter','TEST','ACTIVE')""",
                (pid, other),
            )
            db.execute("set local role eldermed_auth_api")
            db.execute(
                "select set_config('request.jwt.claim.sub',%s,true)", (str(other),)
            )
            assert db.execute(
                "select eldermed_private.can_read_patient(%s)", (pid,)
            ).fetchone()[0]
            for archive in (False, True):
                with (
                    pytest.raises(psycopg.errors.InsufficientPrivilege),
                    db.transaction(),
                ):
                    db.execute(
                        "select eldermed_private.save_schedule(%s,'{}',%s)",
                        (prescription["id"], archive),
                    )
        for h in (patient, family):
            assert (
                await api.patch(rp, headers=h, json={"dose": "TEST 2"})
            ).status_code == 403
            assert (await api.delete(rp, headers=h)).status_code == 403
        revised = await api.patch(
            rp, headers=doctor, json={"dose": "TEST 2", "prescription_version": 1}
        )
        assert revised.json()["data"]["prescription_version"] == 2
        assert (
            await api.patch(
                rp, headers=doctor, json={"dose": "TEST old", "prescription_version": 1}
            )
        ).status_code == 409
        assert (
            await api.patch(path, headers=family, json={"end_date": "2000-01-01"})
        ).status_code == 422
        due = datetime.fromisoformat(body["start_date"] + "T00:05:00+07:00").astimezone(
            UTC
        )
        query = {
            "patient_id": str(pid),
            "start_date": due.isoformat(),
            "end_date": due.isoformat(),
        }
        for _ in range(2):
            reply = await api.get("dose-occurrences", headers=family, params=query)
            assert reply.status_code == 200, reply.text
            rows = reply.json()["data"]
            assert len(rows) == 2 and all(r["status"] == "UPCOMING" for r in rows)
            assert (
                next(r for r in rows if r["schedule_id"] == schedule["id"])[
                    "unique_key"
                ]
                == new_key
            )
        assert (
            await api.patch(
                path, headers=family, json={"schedule_times": [{"local_time": "13:15"}]}
            )
        ).status_code == 200
        rows = (
            await api.get("dose-occurrences", headers=patient, params=query)
        ).json()["data"]
        assert len(rows) == 1 and rows[0]["schedule_id"] == prescription["id"]
        assert (await api.delete(rp, headers=doctor)).status_code == 204
        assert (
            await api.get("dose-occurrences", headers=patient, params=query)
        ).json()["data"] == []
        revoked = await api.patch(
            f"links/{link}/consent", headers=patient, json={"consent_status": "REVOKED"}
        )
        assert not revoked.json()["data"]["can_manage_schedules"]
        assert (
            await api.get("schedules", headers=family, params={"patient_id": str(pid)})
        ).status_code == 403
        assert (await api.delete(path, headers=patient)).status_code == 204
        assert (
            await api.get("schedules", headers=patient, params={"patient_id": str(pid)})
        ).json()["data"] == []


async def test_worker_and_atomic_confirmation(setup_schedules):
    settings, users, db, _, _ = setup_schedules
    pid, patient = users["orang_tua"]
    _, family = users["anak"]
    async with client(settings) as api:
        created = await api.post("schedules", headers=patient, json=base_body(pid))
        assert created.status_code == 201, created.text
        sid = created.json()["data"]["id"]
        future_id, key = db.execute(
            "select id,unique_key from public.dose_occurrences where schedule_id=%s",
            (sid,),
        ).fetchone()

        def taken(occ, key, headers=patient):
            return api.post(
                f"dose-occurrences/{occ}/taken",
                headers=headers,
                json={"idempotency_key": key, "timestamp": "2000-01-01T00:00:00Z"},
            )

        assert (await taken(future_id, key)).status_code == 409

        def insert_event(minutes):
            return db.execute(
                """insert into public.dose_occurrences
                (schedule_id,patient_id,due_at,deadline_at,unique_key,
                 drug_name,dose,meal_rule,source)
                select %s,%s,t,t+interval '15 minutes',%s,
                       'TEST','TEST','ANYTIME','MANUAL'
                from (select now()+%s * interval '1 minute' as t) x
                returning id,unique_key""",
                (sid, pid, str(uuid4()), minutes),
            ).fetchone()

        current = insert_event(-1)
        expired = insert_event(-20)
        late = insert_event(-30)
        assert (await taken(*late)).status_code == 409
        assert (
            db.execute(
                "select status from public.dose_occurrences where id=%s", (late[0],)
            ).fetchone()[0]
            == "MISSED"
        )
        # Existing schedules without a cursor must catch up after worker downtime.
        legacy = db.execute(
            """insert into public.schedules
               (patient_id,source,drug_name,dose,meal_rule,start_date,end_date)
               select %s,'MANUAL','TEST ONLY','TEST','ANYTIME',d-3,d-2
               from (select (now() at time zone 'Asia/Jakarta')::date as d) local_day
               returning id""",
            (pid,),
        ).fetchone()[0]
        db.execute(
            """insert into public.schedule_times(schedule_id,local_time)
               values(%s,'06:00')""",
            (legacy,),
        )
        for _ in range(2):
            run_once(settings.database_url.get_secret_value())
            assert db.execute(
                """select count(*),bool_and(status='MISSED')
                   from public.dose_occurrences where schedule_id=%s""",
                (legacy,),
            ).fetchone() == (2, True)
        assert (
            db.execute(
                "select status from public.dose_occurrences where id=%s", (expired[0],)
            ).fetchone()[0]
            == "MISSED"
        )
        assert (
            db.execute(
                "select status from public.dose_occurrences where id=%s", (current[0],)
            ).fetchone()[0]
            == "DUE"
        )
        assert (await taken(*current, headers=family)).status_code == 403
        assert (await taken(current[0], key)).status_code == 409
        with db.transaction():
            db.execute(
                "select id from public.dose_occurrences where id=%s for update",
                (current[0],),
            )
            jobs = [asyncio.create_task(taken(*current)) for _ in range(2)]
            for _ in range(160):
                db.execute("select pg_stat_clear_snapshot()")
                cursor = db.execute("""select count(*) from pg_stat_activity
                    where wait_event_type='Lock' and query like '%take_dose%'""")
                waits = cursor.fetchone()[0]
                if waits >= 2:
                    break
                await asyncio.sleep(0.05)
        responses = await asyncio.gather(*jobs)
        assert waits >= 2 and all(r.status_code == 200 for r in responses)
        dose = responses[0].json()["data"]
        assert dose == responses[1].json()["data"] and dose["status"] == "ON_TIME"
        assert (
            datetime.fromisoformat(dose["due_at"])
            <= datetime.fromisoformat(dose["taken_at"])
            < datetime.fromisoformat(dose["deadline_at"])
        )
        assert (
            await api.delete("schedules/" + sid, headers=patient)
        ).status_code == 204
        assert (await taken(*current)).json()["data"] == dose
        assert (
            db.execute(
                """select count(*) from public.audit_logs where entity_id=%s
                             and action='DOSE_TAKEN'""",
                (current[0],),
            ).fetchone()[0]
            == 1
        )
