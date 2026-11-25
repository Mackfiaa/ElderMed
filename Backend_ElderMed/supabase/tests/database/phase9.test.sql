begin;
create extension if not exists pgtap with schema extensions;
set local search_path=public,extensions,pg_temp;
select plan(6);

select is((select start_at from eldermed_private.adherence_window(
    'Asia/Jakarta', 7, '2026-11-23 17:05Z')), '2026-11-17 17:00Z'::timestamptz,
    'Weekly range includes the current Jakarta day and six preceding dates');
select is((select end_at from eldermed_private.adherence_window(
    'Asia/Jakarta', 28, '2026-11-23 17:05Z')), '2026-11-24 17:00Z'::timestamptz,
    'Upper boundary is the following local midnight');
select is((select end_at-start_at from eldermed_private.adherence_window(
    'America/New_York', 1, '2026-03-08 12:00Z')), interval '23 hours', 'Spring DST day');
select is((select end_at-start_at from eldermed_private.adherence_window(
    'America/New_York', 1, '2026-11-01 12:00Z')), interval '25 hours', 'Fall DST day');
select ok(not has_function_privilege('eldermed_auth_api',
    'eldermed_private.record_dose_event(public.dose_occurrences)','execute'),
    'API login cannot enqueue synthetic dose events');
select ok(not has_column_privilege('eldermed_auth_api','public.notifications','delivery_status','UPDATE'),
    'API login cannot mark inbox events as delivered');
select * from finish();
rollback;
