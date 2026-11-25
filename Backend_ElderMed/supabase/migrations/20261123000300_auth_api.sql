-- Only the backend's database login should be a member of this role.
create role eldermed_auth_api nologin noinherit;
grant eldermed_auth_api to postgres;
grant usage on schema public, auth, eldermed_private to eldermed_auth_api;
grant execute on function auth.uid(), eldermed_private.active_role(),
    eldermed_private.can_read_patient(uuid) to eldermed_auth_api;

grant select, insert (id, role, name, email, phone, timezone, consent_accepted_at, family_relation)
    on public.profiles to eldermed_auth_api;
grant select, insert (user_id, str_number, sip_number, hospital, partner_hospital_id, specialization),
    update (verification_status) on public.doctor_credentials to eldermed_auth_api;
grant select (id, is_verified_partner) on public.partner_hospitals to eldermed_auth_api;
grant insert (actor_id, action, entity, entity_id, details) on public.audit_logs to eldermed_auth_api;

create policy auth_api_profiles on public.profiles for select to eldermed_auth_api
    using (id = (select auth.uid()) or (select eldermed_private.active_role()) = 'admin');
create policy auth_api_register on public.profiles for insert to eldermed_auth_api
    with check (id = (select auth.uid()) and role <> 'admin');
create policy auth_api_credentials on public.doctor_credentials for select to eldermed_auth_api
    using (user_id = (select auth.uid()) or (select eldermed_private.active_role()) = 'admin');
create policy auth_api_register_doctor on public.doctor_credentials for insert to eldermed_auth_api
    with check (user_id = (select auth.uid()) and verification_status = 'PENDING');
create policy auth_api_verify_doctor on public.doctor_credentials for update to eldermed_auth_api
    using ((select eldermed_private.active_role()) = 'admin')
    with check ((select eldermed_private.active_role()) = 'admin');
create policy auth_api_partner on public.partner_hospitals for select to eldermed_auth_api
    using (is_verified_partner);
create policy auth_api_log on public.audit_logs for insert to eldermed_auth_api
    with check (actor_id = (select auth.uid()));
