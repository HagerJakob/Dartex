-- Short-lived, one-use codes bind one authenticated TV display to its controller.
alter table public.display_sessions
  alter column match_id drop not null,
  alter column controller_user_id drop not null;

alter table public.display_sessions
  drop constraint if exists display_sessions_status_check;

alter table public.display_sessions
  add constraint display_sessions_status_check
  check (status in ('pending', 'active', 'revoked'));

create schema if not exists dartex_private;

create table dartex_private.display_pairing_codes (
  session_id uuid primary key references public.display_sessions (id) on delete cascade,
  display_user_id uuid not null references auth.users (id) on delete cascade,
  code text not null unique check (code ~ '^[0-9A-F]{8}$'),
  expires_at timestamptz not null,
  consumed_at timestamptz,
  created_at timestamptz not null default now()
);

create table dartex_private.pairing_attempts (
  controller_user_id uuid primary key references auth.users (id) on delete cascade,
  window_started_at timestamptz not null,
  attempts integer not null check (attempts > 0)
);

alter table dartex_private.display_pairing_codes enable row level security;
alter table dartex_private.pairing_attempts enable row level security;
revoke all on dartex_private.display_pairing_codes from public, anon, authenticated;
revoke all on dartex_private.pairing_attempts from public, anon, authenticated;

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

  delete from dartex_private.display_pairing_codes
    where display_user_id = v_display_user
      and (expires_at <= now() or consumed_at is not null);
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

create or replace function public.redeem_display_pairing_code(p_code text)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_controller_user uuid := (select auth.uid());
  v_code text := upper(replace(trim(coalesce(p_code, '')), '-', ''));
  v_attempts integer;
  v_session dartex_private.display_pairing_codes%rowtype;
  v_updated integer;
begin
  if v_controller_user is null then
    raise exception 'authentication required' using errcode = '42501';
  end if;

  insert into dartex_private.pairing_attempts (
    controller_user_id, window_started_at, attempts
  ) values (v_controller_user, now(), 1)
  on conflict (controller_user_id) do update
    set window_started_at = case
          when dartex_private.pairing_attempts.window_started_at
            <= now() - interval '10 minutes' then now()
          else dartex_private.pairing_attempts.window_started_at
        end,
        attempts = case
          when dartex_private.pairing_attempts.window_started_at
            <= now() - interval '10 minutes' then 1
          else dartex_private.pairing_attempts.attempts + 1
        end
  returning attempts into v_attempts;

  if v_attempts > 10 then
    raise exception 'pairing attempt limit reached' using errcode = '42501';
  end if;
  if v_code !~ '^[0-9A-F]{8}$' then
    raise exception 'invalid or expired pairing code' using errcode = '22023';
  end if;

  select * into v_session
    from dartex_private.display_pairing_codes c
    where c.code = v_code
      and c.display_user_id <> v_controller_user
      and c.expires_at > now()
      and c.consumed_at is null
    for update;
  if not found then
    raise exception 'invalid or expired pairing code' using errcode = '22023';
  end if;

  update public.display_sessions
    set controller_user_id = v_controller_user,
        status = 'active',
        expires_at = now() + interval '12 hours'
    where id = v_session.session_id
      and display_user_id = v_session.display_user_id
      and status = 'pending'
      and expires_at > now();
  get diagnostics v_updated = row_count;
  if v_updated <> 1 then
    raise exception 'invalid or expired pairing code' using errcode = '22023';
  end if;

  update dartex_private.display_pairing_codes
    set consumed_at = now()
    where session_id = v_session.session_id;

  return v_session.session_id;
end;
$$;

revoke all on function public.redeem_display_pairing_code(text) from public, anon;
grant execute on function public.redeem_display_pairing_code(text) to authenticated;

create or replace function public.commit_match_snapshot(
  p_match_id uuid,
  p_expected_revision bigint,
  p_revision bigint,
  p_payload jsonb,
  p_status text
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_owner uuid := (select auth.uid());
  v_match public.matches%rowtype;
begin
  if v_owner is null then
    raise exception 'authentication required' using errcode = '42501';
  end if;
  if p_match_id is null or p_expected_revision is null or p_revision is null
     or p_payload is null or p_status is null
     or p_status not in ('live', 'completed', 'aborted')
     or p_revision <> p_expected_revision + 1 then
    raise exception 'invalid snapshot revision or status' using errcode = '22023';
  end if;

  select * into v_match
    from public.matches
    where id = p_match_id
    for update;

  if not found then
    if p_expected_revision <> -1 or p_revision <> 0 then
      raise exception 'stale match revision' using errcode = '40001';
    end if;
    insert into public.matches (id, owner_id, revision, payload, status)
      values (p_match_id, v_owner, p_revision, p_payload, p_status);
  else
    if v_match.owner_id <> v_owner then
      raise exception 'match not found' using errcode = '42501';
    end if;
    if v_match.revision = p_revision
       and v_match.payload = p_payload
       and v_match.status = p_status then
      update public.display_sessions
        set match_id = p_match_id
        where controller_user_id = v_owner
          and status = 'active'
          and expires_at > now();
      return;
    end if;
    if v_match.revision <> p_expected_revision then
      raise exception 'stale match revision' using errcode = '40001';
    end if;
    update public.matches
      set revision = p_revision,
          payload = p_payload,
          status = p_status,
          updated_at = now()
      where id = p_match_id and owner_id = v_owner;
  end if;

  update public.display_sessions
    set match_id = p_match_id
    where controller_user_id = v_owner
      and status = 'active'
      and expires_at > now();
end;
$$;

create or replace function public.get_display_snapshot(p_session_id uuid)
returns table (session_id uuid, revision bigint, payload jsonb, status text)
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_display_user uuid := (select auth.uid());
  v_match_id uuid;
  v_controller_user uuid;
begin
  select s.match_id, s.controller_user_id
    into v_match_id, v_controller_user
    from public.display_sessions s
    where s.id = p_session_id
      and s.display_user_id = v_display_user
      and s.status = 'active'
      and s.expires_at > now();
  if not found or v_match_id is null then
    return;
  end if;
  return query
    select m.id, m.revision, m.payload, m.status
    from public.matches m
    where m.id = v_match_id and m.owner_id = v_controller_user;
end;
$$;

revoke all on function public.get_display_snapshot(uuid) from public, anon;
grant execute on function public.get_display_snapshot(uuid) to authenticated;
