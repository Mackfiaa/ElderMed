-- Retain terminal state even if a worker or trusted backend retries a stale write.
create function eldermed_private.guard_final_dose() returns trigger
language plpgsql set search_path = '' as $$
begin
    if old.status in ('ON_TIME', 'MISSED') then
        if tg_op = 'DELETE' or new is distinct from old then
            raise exception 'Final dose occurrence is immutable' using errcode = '23514';
        end if;
    end if;
    if tg_op = 'DELETE' then return old; end if;
    return new;
end
$$;
create trigger preserve_final_dose before update or delete on public.dose_occurrences
    for each row execute function eldermed_private.guard_final_dose();

create function eldermed_private.guard_closed_token() returns trigger
language plpgsql set search_path = '' as $$
begin
    if (old.used_at is not null or old.invalidated_at is not null) and new is distinct from old then
        raise exception 'Closed link token is immutable' using errcode = '23514';
    end if;
    if (new.patient_id, new.created_at, new.code_hash, new.expires_at)
       is distinct from (old.patient_id, old.created_at, old.code_hash, old.expires_at) then
        raise exception 'Issued link token cannot be reassigned or extended' using errcode = '23514';
    end if;
    return new;
end
$$;
create trigger preserve_token before update on public.link_tokens
    for each row execute function eldermed_private.guard_closed_token();
alter table public.link_tokens add constraint link_token_digest_format
    check (code_hash ~ '^[0-9a-f]{64}$');
revoke all on function eldermed_private.guard_final_dose(), eldermed_private.guard_closed_token()
    from public, anon, authenticated;
