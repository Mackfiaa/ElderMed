-- All schedule projection and mutation paths lock the schedule before its doses.
alter table public.schedules add column effective_from timestamptz,
    add column projected_until timestamptz, add column projected_zone text;
alter table public.dose_occurrences add column cancelled boolean not null default false;
alter table public.patient_links add column can_manage_schedules boolean not null default false;

create function eldermed_private.clear_schedule_permission() returns trigger
language plpgsql set search_path='' as $$
begin
    if new.consent_status <> 'ACTIVE' or new.linked_role <> 'anak' then
        new.can_manage_schedules := false;
    end if;
    return new;
end $$;
create trigger schedule_delegation before insert or update on public.patient_links
    for each row execute function eldermed_private.clear_schedule_permission();

grant select(id,can_manage_schedules) on public.patient_links to eldermed_auth_api;
create policy api_link_schedule_permission on public.patient_links for select to eldermed_auth_api
    using (eldermed_private.active_role() is not null and
        (auth.uid() in (patient_id,linked_user_id) or eldermed_private.active_role()='admin'));
create function eldermed_private.set_schedule_permission(wanted uuid, allowed boolean) returns void
language plpgsql security definer set search_path='' as $$
begin
    if not exists(select from public.patient_links where id=wanted and patient_id=auth.uid()
        and linked_role='anak' and consent_status='ACTIVE'
        and eldermed_private.active_role()='orang_tua' for update) then
        raise exception using errcode='22023',message='Invalid delegation';
    end if;
    update public.patient_links set can_manage_schedules=allowed
        where id=wanted and can_manage_schedules is distinct from allowed;
    if found then
        insert into public.audit_logs(actor_id,action,entity,entity_id,details)
            values(auth.uid(),'SCHEDULE_DELEGATION','patient_links',wanted,allowed::text);
    end if;
end $$;

create function eldermed_private.dose_phase(due_time timestamptz, deadline timestamptz,
    observed timestamptz) returns public.dose_status
language sql immutable strict set search_path='' as $$
    select (case when observed < due_time then 'UPCOMING'
                 when observed < deadline then 'DUE' else 'MISSED' end)::public.dose_status
$$;

create function eldermed_private.project_schedule(wanted uuid, through_time timestamptz)
returns void language plpgsql security definer set search_path='' as $$
declare
    s public.schedules%rowtype;
    zone_name text;
    lower_bound timestamptz;
    observed timestamptz;
    first_day date;
    last_day date;
begin
    select * into s from public.schedules where id=wanted for update;
    if not found then return; end if;
    observed := clock_timestamp();
    if s.active then
        select timezone into zone_name from public.profiles where id=s.patient_id;
        if s.projected_zone is not null and s.projected_zone<>zone_name then
            update public.dose_occurrences set cancelled=true
                where schedule_id=wanted and due_at>observed and status='UPCOMING';
            s.projected_until := null;
            s.effective_from := observed;
        end if;
        lower_bound := greatest(s.start_date::timestamp at time zone zone_name,
                                s.effective_from,s.projected_until);
        if through_time >= lower_bound then
            first_day := greatest(s.start_date,(lower_bound at time zone zone_name)::date);
            last_day := least(s.end_date,(through_time at time zone zone_name)::date);
            insert into public.dose_occurrences as o
                (schedule_id,patient_id,due_at,deadline_at,status,unique_key,
                 drug_id,drug_name,dose,meal_rule,source)
            select wanted,s.patient_id,t.instant,t.instant+interval '15 minutes',
                eldermed_private.dose_phase(t.instant,t.instant+interval '15 minutes',observed),
                wanted::text||':'||extract(epoch from t.instant)::bigint,
                s.drug_id,s.drug_name,s.dose,s.meal_rule,s.source
            from generate_series(0,last_day-first_day) as days(n)
            join public.schedule_times slot on slot.schedule_id=wanted
                and extract(isodow from first_day+n)::integer=any(slot.weekday_pattern)
            cross join lateral (select (first_day+n)+slot.local_time as wall) local_slot
            cross join lateral (select local_slot.wall at time zone zone_name as instant) t
            where t.instant between lower_bound and through_time
              and (t.instant at time zone zone_name)=local_slot.wall
            on conflict (schedule_id,due_at) do update set
                cancelled=false,unique_key=gen_random_uuid()::text,
                drug_id=excluded.drug_id,drug_name=excluded.drug_name,
                dose=excluded.dose,meal_rule=excluded.meal_rule,source=excluded.source,
                status=excluded.status
                where o.cancelled and o.status='UPCOMING';
        end if;
        update public.schedules set projected_until=greatest(s.projected_until,through_time),
            projected_zone=zone_name,effective_from=s.effective_from where id=wanted;
    end if;
    update public.dose_occurrences set status=eldermed_private.dose_phase(due_at,deadline_at,observed)
        where schedule_id=wanted and not cancelled and status in ('UPCOMING','DUE')
          and status<>eldermed_private.dose_phase(due_at,deadline_at,observed);
