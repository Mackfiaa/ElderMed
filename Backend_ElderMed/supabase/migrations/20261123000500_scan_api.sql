-- A read-only family link alone does not delegate scanning.
alter table public.patient_links add column can_scan boolean not null default false;

create function eldermed_private.can_scan_patient(target uuid) returns boolean
language sql stable security definer set search_path = '' as $$
    select eldermed_private.can_read_patient(target) and
        (target = (select auth.uid()) or exists (
            select 1 from public.patient_links l where l.patient_id = target
              and l.linked_user_id = (select auth.uid()) and l.linked_role = 'anak'
              and l.consent_status = 'ACTIVE' and l.can_scan))
$$;
revoke all on function eldermed_private.can_scan_patient(uuid) from public, anon, authenticated;
grant execute on function eldermed_private.can_scan_patient(uuid) to eldermed_auth_api;

grant select, insert (actor_id, patient_id, ocr_text, candidates_json, confidence, status,
    package_count_detected, image_quality_ok, quality_message),
    update (status, confirmed_drug_id, confirmed_strength) on public.scan_events to eldermed_auth_api;
create policy api_scan_read on public.scan_events for select to eldermed_auth_api
    using (actor_id = (select auth.uid()) and eldermed_private.can_scan_patient(patient_id));
create policy api_scan_insert on public.scan_events for insert to eldermed_auth_api
    with check (actor_id = (select auth.uid()) and eldermed_private.can_scan_patient(patient_id)
        and status <> 'CONFIRMED');
create policy api_scan_confirm on public.scan_events for update to eldermed_auth_api
    using (actor_id = (select auth.uid()) and eldermed_private.can_scan_patient(patient_id))
    with check (actor_id = (select auth.uid()) and eldermed_private.can_scan_patient(patient_id)
        and status = 'CONFIRMED');
