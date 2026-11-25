-- Applied as one migration by the Supabase migration runner.
create schema eldermed_private;
revoke all on schema eldermed_private from public, anon, authenticated;
grant usage on schema eldermed_private to authenticated;

create type public.eldermed_role as enum ('orang_tua', 'anak', 'dokter', 'admin');
create type public.verification_status as enum ('PENDING', 'VERIFIED', 'REJECTED');
create type public.consent_status as enum ('PENDING', 'ACTIVE', 'REJECTED', 'REVOKED');
create type public.interaction_severity as enum ('SAFE', 'CAUTION', 'DANGEROUS', 'UNKNOWN');
create type public.scan_status as enum ('PENDING_CONFIRMATION', 'CONFIRMED', 'RETAKE_REQUIRED', 'FALLBACK_CATALOG');
create type public.schedule_source as enum ('DOCTOR', 'MANUAL');
create type public.meal_rule as enum ('BEFORE_MEAL', 'AFTER_MEAL', 'WITH_MEAL', 'ANYTIME');
create type public.dose_status as enum ('UPCOMING', 'DUE', 'ON_TIME', 'MISSED');
create type public.notification_type as enum ('DOSE_REMINDER', 'DOSE_TAKEN', 'DOSE_MISSED',
    'DANGEROUS_INTERACTION', 'LINK_REQUEST', 'LINK_APPROVED', 'PRESCRIPTION_UPDATED', 'SYSTEM');
create type public.delivery_status as enum ('QUEUED', 'SENT', 'DELIVERED', 'FAILED');

create table public.partner_hospitals (
    id uuid primary key default gen_random_uuid(),
    name text not null check (btrim(name) <> ''),
    type text not null,
    address text not null,
    city text not null,
    phone text not null,
    emergency_phone text,
    specialties text[] not null default '{}',
    description text,
    bpjs_supported boolean not null default false,
    geriatric_clinic_available boolean not null default false,
    distance_km numeric check (distance_km >= 0),
    is_verified_partner boolean not null default false,
    operating_hours text not null
);

create table public.profiles (
    id uuid primary key references auth.users(id) on delete restrict,
    role public.eldermed_role not null,
    name text not null check (btrim(name) <> ''),
    email text not null check (btrim(email) <> ''),
    phone text not null check (btrim(phone) <> ''),
    timezone text not null default 'Asia/Jakarta' check (btrim(timezone) <> ''),
    created_at timestamptz not null default now(),
    avatar_url text,
    consent_accepted_at timestamptz,
    family_relation text,
    is_active boolean not null default true,
    unique (id, role)
);
create unique index profiles_email_idx on public.profiles (lower(email));

create table public.doctor_credentials (
    user_id uuid primary key,
    doctor_role public.eldermed_role generated always as ('dokter'::public.eldermed_role) stored,
    foreign key (user_id, doctor_role) references public.profiles(id, role),
    str_number text not null unique check (btrim(str_number) <> ''),
    sip_number text not null check (btrim(sip_number) <> ''),
    hospital text not null,
    partner_hospital_id uuid references public.partner_hospitals(id),
    specialization text,
    verification_status public.verification_status not null default 'PENDING'
);

create table public.patient_links (
    id uuid primary key default gen_random_uuid(),
    patient_id uuid not null,
    patient_role public.eldermed_role generated always as ('orang_tua'::public.eldermed_role) stored,
    foreign key (patient_id, patient_role) references public.profiles(id, role),
    linked_user_id uuid not null,
    linked_role public.eldermed_role not null check (linked_role in ('anak','dokter')),
    foreign key (linked_user_id, linked_role) references public.profiles(id, role),
    relation text not null check (btrim(relation) <> ''),
    consent_status public.consent_status not null default 'PENDING',
    created_at timestamptz not null default now()
);
create unique index patient_links_open_idx on public.patient_links (patient_id, linked_user_id)
    where consent_status in ('PENDING','ACTIVE');
create index patient_links_actor_idx on public.patient_links (linked_user_id, consent_status, patient_id);

