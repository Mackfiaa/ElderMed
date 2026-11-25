-- The API supplies only an HMAC digest. Keep tokens and consent writable only
-- through operations which derive the actor from the transaction identity.
create table eldermed_private.link_redemption_limits (
    actor_id uuid primary key references public.profiles(id) on delete cascade,
    until_at timestamptz not null,
    attempts integer not null check (attempts between 1 and 5)
);
revoke all on eldermed_private.link_redemption_limits from public, anon, authenticated;

grant select (id,patient_id,created_at,expires_at,used_at,used_by_user_id,invalidated_at)
    on public.link_tokens to eldermed_auth_api;
create policy api_link_token_metadata on public.link_tokens for select to eldermed_auth_api
    using ((select eldermed_private.active_role()) = 'admin' or
        (patient_id = (select auth.uid()) and (select eldermed_private.active_role()) = 'orang_tua'));

create index link_token_digest_expiry on public.link_tokens(code_hash, expires_at);

create function eldermed_private.issue_link_token(digest text) returns uuid
language plpgsql security definer set search_path = '' as $$
declare
    actor uuid := auth.uid();
    issued timestamptz;
    token_id uuid;
begin
    if eldermed_private.active_role() is distinct from 'orang_tua' then
        raise insufficient_privilege;
    end if;
    -- Serialize short issuance transactions across the shared six-digit namespace.
    perform pg_advisory_xact_lock(7107, 1);
    issued := clock_timestamp();
    if exists (select from public.link_tokens where code_hash=digest and expires_at>issued) then
        return null;
    end if;
    update public.link_tokens set invalidated_at=issued
        where used_at is null and invalidated_at is null and (patient_id=actor or code_hash=digest);
    insert into public.link_tokens(patient_id,code_hash,created_at,expires_at)
        values(actor,digest,issued,issued+interval '15 minutes') returning id into token_id;
    insert into public.audit_logs(actor_id,action,entity,entity_id)
        values(actor,'ISSUE_LINK_TOKEN','link_tokens',token_id);
    return token_id;
end $$;

create function eldermed_private.redeem_link_token(digest text, qr_id uuid, relationship text)
returns table(result_code integer, link_id uuid, retry_after integer)
language plpgsql security definer set search_path = '' as $$
declare
    actor uuid := auth.uid();
    actor_role public.eldermed_role := eldermed_private.active_role();
    cutoff timestamptz;
    token public.link_tokens%rowtype;
    redeemed timestamptz;
begin
    if actor_role is null or actor_role not in ('anak','dokter') then
        raise insufficient_privilege;
    end if;
    -- Return normal result rows for refused attempts so the counter commits.
    insert into eldermed_private.link_redemption_limits as lim values
        (actor,clock_timestamp()+interval '15 minutes',1)
    on conflict (actor_id) do update set
        until_at=case when lim.until_at<=clock_timestamp() then excluded.until_at else lim.until_at end,
        attempts=case when lim.until_at<=clock_timestamp() then 1 else lim.attempts+1 end
        where lim.attempts<5 or lim.until_at<=clock_timestamp()
    returning until_at into cutoff;
    if not found then
        select until_at into cutoff from eldermed_private.link_redemption_limits where actor_id=actor;
        return query select 429,null::uuid,greatest(1,ceil(extract(epoch from cutoff-clock_timestamp()))::integer);
        return;
    end if;
    select t.* into token from public.link_tokens t where t.code_hash=digest
        and (qr_id is null or qr_id=t.id) and t.used_at is null and t.invalidated_at is null
        for update;
    redeemed := clock_timestamp();
    if token.id is null or token.expires_at<=redeemed or not exists (
        select from public.profiles p where p.id=token.patient_id and p.is_active
    ) then
        return query select 409,null::uuid,null::integer;
        return;
    end if;
    insert into public.patient_links(patient_id,linked_user_id,linked_role,relation)
        values(token.patient_id,actor,actor_role,relationship)
        on conflict (patient_id,linked_user_id) where consent_status in ('PENDING','ACTIVE')
        do nothing returning id into link_id;
    if not found then
        return query select 409,null::uuid,null::integer;
        return;
    end if;
    update public.link_tokens set used_at=redeemed,used_by_user_id=actor where id=token.id;
    insert into public.audit_logs(actor_id,action,entity,entity_id)
        values(actor,'REQUEST_PATIENT_LINK','patient_links',link_id);
    result_code := 201;
    return next;
