"""Refresh durable schedule projections independently of Flutter and HTTP traffic."""

import argparse
import logging
import time

import psycopg

from app.config import Settings


def run_once(dsn: str) -> None:
    with psycopg.connect(dsn, autocommit=True) as db:
        db.execute("set role eldermed_dose_worker")
        ids = db.execute("select * from eldermed_private.worker_schedules()").fetchall()
        failures = 0
        for (sid,) in ids:
            try:
                db.execute("select eldermed_private.tick_schedule(%s)", (sid,))
            except psycopg.Error as exc:
                failures += 1
                logging.error("Dose projection failed (SQLSTATE %s)", exc.sqlstate)
        if failures:
            raise RuntimeError(f"Dose projection failed for {failures} schedules")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--once", action="store_true")
    args = parser.parse_args()
    settings = Settings()
    uri = settings.dose_worker_database_url or settings.database_url
    if not uri:
        parser.error("Configure ELDERMED_DOSE_WORKER_DATABASE_URL")
    while True:
        try:
            run_once(uri.get_secret_value())
        except (psycopg.Error, RuntimeError):
            if args.once:
                raise
            logging.error("Dose worker will retry in 60 seconds")
        if args.once:
            return
        time.sleep(60)


if __name__ == "__main__":
    main()
