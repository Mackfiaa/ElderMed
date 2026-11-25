begin;
create extension if not exists pgtap with schema extensions;
set local search_path = public, extensions, pg_temp;
select no_plan();

-- Synthetic identities are scoped to this transaction; nothing is provisioned in Auth.
create function pg_temp.fid(label text) returns uuid
language sql immutable as $$ select md5('eldermed-test-' || label)::uuid $$;

insert into auth.users (id) select pg_temp.fid(label)
from unnest(array['patient','other','family','doctor','admin']) label;
insert into profiles (id, role, name, email, phone)
select pg_temp.fid(label), role::eldermed_role, label, label || '@example.invalid', 'TEST'
from (values ('patient','orang_tua'), ('other','orang_tua'), ('family','anak'),
             ('doctor','dokter'), ('admin','admin')) u(label, role);
insert into doctor_credentials (user_id,str_number,sip_number,hospital)
values (pg_temp.fid('doctor'),'TEST-STR','TEST-SIP','Test');
insert into patient_links (patient_id,linked_user_id,linked_role,relation)
values (pg_temp.fid('patient'),pg_temp.fid('family'),'anak','TEST'),
       (pg_temp.fid('patient'),pg_temp.fid('doctor'),'dokter','TEST');
insert into schedules (id,patient_id,source,drug_name,dose,meal_rule,start_date)
values (pg_temp.fid('schedule'),pg_temp.fid('patient'),'MANUAL','TEST NAME','TEST','ANYTIME',current_date),
       (pg_temp.fid('other-schedule'),pg_temp.fid('other'),'MANUAL','TEST OTHER','TEST','ANYTIME',current_date);
insert into schedule_times (id,schedule_id,local_time)
values (pg_temp.fid('slot'),pg_temp.fid('schedule'),'08:00');
insert into dose_occurrences (id,schedule_id,patient_id,due_at,deadline_at,unique_key,drug_name,dose,meal_rule,source)
values (pg_temp.fid('dose'),pg_temp.fid('schedule'),pg_temp.fid('patient'),now(),now()+interval '15 minutes',
        'TEST-event','TEST NAME','TEST','ANYTIME','MANUAL');
insert into notifications (id,recipient_id,patient_id,occurrence_id,type,title,body)
values (pg_temp.fid('note'),pg_temp.fid('family'),pg_temp.fid('patient'),pg_temp.fid('dose'),'DOSE_REMINDER','TEST','TEST');
insert into link_tokens (id,patient_id,code_hash) values (pg_temp.fid('token'),pg_temp.fid('patient'),repeat('a',64));
insert into audit_logs (id,actor_id,action,entity,entity_id)
values (pg_temp.fid('audit'),pg_temp.fid('admin'),'TEST','profiles',pg_temp.fid('patient'));
insert into partner_hospitals (id,name,type,address,city,phone,operating_hours,is_verified_partner)
select pg_temp.fid(label),label,'TEST','TEST','TEST','TEST','TEST',visible
from (values ('visible',true),('hidden',false)) h(label,visible);

select ok((select count(*) = 14 and bool_and(relrowsecurity) from pg_class
    where relnamespace = 'public'::regnamespace and relname in ('profiles','doctor_credentials','partner_hospitals',
    'patient_links','link_tokens','drugs','drug_interaction_rules','scan_events','prescriptions','schedules',
    'schedule_times','dose_occurrences','notifications','audit_logs')), 'All 14 application tables enforce RLS');
select throws_ok($test$insert into doctor_credentials (user_id,str_number,sip_number,hospital)
    values (pg_temp.fid('family'),'BAD-STR','BAD-SIP','TEST')$test$,
    '23503', null, 'Doctor credentials require a doctor profile');
select throws_ok($test$insert into patient_links (patient_id,linked_user_id,linked_role,relation)
    values (pg_temp.fid('patient'),pg_temp.fid('family'),'anak','TEST')$test$,
    '23505', null, 'Only one open link per pair');
select throws_ok($test$update schedules set source='DOCTOR' where id=pg_temp.fid('schedule')$test$,
    '23514', null, 'Doctor schedule needs a prescription and catalogue drug');
