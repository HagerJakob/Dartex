-- Dartex sync baseline. Pairing rows are created only by a trusted server function.
create table public.matches (
  id uuid primary key,
  owner_id uuid not null references auth.users (id) on delete cascade,
  revision bigint not null check (revision >= 0),
  payload jsonb not null,
  status text not null check (status in ('live', 'completed', 'aborted')),
  updated_at timestamptz not null default now()
);

create index matches_owner_updated_idx
  on public.matches (owner_id, updated_at desc);

create table public.display_sessions (
  id uuid primary key default gen_random_uuid(),
  match_id uuid not null references public.matches (id) on delete cascade,
  controller_user_id uuid not null references auth.users (id) on delete cascade,
  display_user_id uuid not null references auth.users (id) on delete cascade,
  status text not null default 'active' check (status in ('active', 'revoked')),
  expires_at timestamptz not null,
  created_at timestamptz not null default now(),
  check (controller_user_id <> display_user_id)
);

create index display_sessions_match_idx on public.display_sessions (match_id);
create index display_sessions_controller_idx on public.display_sessions (controller_user_id);
create index display_sessions_display_idx on public.display_sessions (display_user_id);

alter table public.matches enable row level security;
alter table public.display_sessions enable row level security;

revoke all on public.matches from anon, authenticated;
revoke all on public.display_sessions from anon, authenticated;
grant select on public.matches to authenticated;
grant select on public.display_sessions to authenticated;

create policy matches_owner_select
  on public.matches for select to authenticated
  using (owner_id = (select auth.uid()));

create policy display_session_participant_select
  on public.display_sessions for select to authenticated
  using (
    controller_user_id = (select auth.uid())
    or display_user_id = (select auth.uid())
  );

create function public.commit_match_snapshot(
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
    return;
  end if;

  if v_match.owner_id <> v_owner then
    raise exception 'match not found' using errcode = '42501';
  end if;
  if v_match.revision = p_revision
     and v_match.payload = p_payload
     and v_match.status = p_status then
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
end;
$$;

revoke all on function public.commit_match_snapshot(uuid, bigint, bigint, jsonb, text) from public, anon;
grant execute on function public.commit_match_snapshot(uuid, bigint, bigint, jsonb, text) to authenticated;

create policy dartex_session_participant_join
  on realtime.messages for select to authenticated
  using (
    extension = 'broadcast'
    and exists (
      select 1
      from public.display_sessions s
      where (select realtime.topic()) = 'display:' || s.id::text
        and (s.display_user_id = (select auth.uid())
          or s.controller_user_id = (select auth.uid()))
        and s.status = 'active'
        and s.expires_at > now()
    )
  );

create policy dartex_controller_send
  on realtime.messages for insert to authenticated
  with check (
    extension = 'broadcast'
    and exists (
      select 1
      from public.display_sessions s
      where (select realtime.topic()) = 'display:' || s.id::text
        and s.controller_user_id = (select auth.uid())
        and s.status = 'active'
        and s.expires_at > now()
    )
  );
