"""Read-only preflight and HTTP smoke checks for an ElderMed deployment."""

import argparse
import sys
from uuid import UUID

import httpx
import psycopg

from app.config import Settings
from app.scans.ocr import load_reader


class CheckFailed(Exception):
    """A diagnostic that is safe to print even when credentials are configured."""


def require(ok: bool, message: str) -> None:
    if not ok:
        raise CheckFailed(message)


def preflight() -> None:
    settings = Settings()
    for field in (
        "supabase_url",
        "supabase_publishable_key",
        "supabase_admin_key",
        "database_url",
        "link_token_key",
    ):
        require(bool(getattr(settings, field)), f"Missing ELDERMED_{field.upper()}")
    public_key = settings.supabase_publishable_key.get_secret_value()
    require(
        public_key != settings.supabase_admin_key.get_secret_value(),
        "Admin and publishable keys must be distinct",
    )
    response = httpx.get(
        str(settings.supabase_url).rstrip("/") + "/auth/v1/settings",
        headers={"apikey": public_key},
        timeout=10,
    )
    require(
        response.status_code == 200
        and isinstance(response.json().get("external"), dict),
        "Supabase Auth settings unavailable",
    )
    print("PASS Supabase Auth and server configuration")
    with psycopg.connect(
        settings.database_url.get_secret_value(), connect_timeout=5
    ) as db:
        db.execute("set transaction read only")
        db.execute("set local role eldermed_auth_api")
        db.execute("select id from public.partner_hospitals limit 0")
        protected = db.execute(
            "select bool_and(relrowsecurity) from pg_catalog.pg_class "
            "where oid in ('public.profiles'::regclass, "
            "'public.partner_hospitals'::regclass)"
        ).fetchone()[0]
        require(protected is True, "Missing RLS on profile or directory tables")
        for routine in ("prepare_adherence(uuid,integer)", "admin_identity(text)"):
            allowed = db.execute(
                "select has_function_privilege(current_user, to_regprocedure(%s), "
                "'execute')",
                (f"eldermed_private.{routine}",),
            ).fetchone()[0]
            require(
                allowed is True, f"Missing database migration or grant for {routine}"
            )
    worker_dsn = settings.dose_worker_database_url or settings.database_url
    with psycopg.connect(worker_dsn.get_secret_value(), connect_timeout=5) as db:
        db.execute("set transaction read only")
        db.execute("set local role eldermed_dose_worker")
        permitted = db.execute(
            "select has_function_privilege(current_user,"
            "'eldermed_private.worker_schedules()', 'execute') and "
            "has_function_privilege(current_user,"
            "'eldermed_private.tick_schedule(uuid)', 'execute')"
        ).fetchone()[0]
        require(permitted, "Missing dose worker grants")
    print("PASS runtime roles, directory access, profile RLS and database routines")
    load_reader(settings.ocr_model_dir.resolve())
    print("PASS English OCR loads offline")


def smoke(base_url: str) -> None:
    with httpx.Client(base_url=base_url.rstrip("/") + "/", timeout=10) as client:
        for path, status in (
            ("health", 200),
            ("api/v1/partner-hospitals", 200),
            ("api/v1/auth/me", 401),
        ):
            response = client.get(path)
            require(response.status_code == status, f"{path}: expected HTTP {status}")
            body = response.json()
            correlation = response.headers.get("X-Request-ID")
            require(
                isinstance(body, dict)
                and body.get("code") == status
                and "data" in body
                and isinstance(body.get("message"), str)
                and correlation is not None
                and body.get("request_id") == correlation
                and UUID(correlation).version == 4,
                f"{path}: invalid API envelope",
            )
            if path == "health":
                require(body["data"] == {"status": "ok"}, "Unexpected health response")
            elif status == 401:
                require(
                    body["data"] is None
                    and response.headers.get("WWW-Authenticate") == "Bearer",
                    "Missing authentication challenge",
                )
            else:
                require(isinstance(body["data"], list), "Directory response is invalid")
            print(f"PASS {path} HTTP {status}")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="action", required=True)
    commands.add_parser("preflight")
    http = commands.add_parser("smoke")
    http.add_argument("--base-url", default="http://127.0.0.1:8000")
    args = parser.parse_args()
    try:
        if args.action == "preflight":
            preflight()
        else:
            smoke(args.base_url)
    except CheckFailed as exc:
        print(f"FAIL {exc}", file=sys.stderr)
        return 1
    except Exception as exc:
        # Third-party exceptions can include DSNs, response bodies or settings.
        print(f"FAIL {args.action} ({type(exc).__name__})", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