select throws_ok($test$update dose_occurrences set patient_id=pg_temp.fid('other') where id=pg_temp.fid('dose')$test$,
    '23503', null, 'An occurrence belongs to the schedule patient');
select throws_ok($test$update schedule_times set weekday_pattern='{0,8}' where id=pg_temp.fid('slot')$test$,
    '23514', null, 'Weekdays are ISO 1 through 7');
select throws_ok($test$update notifications set patient_id=pg_temp.fid('other') where id=pg_temp.fid('note')$test$,
    '23503', null, 'Notifications cannot attach a dose to another patient');
select throws_ok($test$update dose_occurrences set deadline_at=due_at+interval '16 minutes' where id=pg_temp.fid('dose')$test$,
    '23514', null, 'Dose window is exactly 15 minutes');
select throws_ok($test$update dose_occurrences set status='ON_TIME', taken_at=deadline_at where id=pg_temp.fid('dose')$test$,
    '23514', null, 'Upper bound for confirmation is exclusive');
update dose_occurrences set status='ON_TIME', taken_at=due_at where id=pg_temp.fid('dose');
select throws_ok($test$delete from dose_occurrences where id=pg_temp.fid('dose')$test$,
    '23514', null, 'Final history survives deletion attempts');
select throws_ok($test$update dose_occurrences set status='MISSED', taken_at=null where id=pg_temp.fid('dose')$test$,
    '23514', null, 'Final outcome cannot change on retry');
select throws_ok($test$update link_tokens set used_at=expires_at, used_by_user_id=pg_temp.fid('family') where id=pg_temp.fid('token')$test$,
    '23514', null, 'Expired token cannot record a redemption at expiry');
update link_tokens set used_at=now(), used_by_user_id=pg_temp.fid('family') where id=pg_temp.fid('token');
select throws_ok($test$update link_tokens set used_at=null, used_by_user_id=null where id=pg_temp.fid('token')$test$,
    '23514', null, 'Consumed token cannot be reopened');
insert into drugs (id,generic_name,brand,strength,form,active_ingredients,description,source)
select pg_temp.fid(label),label,'TEST','TEST','TEST','{TEST}','TEST','TEST ONLY'
from unnest(array['product-a','product-b']) label;
insert into drug_interaction_rules (drug_a_id,drug_b_id,severity,rationale,source)
values (pg_temp.fid('product-a'),pg_temp.fid('product-b'),'UNKNOWN','TEST','TEST ONLY');
select throws_ok($test$insert into drug_interaction_rules (drug_a_id,drug_b_id,severity,rationale,source)
    values (pg_temp.fid('product-b'),pg_temp.fid('product-a'),'UNKNOWN','TEST','TEST ONLY')$test$,
    '23505', null, 'Reversed pair cannot duplicate an active rule');

insert into prescriptions (id, patient_id, doctor_id)
values (pg_temp.fid('rx'), pg_temp.fid('patient'), pg_temp.fid('doctor'));
select throws_ok($test$update schedules set source='DOCTOR', prescription_id=pg_temp.fid('rx'),
    drug_id=pg_temp.fid('product-a') where id=pg_temp.fid('other-schedule')$test$,
    '23503', null, 'Prescription cannot be attached to another patient');
insert into scan_events (id, actor_id, patient_id, confidence, status, package_count_detected, image_quality_ok)
values (pg_temp.fid('scan'), pg_temp.fid('patient'), pg_temp.fid('patient'), 0,
    'RETAKE_REQUIRED', 2, false);
select throws_ok($test$update scan_events set status='CONFIRMED', confirmed_drug_id=pg_temp.fid('product-a'),
    confirmed_strength='TEST' where id=pg_temp.fid('scan')$test$,
    '23514', null, 'Multiple packages cannot be confirmed');
select throws_ok($test$insert into dose_occurrences
    (schedule_id,patient_id,due_at,deadline_at,unique_key,drug_name,dose,meal_rule,source)
    select schedule_id,patient_id,due_at,deadline_at,'TEST-second-key',drug_name,dose,meal_rule,source
    from dose_occurrences where id=pg_temp.fid('dose')$test$,
    '23505', null, 'One schedule instant cannot generate a second dose');
