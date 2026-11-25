begin;
create extension if not exists pgtap with schema extensions;
set local search_path=public,extensions,pg_temp;
select no_plan();
select is(eldermed_private.dose_phase('2026-01-01 08:00Z','2026-01-01 08:15Z',
    '2026-01-01 07:59:59.999999Z')::text,'UPCOMING','Before due');
select is(eldermed_private.dose_phase('2026-01-01 08:00Z','2026-01-01 08:15Z',
    '2026-01-01 08:00Z')::text,'DUE','Due instant is inclusive');
select is(eldermed_private.dose_phase('2026-01-01 08:00Z','2026-01-01 08:15Z',
    '2026-01-01 08:14:59.999999Z')::text,'DUE','Last microsecond of window');
select is(eldermed_private.dose_phase('2026-01-01 08:00Z','2026-01-01 08:15Z',
    '2026-01-01 08:15Z')::text,'MISSED','Deadline is exclusive');
create function pg_temp.fid(s text) returns uuid language sql as
$$ select md5('eldermed-phase8-only-'||s)::uuid $$;
insert into auth.users(id) select pg_temp.fid(t) from unnest(array['jakarta','ny']) t;
insert into profiles(id,role,name,email,phone,timezone)
select pg_temp.fid(t),'orang_tua','TEST ONLY',t||'@example.invalid','TEST',z
from (values ('jakarta','Asia/Jakarta'),('ny','America/New_York')) p(t,z);
insert into schedules(id,patient_id,source,drug_name,dose,meal_rule,start_date,end_date)
select pg_temp.fid(k),pg_temp.fid(p),'MANUAL','TEST ONLY','TEST','ANYTIME',a::date,b::date
from (values ('weekday','jakarta','2026-03-01','2026-03-09'),
             ('gap','ny','2026-03-08','2026-03-08'),
             ('fold','ny','2026-11-01','2026-11-01')) v(k,p,a,b);
insert into schedule_times(schedule_id,local_time,weekday_pattern) values
    (pg_temp.fid('weekday'),'00:05','{1}'),
    (pg_temp.fid('gap'),'02:30','{7}'),(pg_temp.fid('fold'),'01:30','{7}');
do $$ declare k text; begin
    foreach k in array array['weekday','gap','fold'] loop
        perform eldermed_private.project_schedule(pg_temp.fid(k),'2026-11-02 00:00Z');
        perform eldermed_private.project_schedule(pg_temp.fid(k),'2026-11-02 00:00Z');
    end loop;
end $$;
select is((select array_agg(due_at order by due_at) from dose_occurrences
    where schedule_id=pg_temp.fid('weekday')),
    array['2026-03-01 17:05Z','2026-03-08 17:05Z']::timestamptz[],
    'Local Mondays on preceding UTC Sunday, end day inclusive, no duplicates');
select is((select count(*) from dose_occurrences where schedule_id=pg_temp.fid('gap')),
    0::bigint,'Nonexistent local slot is skipped');
select is((select array_agg(due_at) from dose_occurrences where schedule_id=pg_temp.fid('fold')),
    array['2026-11-01 06:30Z']::timestamptz[], 'Repeated local time produces one standard-time instant');
select ok(not has_function_privilege('eldermed_auth_api','eldermed_private.tick_schedule(uuid)','EXECUTE'),
    'HTTP role cannot run global worker');
select * from finish();
rollback;
