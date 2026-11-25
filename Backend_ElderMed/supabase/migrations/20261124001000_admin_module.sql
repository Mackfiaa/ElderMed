-- Store actor labels at event time. Older records keep unknown labels.
alter table public.audit_logs add column actor_name text, add column actor_role public.eldermed_role;
create function eldermed_private.audit_actor_snapshot() returns trigger
language plpgsql security definer set search_path='' as $$
begin
    select name,role into new.actor_name,new.actor_role from public.profiles where id=new.actor_id;
    return new;
end $$;
revoke all on function eldermed_private.audit_actor_snapshot() from public, anon, authenticated;
create trigger audit_actor_snapshot before insert on public.audit_logs
    for each row execute function eldermed_private.audit_actor_snapshot();

grant select on public.audit_logs, public.partner_hospitals to eldermed_auth_api;
alter policy inspect_audit on public.audit_logs to authenticated, eldermed_auth_api;
alter policy hospital_admin on public.partner_hospitals to authenticated, eldermed_auth_api;
grant insert, update, delete on public.partner_hospitals to eldermed_auth_api;
create policy api_manage_hospitals on public.partner_hospitals for all to eldermed_auth_api
    using ((select eldermed_private.active_role())='admin')
    with check ((select eldermed_private.active_role())='admin');

grant insert(is_active), update(name,role,email,phone,timezone,is_active,family_relation)
    on public.profiles to eldermed_auth_api;
create policy admin_create_profile on public.profiles for insert to eldermed_auth_api
    with check ((select eldermed_private.active_role())='admin');
create policy admin_update_profile on public.profiles for update to eldermed_auth_api
    using ((select eldermed_private.active_role())='admin')
    with check ((select eldermed_private.active_role())='admin');
grant update(str_number,sip_number,hospital,partner_hospital_id,specialization), delete
    on public.doctor_credentials to eldermed_auth_api;
create policy admin_manage_credentials on public.doctor_credentials for all to eldermed_auth_api
    using ((select eldermed_private.active_role())='admin')
    with check ((select eldermed_private.active_role())='admin');

-- Resolve a single eligible GoTrue identity without exposing the Auth table to the API.
create function eldermed_private.admin_identity(address text) returns uuid
language sql stable security definer set search_path='' as $$
    select id from auth.users
    where eldermed_private.active_role()='admin' and lower(email)=lower(address)
      and deleted_at is null and not is_anonymous and
      (email_confirmed_at is not null or raw_app_meta_data->>'eldermed_provisioned'='true')
$$;
revoke all on function eldermed_private.admin_identity(text) from public, anon, authenticated;
grant execute on function eldermed_private.admin_identity(text) to eldermed_auth_api;

-- Provisioning leaves personal consent unset. Only the signed-in owner can accept.
create function eldermed_private.accept_profile_consent(accepted timestamptz) returns void
language plpgsql security definer set search_path='' as $$
begin
    if accepted is null or accepted > clock_timestamp() then raise invalid_parameter_value; end if;
    update public.profiles set consent_accepted_at=accepted where id=auth.uid()
        and is_active and role<>'admin' and consent_accepted_at is null;
    if found then
        insert into public.audit_logs(actor_id,action,entity,entity_id)
            values(auth.uid(),'PROFILE_CONSENT_ACCEPTED','profiles',auth.uid());
    end if;
end $$;
revoke all on function eldermed_private.accept_profile_consent(timestamptz)
    from public, anon, authenticated;
grant execute on function eldermed_private.accept_profile_consent(timestamptz) to eldermed_auth_api;