create table public.link_tokens (
    id uuid primary key default gen_random_uuid(),
    patient_id uuid not null,
    patient_role public.eldermed_role generated always as ('orang_tua'::public.eldermed_role) stored,
    foreign key (patient_id, patient_role) references public.profiles(id, role),
    code_hash text not null check (btrim(code_hash) <> ''),
    created_at timestamptz not null default now(),
    expires_at timestamptz not null default now() + interval '15 minutes',
    used_at timestamptz,
    used_by_user_id uuid references public.profiles(id),
    invalidated_at timestamptz,
    check (expires_at > created_at and expires_at <= created_at + interval '15 minutes'),
    check ((used_at is null) = (used_by_user_id is null)),
    check (used_at is null or (used_at >= created_at and used_at < expires_at and invalidated_at is null))
);
create unique index link_tokens_open_code_idx on public.link_tokens (code_hash)
    where used_at is null and invalidated_at is null;
create index link_tokens_patient_idx on public.link_tokens (patient_id, created_at desc);

create table public.drugs (
    id uuid primary key default gen_random_uuid(),
    generic_name text not null check (btrim(generic_name) <> ''),
    brand text not null, variant text, strength text not null, form text not null,
    active_ingredients text[] not null check (cardinality(active_ingredients) > 0),
    description text not null, benefits text[] not null default '{}',
    side_effects text[] not null default '{}', usage_notes text, tts_script text,
    source text not null check (btrim(source) <> ''), verified_at timestamptz,
    version integer not null default 1 check (version > 0), archived_at timestamptz
);

create table public.drug_interaction_rules (
    id uuid primary key default gen_random_uuid(),
    drug_a_id uuid not null references public.drugs(id),
    drug_b_id uuid not null references public.drugs(id),
    severity public.interaction_severity not null,
    rationale text not null check (btrim(rationale) <> ''),
    source text not null check (btrim(source) <> ''),
    reviewed_at timestamptz, recommendation text, archived_at timestamptz,
    check (drug_a_id <> drug_b_id)
);
create unique index drug_rules_pair_idx on public.drug_interaction_rules
    (least(drug_a_id, drug_b_id), greatest(drug_a_id, drug_b_id)) where archived_at is null;

create table public.scan_events (
    id uuid primary key default gen_random_uuid(),
    actor_id uuid not null references public.profiles(id), patient_id uuid not null,
    patient_role public.eldermed_role generated always as ('orang_tua'::public.eldermed_role) stored,
    foreign key (patient_id, patient_role) references public.profiles(id, role),
    image_path text, ocr_text text not null default '',
    candidates_json jsonb not null default '[]' check (jsonb_typeof(candidates_json) = 'array'),
    confidence numeric not null check (confidence between 0 and 1),
    status public.scan_status not null, package_count_detected integer not null check (package_count_detected >= 0),
    image_quality_ok boolean not null, quality_message text,
    confirmed_drug_id uuid references public.drugs(id), confirmed_strength text,
    created_at timestamptz not null default now(),
    check ((status = 'CONFIRMED') = (confirmed_drug_id is not null)),
    check ((confirmed_drug_id is null) = (confirmed_strength is null)),
    check (status <> 'CONFIRMED' or (image_quality_ok and package_count_detected = 1))
);
create index scan_patient_idx on public.scan_events (patient_id, created_at desc);

create table public.prescriptions (
    id uuid primary key default gen_random_uuid(),
    patient_id uuid not null,
    patient_role public.eldermed_role generated always as ('orang_tua'::public.eldermed_role) stored,
    foreign key (patient_id, patient_role) references public.profiles(id, role),
    doctor_id uuid not null references public.doctor_credentials(user_id),
    version integer not null default 1 check (version > 0),
    active boolean not null default true,
    unique (id, patient_id)
);
create index prescriptions_patient_idx on public.prescriptions (patient_id, doctor_id);

