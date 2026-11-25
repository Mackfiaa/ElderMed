-- Resolve local dates before converting the two midnight boundaries to instants.
create function eldermed_private.adherence_window(zone_name text, days integer, observed timestamptz)
returns table(start_at timestamptz, end_at timestamptz)
language sql stable strict set search_path = '' as $$
    select (today - (days - 1))::timestamp at time zone zone_name,
           (today + 1)::timestamp at time zone zone_name
    from (select (observed at time zone zone_name)::date as today) local_day
$$;

create function eldermed_private.prepare_adherence(target uuid, days integer)
returns table(start_at timestamptz, end_at timestamptz)
language plpgsql security definer set search_path = '' as $$
begin
    if not eldermed_private.can_read_patient(target) then raise insufficient_privilege; end if;
    if days not in (1, 7, 28) or days is null then raise invalid_parameter_value; end if;
    select w.start_at, w.end_at into start_at, end_at
        from public.profiles p cross join lateral
        eldermed_private.adherence_window(p.timezone, days, statement_timestamp()) w
        where p.id = target;
    perform eldermed_private.refresh_patient_doses(target, end_at);
    return next;
end $$;

-- The same transaction that records a transition populates each eligible inbox.
create function eldermed_private.record_dose_event(o public.dose_occurrences)
returns void language plpgsql security definer set search_path = '' as $$
declare
    kind public.notification_type;
    heading text;
    message text;
begin
    if o.cancelled then return; end if;
    case o.status
        when 'DUE' then
            if clock_timestamp() < o.due_at or clock_timestamp() >= o.deadline_at then return; end if;
            kind := 'DOSE_REMINDER';
            heading := 'Pengingat jadwal obat';
            message := 'Jendela konfirmasi dosis sudah dibuka.';
        when 'MISSED' then
            kind := 'DOSE_MISSED';
            heading := 'Dosis terlewat';
            message := 'Jendela konfirmasi berakhir tanpa konfirmasi dosis.';
        when 'ON_TIME' then
            kind := 'DOSE_TAKEN';
            heading := 'Dosis dikonfirmasi';
            message := 'Pasien mengonfirmasi dosis dalam jendela yang dijadwalkan.';
        else return;
    end case;

    insert into public.notifications(recipient_id, patient_id, occurrence_id, type, title, body)
    select recipients.id, patient.id, o.id, kind, heading, o.drug_name || ' — ' || message
    from public.profiles patient
    cross join lateral (
        select patient.id
        union all
        select viewer.id from public.patient_links l
        join public.profiles viewer on viewer.id=l.linked_user_id and viewer.is_active
        where l.patient_id=patient.id and l.consent_status='ACTIVE'
          and kind <> 'DOSE_REMINDER'
          and (viewer.role='anak' or (viewer.role='dokter' and exists (
              select from public.doctor_credentials dc where dc.user_id=viewer.id
                and dc.verification_status='VERIFIED')))
    ) recipients
    where patient.id=o.patient_id and patient.is_active
    on conflict (recipient_id, occurrence_id, type) where occurrence_id is not null do nothing;
end $$;

create function eldermed_private.notify_dose_change() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
    if tg_op = 'UPDATE' then
        if old.status = new.status and old.cancelled = new.cancelled then return null; end if;
    end if;
    perform eldermed_private.record_dose_event(new);
    return null;
end $$;

create trigger notify_dose_change after insert or update of status, cancelled on public.dose_occurrences
    for each row when (not new.cancelled and new.status <> 'UPCOMING')
    execute function eldermed_private.notify_dose_change();

-- A reminder already inside its window at upgrade may have no new transition.
select eldermed_private.record_dose_event(o) from public.dose_occurrences o
    where o.status='DUE' and not o.cancelled and o.deadline_at > statement_timestamp();

revoke all on function eldermed_private.adherence_window(text,integer,timestamptz),
    eldermed_private.prepare_adherence(uuid,integer),
    eldermed_private.record_dose_event(public.dose_occurrences),
    eldermed_private.notify_dose_change() from public, anon, authenticated;
grant execute on function eldermed_private.prepare_adherence(uuid,integer) to eldermed_auth_api;

alter policy read_inbox on public.notifications to authenticated, eldermed_auth_api;
grant select, update(is_read) on public.notifications to eldermed_auth_api;
create policy api_mark_inbox_read on public.notifications for update to eldermed_auth_api
    using (recipient_id = (select auth.uid()) and eldermed_private.active_role() is not null
       and (patient_id is null or recipient_id = patient_id or eldermed_private.can_read_patient(patient_id)))
    with check (is_read and recipient_id = (select auth.uid()));