end $$;

create function eldermed_private.refresh_patient_doses(target uuid, through_time timestamptz)
returns void language plpgsql security definer set search_path='' as $$
declare sid uuid;
begin
    if not eldermed_private.can_read_patient(target) then raise insufficient_privilege; end if;
    if through_time > clock_timestamp()+interval '366 days' then
        raise exception using errcode='22023',message='Date outside projection horizon';
    end if;
    for sid in select id from public.schedules where patient_id=target order by id loop
        perform eldermed_private.project_schedule(sid,through_time);
    end loop;
end $$;

create function eldermed_private.schedule_list(target uuid, wanted uuid default null)
returns setof jsonb language sql stable security definer set search_path='' as $$
    select (to_jsonb(s)-array['patient_role','projected_zone','projected_until','effective_from'])
        || jsonb_build_object('drug_id',coalesce(s.drug_id::text,'manual-'||s.id::text),
            'doctor_id',p.doctor_id,'doctor_name',d.name,'prescription_version',p.version,
            'schedule_times',coalesce((select jsonb_agg(jsonb_build_object(
                'id',t.id,'schedule_id',t.schedule_id,'local_time',to_char(t.local_time,'HH24:MI'),
                'weekday_pattern',t.weekday_pattern) order by t.local_time)
                from public.schedule_times t where t.schedule_id=s.id),'[]'::jsonb))
    from public.schedules s left join public.prescriptions p on p.id=s.prescription_id
    left join public.profiles d on d.id=p.doctor_id
    where (s.patient_id=target or (target is null and wanted is not null))
      and (wanted is null or s.id=wanted) and s.active
      and eldermed_private.can_read_patient(s.patient_id)
    order by s.start_date,s.id
$$;

create function eldermed_private.save_schedule(wanted uuid, payload jsonb, retire boolean)
returns uuid language plpgsql security definer set search_path='' as $$
declare
    s public.schedules%rowtype;
    author uuid;
    rx_version integer;
    cut timestamptz;
    item jsonb;
    actor uuid := auth.uid();
    zone_role public.eldermed_role := eldermed_private.active_role();
