create or replace function public.request_display_pairing_code()
returns table (pairing_code text, session_id uuid, expires_at timestamptz)
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_display_user uuid := (select auth.uid());
  v_session_id uuid := gen_random_uuid();
  v_code text;
  v_expires_at timestamptz := now() + interval '2 minutes';
  v_inserted integer;
begin
  if v_display_user is null then
    raise exception 'authentication required' using errcode = '42501';
  end if;

  delete from dartex_private.display_pairing_codes as c
    where c.display_user_id = v_display_user
      and (c.expires_at <= now() or c.consumed_at is not null);
  update public.display_sessions
    set status = 'revoked'
    where display_user_id = v_display_user
      and status in ('pending', 'active');

  insert into public.display_sessions (
    id, match_id, controller_user_id, display_user_id, status, expires_at
  ) values (
    v_session_id, null, null, v_display_user, 'pending', v_expires_at
  );

  loop
    v_code := upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 8));
    insert into dartex_private.display_pairing_codes (
      session_id, display_user_id, code, expires_at
    ) values (
      v_session_id, v_display_user, v_code, v_expires_at
    ) on conflict (code) do nothing;
    get diagnostics v_inserted = row_count;
    exit when v_inserted = 1;
  end loop;

  return query select v_code, v_session_id, v_expires_at;
end;
$$;

revoke all on function public.request_display_pairing_code() from public, anon;
grant execute on function public.request_display_pairing_code() to authenticated;