set local role anon;
select ok(exists (select 1 from partner_hospitals where id = pg_temp.fid('visible')), 'Public directory includes verified partner');
select ok(not exists (select 1 from partner_hospitals where id = pg_temp.fid('hidden')), 'Public directory hides unverified partner');
select throws_ok($test$select id from profiles$test$,
    '42501', null, 'Anonymous access to profiles denied');
reset role;
select set_config('request.jwt.claim.sub', pg_temp.fid('patient')::text, true);
set local role authenticated;
select ok(exists (select 1 from schedules where id = pg_temp.fid('schedule')), 'Patient can read own schedule');
select ok(not exists (select 1 from schedules where id = pg_temp.fid('other-schedule')), 'Patient cannot read a different patient schedule');
select throws_ok($test$select code_hash from link_tokens$test$,
    '42501', null, 'Token digest not available to the client');
select throws_ok($test$update profiles set role='admin' where id=pg_temp.fid('patient')$test$,
    '42501', null, 'Profile role cannot be changed directly');
reset role;
select set_config('request.jwt.claim.sub', pg_temp.fid('family')::text, true);
set local role authenticated;
select ok(not exists (select 1 from schedules where id = pg_temp.fid('schedule')), 'Pending family link gives no clinical access');
reset role;
update patient_links set consent_status='ACTIVE' where patient_id=pg_temp.fid('patient');
reset role;
select set_config('request.jwt.claim.sub', pg_temp.fid('family')::text, true);
set local role authenticated;
select ok(exists (select 1 from schedules where id = pg_temp.fid('schedule')), 'Active family link reads schedule');
select ok(exists (select 1 from schedule_times where id = pg_temp.fid('slot')), 'Time slots follow schedule visibility');
select ok(not exists (select 1 from scan_events where id=pg_temp.fid('scan')),
    'A linked caregiver cannot read scans performed by the patient');
select ok(exists (select 1 from dose_occurrences where id = pg_temp.fid('dose')), 'Active family link reads final doses');
select ok(exists (select 1 from notifications where id = pg_temp.fid('note')), 'Active recipient can read the family inbox item');
select ok(not exists (select 1 from schedules where id = pg_temp.fid('other-schedule')), 'Family link is patient-specific');
reset role;
select set_config('request.jwt.claim.sub', pg_temp.fid('doctor')::text, true);
set local role authenticated;
select ok(not exists (select 1 from schedules where id = pg_temp.fid('schedule')), 'Pending doctor verification blocks clinical data');
reset role;
update doctor_credentials set verification_status='VERIFIED' where user_id=pg_temp.fid('doctor');
reset role;
select set_config('request.jwt.claim.sub', pg_temp.fid('doctor')::text, true);
set local role authenticated;
select ok(exists (select 1 from schedules where id = pg_temp.fid('schedule')), 'Verified linked doctor can read schedule');
select ok(not exists (select 1 from notifications where id = pg_temp.fid('note')), 'Doctors cannot read another inbox');
reset role;
update patient_links set consent_status='REVOKED' where linked_user_id=pg_temp.fid('family');
reset role;
select set_config('request.jwt.claim.sub', pg_temp.fid('family')::text, true);
set local role authenticated;
select ok(not exists (select 1 from dose_occurrences where id = pg_temp.fid('dose')), 'Revocation closes history access');
select ok(not exists (select 1 from notifications where id = pg_temp.fid('note')), 'Revocation hides previously linked clinical messages');
reset role;
select set_config('request.jwt.claim.sub', pg_temp.fid('admin')::text, true);
set local role authenticated;
select ok(exists (select 1 from audit_logs where id = pg_temp.fid('audit')), 'Admin can inspect audit history');
select ok(not exists (select 1 from schedules where id = pg_temp.fid('schedule')), 'Admin role alone cannot read patient schedules');
reset role;
update profiles set is_active=false where id=pg_temp.fid('doctor');
reset role;
select set_config('request.jwt.claim.sub', pg_temp.fid('doctor')::text, true);
set local role authenticated;
select ok(not exists (select 1 from schedules where id = pg_temp.fid('schedule')), 'Inactive account loses clinical access');
reset role;
set local role service_role;
select throws_ok($test$update audit_logs set details='changed' where id=pg_temp.fid('audit')$test$,
    '42501', null, 'Server role cannot overwrite audit history');
reset role;
select * from finish();
rollback;
