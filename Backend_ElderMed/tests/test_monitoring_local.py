import asyncio
import os
from datetime import UTC, datetime, timedelta
from uuid import uuid4
from zoneinfo import ZoneInfo

import httpx
import pytest

from app.main import create_app
from app.schedules.worker import run_once

pytestmark = [
    pytest.mark.anyio,
    pytest.mark.skipif(
        os.getenv("ELDERMED_TEST_LOCAL_AUTH") != "1", reason="requires local Supabase"
    ),
]


def session(settings):
    return httpx.AsyncClient(
        transport=httpx.ASGITransport(app=create_app(settings)),
        base_url="http://test/api/v1/",
    )


def seed_schedule(db, pid):
    return db.execute(
        """insert into public.schedules
        (patient_id,source,drug_name,dose,meal_rule,start_date)
        values (%s,'MANUAL','TEST ONLY','TEST','ANYTIME',current_date) returning id""",
        (pid,),
    ).fetchone()[0]


def occurrence(db, sid, pid, due, status="UPCOMING", cancelled=False):
    key = str(uuid4())
    oid = db.execute(
        """insert into public.dose_occurrences
        (schedule_id,patient_id,due_at,deadline_at,unique_key,drug_name,dose,
         meal_rule,source,status,taken_at,cancelled)
        values (%s,%s,%s,%s,%s,'TEST','TEST','ANYTIME','MANUAL',%s,%s,%s)
        returning id""",
        (
            sid,
            pid,
            due,
            due + timedelta(minutes=15),
            key,
            status,
            due if status == "ON_TIME" else None,
            cancelled,
        ),
    ).fetchone()[0]
    return str(oid), key


async def test_history_and_stats_from_occurrences(setup_schedules):
    settings, users, db, _, _ = setup_schedules
    pid, patient = users["orang_tua"]
    family, doctor = users["anak"][1], users["dokter"][1]
    sid = seed_schedule(db, pid)
    now = datetime.now(UTC)
    # Keep the test away from midnight even when CI runs at a date boundary.
    zone = (
        "Asia/Jakarta"
        if 1 <= now.astimezone(ZoneInfo("Asia/Jakarta")).hour <= 21
        else "Europe/London"
    )
    db.execute("update public.profiles set timezone=%s where id=%s", (zone, pid))
    today = now.astimezone(ZoneInfo(zone)).replace(
        hour=0, minute=0, second=0, microsecond=0
    )
    params = {"patient_id": str(pid), "range": "daily"}
    async with session(settings) as api:

        async def read(path, headers, period):
            return await api.get(
                "adherence/" + path, headers=headers, params=params | {"range": period}
            )

        empty = (await read("stats", patient, "weekly")).json()["data"]
        assert (empty["numerator"], empty["denominator"], empty["percentage"]) == (
            0,
            0,
            0.0,
        )
        expected = []
        for days, status in [
            (28, "MISSED"),
            (27, "ON_TIME"),
            (7, "MISSED"),
            (6, "MISSED"),
            (1, "ON_TIME"),
            (0, "ON_TIME"),
        ]:
            expected.append(
                occurrence(db, sid, pid, today - timedelta(days=days), status)[0]
            )
        tomorrow = today + timedelta(days=1)
        later = occurrence(db, sid, pid, now + (tomorrow - now) / 2)[0]
        occurrence(db, sid, pid, tomorrow)
        occurrence(db, sid, pid, today + timedelta(seconds=1), cancelled=True)
        for period, ids, n, d, pct in [
            ("daily", expected[-1:], 1, 1, 100.0),
            ("weekly", expected[-3:], 2, 3, 66.7),
            ("monthly", expected[1:], 3, 5, 60.0),
        ]:
            rows = (await read("history", family, period)).json()["data"]
            assert [row["id"] for row in rows] == ids + [later]
            assert rows[-1]["status"] == "UPCOMING"
            result = (await read("stats", doctor, period)).json()["data"]
            assert result == dict(
                patient_id=str(pid),
                range=period,
                numerator=n,
                denominator=d,
                percentage=pct,
            )
        assert (await read("stats", patient, "yearly")).status_code == 422
        assert (await read("history", {}, "daily")).status_code == 401
        assert (await read("history", users["admin"][1], "daily")).status_code == 403
        db.execute(
            """update public.patient_links set consent_status='REVOKED'
               where patient_id=%s""",
            (pid,),
        )
        assert (await read("history", family, "daily")).status_code == 403
        assert (await read("stats", doctor, "weekly")).status_code == 403