begin
    if wanted is null then
        s.patient_id := (payload->>'patient_id')::uuid;
        s.source := (payload->>'source')::public.schedule_source;
        author := actor;
    else
        select * into s from public.schedules where id=wanted for update;
        if not found or not eldermed_private.can_read_patient(s.patient_id) then
            raise no_data_found;
        end if;
        if s.prescription_id is not null then
            select doctor_id,version into author,rx_version from public.prescriptions
                where id=s.prescription_id for update;
        end if;
    end if;
    if actor is distinct from s.patient_id then
        perform 1 from public.patient_links where patient_id=s.patient_id
            and linked_user_id=actor and consent_status='ACTIVE' for share;
        if not found then raise insufficient_privilege; end if;
    end if;
    if not eldermed_private.can_read_patient(s.patient_id) then raise insufficient_privilege; end if;
    if s.source='DOCTOR' then
        if zone_role is distinct from 'dokter' or author is distinct from actor then
            raise insufficient_privilege;
        end if;
    elsif actor is distinct from s.patient_id and not exists(
        select from public.patient_links where patient_id=s.patient_id and linked_user_id=actor
        and linked_role='anak' and consent_status='ACTIVE' and can_manage_schedules
    ) then raise insufficient_privilege; end if;
    if wanted is not null and not s.active then
        if retire then return wanted; end if;
        raise no_data_found;
    end if;
    if payload ? 'prescription_version' and rx_version is distinct from
            (payload->>'prescription_version')::integer then
        raise exception using errcode='P0001',message='Stale prescription version';
    end if;
    cut := clock_timestamp();
    if wanted is not null then
        perform eldermed_private.project_schedule(wanted,cut);
        update public.dose_occurrences set cancelled=true
            where schedule_id=wanted and due_at>cut and status='UPCOMING' and not cancelled;
    end if;
    if retire then
        update public.schedules set active=false where id=wanted;
        if s.prescription_id is not null then
            update public.prescriptions set version=version+1,
                active=exists(select from public.schedules where prescription_id=s.prescription_id and active)
                where id=s.prescription_id;
        end if;
    else
        if payload ? 'drug_id' then s.drug_id := (payload->>'drug_id')::uuid; end if;
        if s.drug_id is not null and (wanted is null or payload ? 'drug_id') then
            select concat_ws(' ',brand,variant),strength into s.drug_name,s.drug_strength
                from public.drugs where id=s.drug_id and archived_at is null for share;
            if not found then raise exception using errcode='22023',message='Unknown product'; end if;
        elsif s.drug_id is null then
            if s.source='DOCTOR' or (payload ? 'drug_id' and not payload ? 'drug_name') then
                raise exception using errcode='22023',message='Missing product identity';
            end if;
            s.drug_name := coalesce(payload->>'drug_name',s.drug_name);
            if payload ? 'drug_id' then s.drug_strength := null; end if;
        end if;
        s.dose := coalesce(payload->>'dose',s.dose);
        s.meal_rule := coalesce((payload->>'meal_rule')::public.meal_rule,s.meal_rule);
        s.start_date := coalesce((payload->>'start_date')::date,s.start_date);
        if payload ? 'end_date' then s.end_date := (payload->>'end_date')::date; end if;
        if payload ? 'notes' then s.notes := payload->>'notes'; end if;
        if wanted is null then
            if s.source='DOCTOR' then
                insert into public.prescriptions(patient_id,doctor_id) values(s.patient_id,actor)
                    returning id into s.prescription_id;
            end if;
            insert into public.schedules(patient_id,source,prescription_id,drug_id,drug_name,drug_strength,
                dose,meal_rule,start_date,end_date,notes,effective_from)
                values(s.patient_id,s.source,s.prescription_id,s.drug_id,s.drug_name,s.drug_strength,
                    s.dose,s.meal_rule,s.start_date,s.end_date,s.notes,cut) returning id into s.id;
        else
            update public.schedules set drug_id=s.drug_id,drug_name=s.drug_name,drug_strength=s.drug_strength,
                dose=s.dose,meal_rule=s.meal_rule,start_date=s.start_date,end_date=s.end_date,notes=s.notes,
                projected_until=null,effective_from=cut where id=wanted;
            update public.prescriptions set version=version+1 where id=s.prescription_id;
        end if;
        if payload ? 'schedule_times' then
            delete from public.schedule_times where schedule_id=s.id;
            for item in select value from jsonb_array_elements(payload->'schedule_times') loop
                insert into public.schedule_times(schedule_id,local_time,weekday_pattern)
                values(s.id,(item->>'local_time')::time,
                    array(select jsonb_array_elements_text(item->'weekday_pattern')::smallint));
            end loop;
        end if;
        if not exists(select from public.schedule_times where schedule_id=s.id) then
            raise exception using errcode='22023',message='Missing schedule times';
        end if;
        perform eldermed_private.project_schedule(s.id,cut+interval '7 days');
    end if;
    insert into public.audit_logs(actor_id,action,entity,entity_id)
        values(actor,case when retire then 'ARCHIVE_SCHEDULE' when wanted is null then 'CREATE_SCHEDULE'
        else 'UPDATE_SCHEDULE' end,'schedules',s.id);
    return s.id;