create table public.schedules (
    id uuid primary key default gen_random_uuid(),
    patient_id uuid not null,
    patient_role public.eldermed_role generated always as ('orang_tua'::public.eldermed_role) stored,
    foreign key (patient_id, patient_role) references public.profiles(id, role),
    drug_id uuid references public.drugs(id),
    drug_name text not null check (btrim(drug_name) <> ''), drug_strength text,
    source public.schedule_source not null, prescription_id uuid,
    foreign key (prescription_id, patient_id) references public.prescriptions(id, patient_id),
    dose text not null check (btrim(dose) <> ''), meal_rule public.meal_rule not null,
    start_date date not null, end_date date, notes text, active boolean not null default true,
    check ((source = 'DOCTOR') = (prescription_id is not null)),
    check (source = 'MANUAL' or drug_id is not null),
    check (end_date is null or end_date >= start_date),
    unique (id, patient_id)
);
create index schedules_patient_idx on public.schedules (patient_id, active);
create table public.schedule_times (
    id uuid primary key default gen_random_uuid(),
    schedule_id uuid not null references public.schedules(id),
    local_time time not null check (extract(second from local_time) = 0 and local_time < time '24:00'),
    weekday_pattern smallint[] not null default '{1,2,3,4,5,6,7}',
    check (cardinality(weekday_pattern) between 1 and 7
        and array_position(weekday_pattern, null) is null
        and weekday_pattern <@ array[1,2,3,4,5,6,7]::smallint[]),
    unique (schedule_id, local_time)
);

create table public.dose_occurrences (
    id uuid primary key default gen_random_uuid(),
    schedule_id uuid not null, patient_id uuid not null,
    foreign key (schedule_id, patient_id) references public.schedules(id, patient_id),
    due_at timestamptz not null, deadline_at timestamptz not null,
    status public.dose_status not null default 'UPCOMING', taken_at timestamptz,
    unique_key text not null unique check (btrim(unique_key) <> ''),
    drug_id uuid references public.drugs(id), drug_name text not null,
    dose text not null, meal_rule public.meal_rule not null, source public.schedule_source not null,
    check (deadline_at = due_at + interval '15 minutes'),
    check ((status = 'ON_TIME') = (taken_at is not null)),
    check (taken_at >= due_at and taken_at < deadline_at),
    unique (schedule_id, due_at), unique (id, patient_id)
);
create index dose_patient_due_idx on public.dose_occurrences (patient_id, due_at);
create index dose_deadline_idx on public.dose_occurrences (deadline_at)
    where status in ('UPCOMING','DUE');

create table public.notifications (
    id uuid primary key default gen_random_uuid(),
    recipient_id uuid not null references public.profiles(id), patient_id uuid references public.profiles(id),
    occurrence_id uuid, foreign key (occurrence_id, patient_id) references public.dose_occurrences(id, patient_id),
    check (occurrence_id is null or patient_id is not null),
    type public.notification_type not null, title text not null, body text not null,
    delivery_status public.delivery_status not null default 'QUEUED',
    severity public.interaction_severity, is_read boolean not null default false,
    created_at timestamptz not null default now()
);
create index notifications_inbox_idx on public.notifications (recipient_id, created_at desc);
create unique index notifications_dose_event_idx on public.notifications (recipient_id, occurrence_id, type)
    where occurrence_id is not null;

create table public.audit_logs (
    id uuid primary key default gen_random_uuid(),
    actor_id uuid not null references public.profiles(id),
    action text not null, entity text not null, entity_id uuid not null,
    timestamp timestamptz not null default now(), details text
);
create index audit_logs_entity_time_idx on public.audit_logs (entity, timestamp desc);

-- Helpers execute as the migration owner to avoid recursion through profile/link policies.
-- Their only caller-controlled argument is the target patient. Identity comes from Auth.
create function eldermed_private.active_role() returns public.eldermed_role
language sql stable security definer set search_path = '' as $$
    select role from public.profiles where id = (select auth.uid()) and is_active
$$;

create function eldermed_private.can_read_patient(target uuid) returns boolean
language sql stable security definer set search_path = '' as $$
    select exists (
        select 1 from public.profiles p
        where p.id = target and p.is_active and p.role = 'orang_tua'
          and (p.id = (select auth.uid()) or exists (
              select 1 from public.patient_links l
              join public.profiles viewer on viewer.id = l.linked_user_id and viewer.is_active
              where l.patient_id = p.id and l.linked_user_id = (select auth.uid())
                and l.consent_status = 'ACTIVE' and (
                    viewer.role = 'anak' or (viewer.role = 'dokter' and exists (
                        select 1 from public.doctor_credentials dc
                        where dc.user_id = viewer.id and dc.verification_status = 'VERIFIED'
                    ))
                )
          ))
    )
$$;
revoke all on all functions in schema eldermed_private from public, anon, authenticated;
grant execute on all functions in schema eldermed_private to authenticated;