async def test_worker_events_and_private_inboxes(setup_schedules):
    settings, users, db, family_link, _ = setup_schedules
    pid, patient = users["orang_tua"]
    family, doctor, admin = (users[k][1] for k in ("anak", "dokter", "admin"))
    sid = seed_schedule(db, pid)
    now = datetime.now(UTC)
    current, key = occurrence(db, sid, pid, now - timedelta(minutes=1))
    missed, _ = occurrence(db, sid, pid, now - timedelta(hours=1))
    occurrence(db, sid, pid, now + timedelta(hours=1))
    occurrence(db, sid, pid, now - timedelta(hours=2), cancelled=True)
    dsn = settings.database_url.get_secret_value()
    await asyncio.gather(*(asyncio.to_thread(run_once, dsn) for _ in range(2)))
    async with session(settings) as api:

        async def inbox(headers):
            response = await api.get("notifications", headers=headers)
            assert response.status_code == 200, response.text
            return response.json()["data"]

        p = await inbox(patient)
        assert {(n["type"], n["occurrence_id"]) for n in p} == {
            ("DOSE_REMINDER", current),
            ("DOSE_MISSED", missed),
        }
        assert all(not n["is_read"] and n["delivery_status"] == "QUEUED" for n in p)
        assert await inbox(admin) == []
        assert (await api.get("notifications")).status_code == 401
        assert (
            await api.patch("notifications/" + p[0]["id"] + "/read", headers=family)
        ).status_code == 404
        for _ in range(2):
            res = await api.post(
                f"dose-occurrences/{current}/taken",
                headers=patient,
                json={"idempotency_key": key, "timestamp": now.isoformat()},
            )
            assert res.status_code == 200
        run_once(dsn)
        for h in (family, doctor):
            rows = await inbox(h)
            assert [(n["type"], n["occurrence_id"]) for n in rows] == [
                ("DOSE_TAKEN", current),
                ("DOSE_MISSED", missed),
            ]
        rows = await inbox(family)
        for _ in range(2):
            assert (
                await api.patch(
                    "notifications/" + rows[0]["id"] + "/read", headers=family
                )
            ).status_code == 204
        assert [r["is_read"] for r in await inbox(family)] == [True, False]
        for _ in range(2):
            assert (
                await api.patch("notifications/read-all", headers=family)
            ).status_code == 204
        assert all(
            r["is_read"] and r["delivery_status"] == "QUEUED"
            for r in await inbox(family)
        )
        assert all(not r["is_read"] for r in await inbox(patient))
        db.execute(
            "update public.patient_links set consent_status='REVOKED' where id=%s",
            (family_link,),
        )
        db.execute(
            """update public.doctor_credentials set verification_status='PENDING'
               where user_id=%s""",
            (users["dokter"][0],),
        )
        assert await inbox(family) == await inbox(doctor) == []
        assert (
            await api.patch("notifications/" + rows[0]["id"] + "/read", headers=family)
        ).status_code == 404
        extra, _ = occurrence(db, sid, pid, now - timedelta(hours=3))
        run_once(dsn)
        assert db.execute(
            "select recipient_id from public.notifications where occurrence_id=%s",
            (extra,),
        ).fetchall() == [(pid,)]


async def test_restarted_worker_recovers_schedule_into_history_and_inbox(
    setup_schedules,
):
    settings, users, db, _, _ = setup_schedules
    pid, patient = users["orang_tua"]
    sid = seed_schedule(db, pid)
    yesterday = datetime.now(ZoneInfo("Asia/Jakarta")).date() - timedelta(days=1)
    db.execute(
        "update public.schedules set start_date=%s,end_date=%s where id=%s",
        (yesterday, yesterday, sid),
    )
    db.execute(
        """insert into public.schedule_times(schedule_id,local_time)
           values (%s,'08:00')""",
        (sid,),
    )
    for _ in range(2):
        run_once(settings.database_url.get_secret_value())
    assert db.execute(
        "select count(*) from public.dose_occurrences where schedule_id=%s", (sid,)
    ).fetchone() == (1,)
    async with session(settings) as api:
        stats_query = {"patient_id": str(pid), "range": "weekly"}
        archive = await api.delete(f"schedules/{sid}", headers=patient)
        assert archive.status_code == 204
        history = (
            await api.get("adherence/history", headers=patient, params=stats_query)
        ).json()["data"]
        assert len(history) == 1 and history[0]["status"] == "MISSED"
        for role in ("orang_tua", "anak", "dokter"):
            inbox = (await api.get("notifications", headers=users[role][1])).json()[
                "data"
            ]
            assert [(n["occurrence_id"], n["type"]) for n in inbox] == [
                (history[0]["id"], "DOSE_MISSED")
            ]
        stats = (
            await api.get("adherence/stats", headers=patient, params=stats_query)
        ).json()["data"]
        assert (stats["numerator"], stats["denominator"], stats["percentage"]) == (
            0,
            1,
            0.0,
        )
