-- Old rows remain drafts until their sources and the current products are reviewed.
alter table public.drug_interaction_rules
    add column reviewed_by uuid references public.profiles(id),
    add column drug_a_version integer,
    add column drug_b_version integer,
    add constraint interaction_review_provenance check (
        reviewed_by is null or (reviewed_at is not null
            and drug_a_version is not null and drug_b_version is not null
            and drug_a_version > 0 and drug_b_version > 0));

grant select, insert (drug_a_id, drug_b_id, severity, rationale, source, recommendation,
    reviewed_by, reviewed_at, drug_a_version, drug_b_version),
    update (drug_a_id, drug_b_id, severity, rationale, source, recommendation,
    reviewed_by, reviewed_at, drug_a_version, drug_b_version, archived_at)
    on public.drug_interaction_rules to eldermed_auth_api;

create policy api_read_rule on public.drug_interaction_rules for select to eldermed_auth_api
    using ((select eldermed_private.active_role()) = 'admin' or
        ((select eldermed_private.active_role()) is not null and archived_at is null
        and reviewed_by is not null and reviewed_at is not null));
create policy api_insert_rule on public.drug_interaction_rules for insert to eldermed_auth_api
    with check ((select eldermed_private.active_role()) = 'admin'
        and (reviewed_by is null or reviewed_by = (select auth.uid())));
create policy api_update_rule on public.drug_interaction_rules for update to eldermed_auth_api
    using ((select eldermed_private.active_role()) = 'admin' and archived_at is null)
    with check ((select eldermed_private.active_role()) = 'admin');
