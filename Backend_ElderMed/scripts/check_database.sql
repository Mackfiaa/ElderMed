-- Run with "supabase db query --read-only --file scripts/check_database.sql".
-- regclass and regprocedure casts also fail fast if the required objects are missing.
with expected(name) as (
    values ('profiles'), ('doctor_credentials'), ('partner_hospitals'), ('patient_links'),
           ('link_tokens'), ('drugs'), ('drug_interaction_rules'), ('scan_events'),
           ('prescriptions'), ('schedules'), ('schedule_times'), ('dose_occurrences'),
           ('notifications'), ('audit_logs')
)
select current_database() as database_name,
       current_setting('server_version') as postgres_version,
       'auth.users'::regclass::text as identity_table,
       'auth.uid()'::regprocedure::text as identity_function,
       count(*) as application_tables,
       count(*) filter (where c.relrowsecurity) as rls_tables
from expected e join pg_catalog.pg_class c on c.oid = ('public.' || e.name)::regclass;
