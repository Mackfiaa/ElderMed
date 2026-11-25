"""Fixtures for tests against the local ElderMed development stack."""

import os
import tomllib
from contextlib import ExitStack
from pathlib import Path
from secrets import token_urlsafe
from urllib.parse import urlsplit
from uuid import UUID, uuid4

import httpx
import psycopg
import pytest
from psycopg.conninfo import conninfo_to_dict

from app.config import Settings


@pytest.fixture
def anyio_backend():
    return "asyncio"


@pytest.fixture
def actors():
    settings = Settings()
    origin = str(settings.supabase_url).rstrip("/")
    dsn = settings.database_url.get_secret_value()
    config = Path(os.getenv("ELDERMED_TEST_STACK_CONFIG", "supabase/config.toml"))
    with config.open("rb") as stream:
        project = tomllib.load(stream)
    assert project["project_id"] == "eldermed-dev" or project["project_id"].startswith(
        "eldermed-test-"
    )
    assert urlsplit(origin).hostname == "127.0.0.1"
    assert urlsplit(origin).port == project["api"]["port"]
    params = conninfo_to_dict(dsn)
    assert (
        params["host"] == "127.0.0.1" and int(params["port"]) == project["db"]["port"]
    )
    admin_key = os.environ["ELDERMED_TEST_ADMIN_KEY"]
    admin_headers = {"apikey": admin_key, "Authorization": "Bearer " + admin_key}
    with ExitStack() as stack:
        auth = stack.enter_context(
            httpx.Client(base_url=origin + "/auth/v1", timeout=10)
        )
        db = stack.enter_context(psycopg.connect(dsn, autocommit=True))
        users = {}
        for role in ["orang_tua", "anak", "dokter", "admin"]:
            email = f"eldermed-test-{uuid4().hex}@example.invalid"
            password = token_urlsafe(32)
            created = auth.post(
                "/admin/users",
                headers=admin_headers,
                json={
                    "email": email,
                    "password": password,
                    "email_confirm": True,
                },
            )
            assert created.status_code in {200, 201}, created.status_code
            user_id = UUID(created.json()["id"])

            def cleanup(uid=user_id):
                with db.transaction():
                    db.execute(
                        "delete from public.audit_logs "
                        "where actor_id=%s or entity_id=%s",
                        (uid, uid),
                    )
                    db.execute(
                        "delete from public.patient_links "
                        "where linked_user_id=%s or patient_id=%s",
                        (uid, uid),
                    )
                    db.execute(
                        "delete from public.doctor_credentials where user_id=%s", (uid,)
                    )
                    db.execute("delete from public.profiles where id=%s", (uid,))
                assert auth.delete(
                    f"/admin/users/{uid}", headers=admin_headers
                ).is_success

            stack.callback(cleanup)
            login = auth.post(
                "/token",
                params={"grant_type": "password"},
                headers={
                    "apikey": settings.supabase_publishable_key.get_secret_value()
                },
                json={"email": email, "password": password},
            )
            assert login.is_success, login.status_code
            users[role] = (
                user_id,
                {"Authorization": "Bearer " + login.json()["access_token"]},
            )
            if role == "admin":
                db.execute(
                    """insert into public.profiles (id,role,name,email,phone)
                              values (%s,'admin','Fixture admin',%s,'TEST')""",
                    (user_id, email),
                )
        yield settings, users, db


@pytest.fixture
def setup_schedules(actors):
    settings, users, db = actors
    for role, (uid, _) in users.items():
        if role != "admin":
            db.execute(
                """insert into public.profiles(id,role,name,email,phone)
                       values(%s,%s,'TEST ONLY',%s,'TEST')""",
                (uid, role, f"{uid}@example.invalid"),
            )
    pid = users["orang_tua"][0]
    doctor = users["dokter"][0]
    family = users["anak"][0]
    db.execute(
        """insert into public.doctor_credentials
                  (user_id,str_number,sip_number,hospital,verification_status)
                  values (%s,%s,%s,'TEST ONLY','VERIFIED')""",
        (doctor, str(doctor), str(uuid4())),
    )
    link = uuid4()
    db.execute(
        """insert into public.patient_links
        (id,patient_id,linked_user_id,linked_role,relation,consent_status,can_scan)
        values (%s,%s,%s,'anak','TEST','ACTIVE',true),
               (gen_random_uuid(),%s,%s,'dokter','TEST','ACTIVE',false)""",
        (link, pid, family, pid, doctor),
    )
    product = uuid4()
    db.execute(
        """insert into public.drugs
        (id,generic_name,brand,strength,form,description,source,active_ingredients)
        values (%s,'TEST','TEST ONLY','TEST','TEST','TEST','PHASE8-TEST','{TEST}')""",
        (product,),
    )
    try:
        yield settings, users, db, link, product
    finally:
        with db.transaction():
            # Final rows are immutable. Remove only this disposable patient's fixtures.
            db.execute("set local session_replication_role=replica")
            db.execute("delete from public.notifications where patient_id=%s", (pid,))
            db.execute(
                "delete from public.dose_occurrences where patient_id=%s", (pid,)
            )
            db.execute(
                """delete from public.schedule_times where schedule_id in
                       (select id from public.schedules where patient_id=%s)""",
                (pid,),
            )
            db.execute("delete from public.schedules where patient_id=%s", (pid,))
            db.execute("delete from public.prescriptions where patient_id=%s", (pid,))
            db.execute("delete from public.drugs where id=%s", (product,))