alter table public.partner_hospitals enable row level security;
alter table public.profiles enable row level security;
alter table public.doctor_credentials enable row level security;
alter table public.patient_links enable row level security;
alter table public.link_tokens enable row level security;
alter table public.drugs enable row level security;
alter table public.drug_interaction_rules enable row level security;
alter table public.scan_events enable row level security;
alter table public.prescriptions enable row level security;
alter table public.schedules enable row level security;
alter table public.schedule_times enable row level security;
alter table public.dose_occurrences enable row level security;
alter table public.notifications enable row level security;
alter table public.audit_logs enable row level security;

-- Override project defaults for these tables only. Server validates all mutations.
revoke all on table
    public.partner_hospitals,
    public.profiles,
    public.doctor_credentials,
    public.patient_links,
    public.link_tokens,
    public.drugs,
    public.drug_interaction_rules,
    public.scan_events,
    public.prescriptions,
    public.schedules,
    public.schedule_times,
    public.dose_occurrences,
    public.notifications,
    public.audit_logs
from public, anon, authenticated, service_role;

grant select, insert, update, delete on
    public.partner_hospitals,
    public.profiles,
    public.doctor_credentials,
    public.patient_links,
    public.link_tokens,
    public.drugs,
    public.drug_interaction_rules,
    public.scan_events,
    public.prescriptions,
    public.schedules,
    public.schedule_times,
    public.dose_occurrences,
    public.notifications
to service_role;
grant select, insert on public.audit_logs to service_role;

grant select on public.partner_hospitals to anon, authenticated;
grant select on
    public.profiles,
    public.doctor_credentials,
    public.patient_links,
    public.drugs,
    public.drug_interaction_rules,
    public.scan_events,
    public.prescriptions,
    public.schedules,
    public.schedule_times,
    public.dose_occurrences,
    public.notifications,
    public.audit_logs
to authenticated;
grant select (id, patient_id, created_at, expires_at, used_at, used_by_user_id, invalidated_at)
    on public.link_tokens to authenticated;

create policy hospital_directory on public.partner_hospitals for select to anon, authenticated
    using (is_verified_partner);
create policy hospital_admin on public.partner_hospitals for select to authenticated
    using ((select eldermed_private.active_role()) = 'admin');
create policy read_profile on public.profiles for select to authenticated
    using ((select eldermed_private.active_role()) is not null and
        (id = (select auth.uid()) or (select eldermed_private.active_role()) = 'admin'));
create policy read_credentials on public.doctor_credentials for select to authenticated
    using ((select eldermed_private.active_role()) is not null and
        (user_id = (select auth.uid()) or (select eldermed_private.active_role()) = 'admin'));
create policy read_link on public.patient_links for select to authenticated
    using ((select eldermed_private.active_role()) is not null and
        ((select auth.uid()) in (patient_id, linked_user_id) or (select eldermed_private.active_role()) = 'admin'));
create policy read_token_metadata on public.link_tokens for select to authenticated
    using ((select eldermed_private.active_role()) is not null and
        (patient_id = (select auth.uid()) or (select eldermed_private.active_role()) = 'admin'));
create policy read_drug on public.drugs for select to authenticated
    using ((select eldermed_private.active_role()) is not null and
        (archived_at is null or (select eldermed_private.active_role()) = 'admin'));
create policy inspect_rules on public.drug_interaction_rules for select to authenticated
    using ((select eldermed_private.active_role()) = 'admin');
create policy read_scan on public.scan_events for select to authenticated
    using (eldermed_private.can_read_patient(patient_id) and (select auth.uid()) in (actor_id, patient_id));
create policy read_prescription on public.prescriptions for select to authenticated
    using (eldermed_private.can_read_patient(patient_id));
create policy read_schedule on public.schedules for select to authenticated
    using (eldermed_private.can_read_patient(patient_id));
create policy read_schedule_time on public.schedule_times for select to authenticated
    using (exists (select 1 from public.schedules s where s.id = schedule_id));
create policy read_dose on public.dose_occurrences for select to authenticated
    using (eldermed_private.can_read_patient(patient_id));
create policy read_inbox on public.notifications for select to authenticated
    using (recipient_id = (select auth.uid()) and (select eldermed_private.active_role()) is not null
        and (patient_id is null or recipient_id = patient_id or eldermed_private.can_read_patient(patient_id)));
create policy inspect_audit on public.audit_logs for select to authenticated
    using ((select eldermed_private.active_role()) = 'admin');
