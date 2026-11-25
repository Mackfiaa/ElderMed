-- The API keeps the caller's identity and transaction from Phase 3.
grant select on public.drugs to eldermed_auth_api;
grant insert (generic_name, brand, variant, strength, form, active_ingredients,
    description, benefits, side_effects, usage_notes, tts_script, source, verified_at),
    update (generic_name, brand, variant, strength, form, active_ingredients,
    description, benefits, side_effects, usage_notes, tts_script, source, verified_at,
    version, archived_at) on public.drugs to eldermed_auth_api;

create policy api_drug_read on public.drugs for select to eldermed_auth_api
    using ((select eldermed_private.active_role()) is not null and
        (archived_at is null or (select eldermed_private.active_role()) = 'admin'));
create policy api_drug_create on public.drugs for insert to eldermed_auth_api
    with check ((select eldermed_private.active_role()) = 'admin');
create policy api_drug_change on public.drugs for update to eldermed_auth_api
    using ((select eldermed_private.active_role()) = 'admin' and archived_at is null)
    with check ((select eldermed_private.active_role()) = 'admin');

create index schedules_active_drug_idx on public.schedules (drug_id) where active;
create index rules_active_drug_a_idx on public.drug_interaction_rules (drug_a_id)
    where archived_at is null;
create index rules_active_drug_b_idx on public.drug_interaction_rules (drug_b_id)
    where archived_at is null;

-- Check all live references without granting the catalog API access to patient rows.
create function eldermed_private.check_drug_archive() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
    if exists (select from public.schedules where active and drug_id = new.id)
       or exists (select from public.drug_interaction_rules where archived_at is null
                  and new.id in (drug_a_id, drug_b_id)) then
        raise exception 'Drug has active references'
            using errcode = '23514', constraint = 'drug_has_active_references';
    end if;
    return new;
end
$$;
create trigger check_drug_archive before update of archived_at on public.drugs
    for each row when (old.archived_at is null and new.archived_at is not null)
    execute function eldermed_private.check_drug_archive();

-- Share-lock each referenced product. A concurrent archive takes a conflicting
-- row lock; whichever transaction commits first determines the allowed outcome.
create function eldermed_private.check_catalog_reference() returns trigger
language plpgsql security definer set search_path = '' as $$
declare
    product_ids uuid[];
    available integer;
begin
    if tg_table_name = 'schedules' then
        product_ids := array[new.drug_id];
    else
        product_ids := array[new.drug_a_id, new.drug_b_id];
    end if;
    perform id from public.drugs where id = any(product_ids) and archived_at is null
        order by id for share;
    get diagnostics available = row_count;
    if available <> cardinality(product_ids) then
        raise exception 'Active reference requires available catalog product'
            using errcode = '23514', constraint = 'catalog_reference_active';
    end if;
    return new;
end
$$;
create trigger schedule_catalog_reference before insert or update of drug_id, active
    on public.schedules for each row when (new.active and new.drug_id is not null)
    execute function eldermed_private.check_catalog_reference();
create trigger rule_catalog_reference before insert or update of drug_a_id, drug_b_id, archived_at
    on public.drug_interaction_rules for each row when (new.archived_at is null)
    execute function eldermed_private.check_catalog_reference();

revoke all on function eldermed_private.check_drug_archive(),
    eldermed_private.check_catalog_reference() from public, anon, authenticated;
