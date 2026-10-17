-- Personal progress only. Competitive scores continue to belong to the existing backend.
begin;
create table if not exists public.sochaanaa_progress (
  user_id uuid primary key references auth.users(id) on delete cascade,
  revision bigint not null default 1 check (revision > 0),
  data jsonb not null check (jsonb_typeof(data) = 'object'),
  updated_at timestamptz not null default now(),
  constraint progress_size_limit check (octet_length(data::text) <= 1048576)
);
alter table public.sochaanaa_progress enable row level security;
revoke all on public.sochaanaa_progress from anon, authenticated;
grant select on public.sochaanaa_progress to authenticated;
drop policy if exists "Read own progress" on public.sochaanaa_progress;
create policy "Read own progress" on public.sochaanaa_progress for select to authenticated
  using ((select auth.uid()) = user_id);

-- All client writes use compare-and-swap. An old/offline device cannot silently
-- overwrite a newer revision, and a session change cannot write another user's row.
create or replace function public.save_sochaanaa_progress(
  p_user_id uuid, p_expected_revision bigint, p_data jsonb
) returns jsonb language plpgsql security definer set search_path = '' as $$
declare result public.sochaanaa_progress;
begin
  if auth.uid() is null or auth.uid() <> p_user_id then
    raise exception 'Not authorized' using errcode = '42501';
  end if;
  if p_expected_revision is null or p_expected_revision < 0
     or p_data is null or jsonb_typeof(p_data) <> 'object'
     or octet_length(p_data::text) > 1048576 then
    raise exception 'Invalid progress document' using errcode = '22023';
  end if;
  if exists (select 1 from jsonb_object_keys(p_data) k where k not in
    ('practiceProgress', 'learningProgressV1', 'atlasSavedChapters', 'discoverySavedFacts')) then
    raise exception 'Unknown progress field' using errcode = '22023';
  end if;
  if p_expected_revision = 0 then
    insert into public.sochaanaa_progress(user_id, data) values(p_user_id, p_data)
      on conflict(user_id) do nothing returning * into result;
  else
    update public.sochaanaa_progress
      set data = p_data, revision = revision + 1, updated_at = clock_timestamp()
      where user_id = p_user_id and revision = p_expected_revision
      returning * into result;
  end if;
  if result.user_id is null then
    return jsonb_build_object('conflict', true);
  end if;
  return jsonb_build_object('conflict', false, 'revision', result.revision, 'updated_at', result.updated_at);
end;
$$;
revoke all on function public.save_sochaanaa_progress(uuid,bigint,jsonb) from public, anon;
grant execute on function public.save_sochaanaa_progress(uuid,bigint,jsonb) to authenticated;
commit;