end $$;

create function eldermed_private.visible_patient_links(wanted uuid default null)
returns table(id uuid, patient_id uuid, linked_user_id uuid, linked_role public.eldermed_role,
    relation text, consent_status public.consent_status, created_at timestamptz, can_scan boolean,
    patient_name text, linked_user_name text, linked_user_hospital text)
language sql stable security definer set search_path = '' as $$
    select l.id,l.patient_id,l.linked_user_id,l.linked_role,l.relation,l.consent_status,l.created_at,l.can_scan,
        case when auth.uid()=l.patient_id or eldermed_private.active_role()='admin'
             or (l.consent_status='ACTIVE' and eldermed_private.can_read_patient(l.patient_id))
             then p.name end, u.name, d.hospital
    from public.patient_links l join public.profiles p on p.id=l.patient_id
    join public.profiles u on u.id=l.linked_user_id left join public.doctor_credentials d on d.user_id=u.id
    where (wanted is null or wanted=l.id) and eldermed_private.active_role() is not null
      and (auth.uid() in (l.patient_id,l.linked_user_id) or eldermed_private.active_role()='admin')
    order by l.created_at desc,l.id
$$;

create function eldermed_private.decide_patient_link(wanted uuid, decision public.consent_status,
    scan_permission boolean) returns integer
language plpgsql security definer set search_path = '' as $$
declare
    link public.patient_links%rowtype;
    allow_scan boolean;
begin
    if eldermed_private.active_role() is distinct from 'orang_tua' then
        raise insufficient_privilege;
    end if;
    select * into link from public.patient_links where id=wanted and patient_id=auth.uid() for update;
    if not found then return 404; end if;
    if scan_permission is not null and (decision<>'ACTIVE' or link.linked_role<>'anak') then
        return 422;
    end if;
    if decision is null or decision='PENDING' or not (link.consent_status=decision
        or (link.consent_status='PENDING' and decision in ('ACTIVE','REJECTED'))
        or (link.consent_status='ACTIVE' and decision='REVOKED')) then return 409; end if;
    if decision='ACTIVE' and not exists (
        select from public.profiles p left join public.doctor_credentials d on d.user_id=p.id
        where p.id=link.linked_user_id and p.is_active
          and (p.role='anak' or d.verification_status='VERIFIED')
    ) then return 409; end if;
    allow_scan := decision='ACTIVE' and link.linked_role='anak'
        and coalesce(scan_permission, link.can_scan and link.consent_status='ACTIVE');
    if (decision,allow_scan) is distinct from (link.consent_status,link.can_scan) then
        update public.patient_links set consent_status=decision,can_scan=allow_scan where id=wanted;
        insert into public.audit_logs(actor_id,action,entity,entity_id,details)
            values(auth.uid(),'PATIENT_LINK_CONSENT','patient_links',wanted,
                format('%s -> %s; can_scan=%s',link.consent_status,decision,allow_scan));
    end if;
    return 200;
end $$;

revoke all on function eldermed_private.issue_link_token(text),
    eldermed_private.redeem_link_token(text,uuid,text), eldermed_private.visible_patient_links(uuid),
    eldermed_private.decide_patient_link(uuid,public.consent_status,boolean)
    from public,anon,authenticated;
grant execute on function eldermed_private.issue_link_token(text),
    eldermed_private.redeem_link_token(text,uuid,text), eldermed_private.visible_patient_links(uuid),
    eldermed_private.decide_patient_link(uuid,public.consent_status,boolean)
    to eldermed_auth_api;