end $$;

create function eldermed_private.take_dose(wanted uuid, supplied_key text)
returns integer language plpgsql security definer set search_path='' as $$
declare
    o public.dose_occurrences%rowtype;
    observed timestamptz;
    phase public.dose_status;
begin
    if eldermed_private.active_role() is distinct from 'orang_tua' then raise insufficient_privilege; end if;
    select * into o from public.dose_occurrences where id=wanted and patient_id=auth.uid()
        and not cancelled for update;
    if not found then return 404; end if;
    if o.unique_key is distinct from supplied_key then return 409; end if;
    if o.status='ON_TIME' then return 200; end if;
    if o.status='MISSED' then return 409; end if;
    observed := clock_timestamp();
    phase := eldermed_private.dose_phase(o.due_at,o.deadline_at,observed);
    if phase='DUE' then
        update public.dose_occurrences set status='ON_TIME',taken_at=observed where id=wanted;
        insert into public.audit_logs(actor_id,action,entity,entity_id)
            values(auth.uid(),'DOSE_TAKEN','dose_occurrences',wanted);
        return 200;
    end if;
    if phase='MISSED' then update public.dose_occurrences set status=phase where id=wanted; end if;
    return 409;
end $$;

grant select on public.dose_occurrences to eldermed_auth_api;
create policy api_read_dose on public.dose_occurrences for select to eldermed_auth_api
    using (not cancelled and eldermed_private.can_read_patient(patient_id));
alter policy read_dose on public.dose_occurrences
    using (not cancelled and eldermed_private.can_read_patient(patient_id));

create role eldermed_dose_worker nologin noinherit;
grant eldermed_dose_worker to postgres;
grant usage on schema eldermed_private to eldermed_dose_worker;
create function eldermed_private.worker_schedules() returns setof uuid
language sql security definer stable set search_path='' as $$
    select s.id from public.schedules s where s.active or exists(
        select from public.dose_occurrences o where o.schedule_id=s.id
        and not o.cancelled and o.status in ('UPCOMING','DUE')) order by s.id
$$;
create function eldermed_private.tick_schedule(wanted uuid) returns void
language sql security definer set search_path='' as $$
    select eldermed_private.project_schedule(wanted,clock_timestamp()+interval '7 days')
$$;

revoke all on function eldermed_private.clear_schedule_permission(),
    eldermed_private.set_schedule_permission(uuid,boolean),
    eldermed_private.dose_phase(timestamptz,timestamptz,timestamptz),
    eldermed_private.project_schedule(uuid,timestamptz),
    eldermed_private.refresh_patient_doses(uuid,timestamptz),eldermed_private.schedule_list(uuid,uuid),
    eldermed_private.save_schedule(uuid,jsonb,boolean),eldermed_private.take_dose(uuid,text),
    eldermed_private.worker_schedules(),eldermed_private.tick_schedule(uuid)
    from public,anon,authenticated;
grant execute on function eldermed_private.set_schedule_permission(uuid,boolean),
    eldermed_private.refresh_patient_doses(uuid,timestamptz),eldermed_private.schedule_list(uuid,uuid),
    eldermed_private.save_schedule(uuid,jsonb,boolean),eldermed_private.take_dose(uuid,text)
    to eldermed_auth_api;
grant execute on function eldermed_private.worker_schedules(),eldermed_private.tick_schedule(uuid)
    to eldermed_dose_worker;
