"""Run the real Flutter providers and login UI against a disposable local Supabase."""

import json
import os
import shutil
import socket
import subprocess
import threading
import time
from pathlib import Path
from secrets import token_urlsafe

import httpx
import pytest
import uvicorn
from pydantic import SecretStr
from test_scans_local import package_photo

from app.main import create_app

pytestmark = pytest.mark.skipif(
    os.getenv("ELDERMED_TEST_FLUTTER") != "1",
    reason="requires Flutter and local Supabase",
)


def test_flutter_integration(setup_schedules, tmp_path):
    settings, users, db, link_id, product = setup_schedules
    frontend = Path(__file__).resolve().parents[2] / "Frontend_ElderMed"
    flutter = os.getenv("FLUTTER_BIN") or shutil.which("flutter")
    assert flutter, "Set FLUTTER_BIN to the Flutter executable"
    pid = users["orang_tua"][0]
    admin_id = users["admin"][0]
    source = f"TEST-{admin_id}"
    fixture = {}
    auth_url = str(settings.supabase_url).rstrip("/")
    key = os.environ["ELDERMED_TEST_ADMIN_KEY"]
    for role, (uid, _) in users.items():
        password = token_urlsafe(30)
        result = httpx.put(
            f"{auth_url}/auth/v1/admin/users/{uid}",
            headers={"apikey": key, "Authorization": f"Bearer {key}"},
            json={"password": password},
        )
        assert result.is_success
        fixture[role] = {
            "id": str(uid),
            "email": result.json()["email"],
            "password": password,
        }
    db.execute(
        "update public.patient_links set consent_status='REVOKED' where id=%s",
        (link_id,),
    )
    sid = db.execute(
        """insert into public.schedules
        (patient_id,source,drug_name,dose,meal_rule,start_date)
        values (%s,'MANUAL','TEST ONLY','TEST','ANYTIME',current_date) returning id""",
        (pid,),
    ).fetchone()[0]
    db.execute(
        """insert into public.dose_occurrences
        (schedule_id,patient_id,due_at,deadline_at,unique_key,drug_name,dose,meal_rule,source)
        select %s,%s,t,t+interval '15 minutes',gen_random_uuid()::text,
        'TEST ONLY','TEST','ANYTIME','MANUAL'
        from (select now()-interval '1 minute' t) x""",
        (sid, pid),
    )
    photo = tmp_path / "package.png"
    photo.write_bytes(package_photo()[1])
    settings.link_token_key = SecretStr(token_urlsafe(48))
    with socket.socket() as listener:
        listener.bind(("127.0.0.1", 0))
        port = listener.getsockname()[1]
        server = uvicorn.Server(
            uvicorn.Config(create_app(settings), log_level="error", access_log=False)
        )
        worker = threading.Thread(
            target=server.run, kwargs={"sockets": [listener]}, daemon=True
        )
        worker.start()
        try:
            for _ in range(100):
                if server.started:
                    break
                time.sleep(0.05)
            assert server.started
            # Only public configuration and synthetic end-user logins go to Flutter.
            env = {k: v for k, v in os.environ.items() if not k.startswith("ELDERMED_")}
            env["ELDERMED_FLUTTER_FIXTURE"] = json.dumps(
                dict(
                    users=fixture, product=str(product), source=source, photo=str(photo)
                )
            )
            result = subprocess.run(
                [
                    flutter,
                    "--no-version-check",
                    "test",
                    "--no-pub",
                    "--reporter",
                    "expanded",
                    f"--dart-define=ELDERMED_API_URL=http://127.0.0.1:{port}/api/v1",
                    f"--dart-define=ELDERMED_SUPABASE_URL={auth_url}",
                    "--dart-define=ELDERMED_SUPABASE_PUBLISHABLE_KEY="
                    + settings.supabase_publishable_key.get_secret_value(),
                    "test/live_api_test.dart",
                ],
                cwd=frontend,
                env=env,
                timeout=360,
                check=False,
            )
            assert result.returncode == 0
            assert db.execute(
                "select count(*) from public.scan_events where patient_id=%s "
                "and status='CONFIRMED'",
                (pid,),
            ).fetchone() == (1,)
            assert db.execute(
                "select count(*) from public.audit_logs where actor_id=%s "
                "and action='DOSE_TAKEN'",
                (pid,),
            ).fetchone() == (1,)
        finally:
            server.should_exit = True
            worker.join(timeout=10)
            with db.transaction():
                db.execute("delete from public.scan_events where patient_id=%s", (pid,))
                db.execute("delete from public.link_tokens where patient_id=%s", (pid,))
                db.execute(
                    "delete from public.drug_interaction_rules where source=%s",
                    (source,),
                )
                db.execute("delete from public.drugs where source=%s", (source,))
                db.execute(
                    "delete from public.partner_hospitals where name=%s", (source,)
                )
