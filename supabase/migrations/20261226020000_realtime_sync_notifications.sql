-- Gene - Dec, 25, 2026: Milestone 3 lightweight org-level Realtime sync watermark table and trigger hook

create table if not exists public.org_sync_watermarks (
  org_id uuid primary key references public.organizations(id) on delete cascade,
  latest_sync_seq bigint not null default 0,
  updated_at timestamptz not null default now()
);

alter table public.org_sync_watermarks enable row level security;

revoke all on public.org_sync_watermarks from public, anon, authenticated;
grant select on public.org_sync_watermarks to authenticated;

drop policy if exists org_sync_watermarks_select on public.org_sync_watermarks;
create policy org_sync_watermarks_select on public.org_sync_watermarks
  for select to authenticated
  using ((select private.is_org_member(org_id)));

-- Backfill existing orgs
insert into public.org_sync_watermarks (org_id, latest_sync_seq, updated_at)
select id, 0, now() from public.organizations
on conflict (org_id) do nothing;

-- Publish only org_sync_watermarks to Supabase Realtime so connected clients wake up on one filtered row
do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    if not exists (
      select 1
      from pg_publication_tables
      where pubname = 'supabase_realtime'
        and schemaname = 'public'
        and tablename = 'org_sync_watermarks'
    ) then
      execute 'alter publication supabase_realtime add table public.org_sync_watermarks';
    end if;
  end if;
end;
$$;

-- Advance org_sync_watermarks whenever bump_sync_seq() runs for any synced org table
create or replace function public.bump_sync_seq()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_seq bigint;
begin
  perform pg_advisory_xact_lock_shared(hashtextextended('gx_sync_org:' || new.org_id::text, 0));
  v_seq := nextval('public.gx_sync_seq');
  new.sync_seq := v_seq;

  if tg_table_name <> 'org_sync_watermarks' then
    insert into public.org_sync_watermarks (org_id, latest_sync_seq, updated_at)
    values (new.org_id, v_seq, now())
    on conflict (org_id) do update set
      latest_sync_seq = greatest(public.org_sync_watermarks.latest_sync_seq, excluded.latest_sync_seq),
      updated_at = excluded.updated_at;
  end if;

  return new;
end;
$$;

revoke execute on function public.bump_sync_seq() from public, anon, authenticated;
