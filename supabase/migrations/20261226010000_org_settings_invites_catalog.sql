-- Gene - Dec, 25, 2026: Milestone 2 org settings, team invitations, product categories, and UOM/barcode management

-- 1. Organization-wide synced settings (currency, tax basis points, receipt copy, reorder defaults)
create table if not exists public.org_settings (
  org_id uuid primary key references public.organizations(id) on delete cascade,
  currency_code text not null default 'USD' check (length(trim(currency_code)) between 1 and 8),
  currency_symbol text not null default '$' check (length(trim(currency_symbol)) between 1 and 8),
  default_tax_rate_bps integer not null default 0 check (default_tax_rate_bps >= 0 and default_tax_rate_bps <= 10000),
  tax_inclusive boolean not null default false,
  receipt_header text not null default '',
  receipt_footer text not null default 'Thank you for your business.',
  low_stock_default_threshold bigint not null default 10 check (low_stock_default_threshold >= 0),
  sku_prefix text not null default 'SKU' check (length(trim(sku_prefix)) between 1 and 16),
  updated_at timestamptz not null default now(),
  sync_seq bigint not null default 0
);

create index if not exists org_settings_sync_idx
  on public.org_settings (org_id, sync_seq);

alter table public.org_settings enable row level security;

revoke all on public.org_settings from public, anon, authenticated;
grant select on public.org_settings to authenticated;

drop policy if exists org_settings_select on public.org_settings;
create policy org_settings_select on public.org_settings
  for select to authenticated
  using ((select private.is_org_member(org_id)));

drop trigger if exists org_settings_sync_seq_trg on public.org_settings;
create trigger org_settings_sync_seq_trg
  before insert or update on public.org_settings
  for each row execute function public.bump_sync_seq();

-- Backfill org_settings for existing organizations
insert into public.org_settings (org_id)
select id from public.organizations
on conflict (org_id) do nothing;

-- Auto-create default org_settings when a new organization is created
create or replace function public.seed_org_settings_for_new_org()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.org_settings (org_id)
  values (new.id)
  on conflict (org_id) do nothing;
  return new;
end;
$$;

revoke execute on function public.seed_org_settings_for_new_org() from public, anon, authenticated;

drop trigger if exists organizations_seed_settings_trg on public.organizations;
create trigger organizations_seed_settings_trg
  after insert on public.organizations
  for each row execute function public.seed_org_settings_for_new_org();

-- 2. Product categories + extended product columns (category, tax override, opt-in lots, reorder thresholds)
create table if not exists public.product_categories (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id) on delete cascade,
  code text not null check (length(trim(code)) between 1 and 32),
  name text not null check (length(trim(name)) between 1 and 120),
  color_hex text not null default '#1D4ED8' check (color_hex ~ '^#[0-9A-Fa-f]{6}$'),
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  sync_seq bigint not null default 0,
  unique (org_id, code),
  unique (org_id, id)
);

create index if not exists product_categories_org_sync_idx
  on public.product_categories (org_id, sync_seq);

alter table public.product_categories enable row level security;

revoke all on public.product_categories from public, anon, authenticated;
grant select, insert, update, delete on public.product_categories to authenticated;

drop policy if exists product_categories_select on public.product_categories;
create policy product_categories_select on public.product_categories
  for select to authenticated
  using ((select private.is_org_member(org_id)));

drop policy if exists product_categories_insert on public.product_categories;
create policy product_categories_insert on public.product_categories
  for insert to authenticated
  with check ((select private.has_org_role(org_id, array['owner','admin','warehouse_manager'])));

drop policy if exists product_categories_update on public.product_categories;
create policy product_categories_update on public.product_categories
  for update to authenticated
  using ((select private.has_org_role(org_id, array['owner','admin','warehouse_manager'])))
  with check ((select private.has_org_role(org_id, array['owner','admin','warehouse_manager'])));

drop policy if exists product_categories_delete on public.product_categories;
create policy product_categories_delete on public.product_categories
  for delete to authenticated
  using ((select private.has_org_role(org_id, array['owner','admin','warehouse_manager'])));

drop trigger if exists product_categories_sync_seq_trg on public.product_categories;
create trigger product_categories_sync_seq_trg
  before insert or update on public.product_categories
  for each row execute function public.bump_sync_seq();

-- Allow product_categories tombstones so offline Drift caches drop deleted categories
alter table public.sync_tombstones
  drop constraint if exists sync_tombstones_table_name_check;
alter table public.sync_tombstones
  add constraint sync_tombstones_table_name_check check (
    table_name in (
      'stock_nodes',
      'pos_terminals',
      'products',
      'product_uoms',
      'product_barcodes',
      'product_categories'
    )
  );

drop trigger if exists product_categories_tombstone_trg on public.product_categories;
create trigger product_categories_tombstone_trg
  after delete on public.product_categories
  for each row execute function public.record_sync_tombstone();

-- Extend products with optional category, tax rate override, opt-in lot tracking, reorder defaults, and description
alter table public.products
  add column if not exists category_id uuid null,
  add column if not exists tax_rate_bps integer null,
  add column if not exists track_lots boolean not null default false,
  add column if not exists reorder_point_base bigint not null default 0,
  add column if not exists reorder_qty_base bigint not null default 0,
  add column if not exists description text not null default '';

alter table public.products
  drop constraint if exists products_tax_rate_bps_chk;
alter table public.products
  add constraint products_tax_rate_bps_chk
  check (tax_rate_bps is null or (tax_rate_bps >= 0 and tax_rate_bps <= 10000));

alter table public.products
  drop constraint if exists products_reorder_nonneg_chk;
alter table public.products
  add constraint products_reorder_nonneg_chk
  check (reorder_point_base >= 0 and reorder_qty_base >= 0);

alter table public.products
  drop constraint if exists products_org_category_fkey;
alter table public.products
  add constraint products_org_category_fkey
  foreign key (org_id, category_id)
  references public.product_categories (org_id, id)
  match simple
  on delete set null (category_id);

create index if not exists products_org_category_idx
  on public.products (org_id, category_id)
  where category_id is not null;

-- 3. Email/code organization invitations
create table if not exists public.org_invitations (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id) on delete cascade,
  email text not null check (position('@' in trim(email)) > 1),
  role text not null check (role in ('owner','admin','warehouse_manager','location_manager','cashier')),
  scoped_node_id uuid null references public.stock_nodes(id) on delete set null,
  invite_code text not null unique,
  status text not null default 'pending' check (status in ('pending','accepted','revoked','expired')),
  invited_by uuid null references auth.users(id) on delete set null,
  expires_at timestamptz not null default (now() + interval '7 days'),
  accepted_at timestamptz null,
  created_at timestamptz not null default now()
);

create index if not exists org_invitations_org_status_idx
  on public.org_invitations (org_id, status, created_at desc);

create index if not exists org_invitations_email_idx
  on public.org_invitations (lower(email));

alter table public.org_invitations enable row level security;

revoke all on public.org_invitations from public, anon, authenticated;
grant select on public.org_invitations to authenticated;

drop policy if exists org_invitations_select on public.org_invitations;
create policy org_invitations_select on public.org_invitations
  for select to authenticated
  using ((select private.has_org_role(org_id, array['owner','admin'])));

-- 4. RPCs for org settings, invitations, detailed org members, and UOM/barcode edits & deletes
create or replace function public.upsert_org_settings(
  p_org_id uuid,
  p_currency_code text,
  p_currency_symbol text,
  p_default_tax_rate_bps integer,
  p_tax_inclusive boolean,
  p_receipt_header text default '',
  p_receipt_footer text default 'Thank you for your business.',
  p_low_stock_default_threshold bigint default 10,
  p_sku_prefix text default 'SKU'
)
returns jsonb
language plpgsql
security definer
volatile
set search_path = ''
as $$
declare
  v_row public.org_settings%rowtype;
begin
  if not (select private.has_org_role(p_org_id, array['owner','admin'])) then
    raise exception 'FORBIDDEN: only owners and admins can update org settings';
  end if;

  if p_default_tax_rate_bps < 0 or p_default_tax_rate_bps > 10000 then
    raise exception 'INVALID_INPUT: default_tax_rate_bps must be between 0 and 10000';
  end if;

  if coalesce(p_low_stock_default_threshold, 0) < 0 then
    raise exception 'INVALID_INPUT: low_stock_default_threshold must be >= 0';
  end if;

  insert into public.org_settings (
    org_id,
    currency_code,
    currency_symbol,
    default_tax_rate_bps,
    tax_inclusive,
    receipt_header,
    receipt_footer,
    low_stock_default_threshold,
    sku_prefix,
    updated_at
  ) values (
    p_org_id,
    upper(coalesce(nullif(trim(p_currency_code), ''), 'USD')),
    coalesce(nullif(trim(p_currency_symbol), ''), '$'),
    p_default_tax_rate_bps,
    coalesce(p_tax_inclusive, false),
    coalesce(trim(p_receipt_header), ''),
    coalesce(trim(p_receipt_footer), ''),
    coalesce(p_low_stock_default_threshold, 10),
    upper(coalesce(nullif(trim(p_sku_prefix), ''), 'SKU')),
    now()
  )
  on conflict (org_id) do update set
    currency_code = excluded.currency_code,
    currency_symbol = excluded.currency_symbol,
    default_tax_rate_bps = excluded.default_tax_rate_bps,
    tax_inclusive = excluded.tax_inclusive,
    receipt_header = excluded.receipt_header,
    receipt_footer = excluded.receipt_footer,
    low_stock_default_threshold = excluded.low_stock_default_threshold,
    sku_prefix = excluded.sku_prefix,
    updated_at = now()
  returning * into v_row;

  return to_jsonb(v_row);
end;
$$;

create or replace function public.list_org_members_detailed(
  p_org_id uuid
)
returns jsonb
language plpgsql
security definer
stable
set search_path = ''
as $$
declare
  v_rows jsonb;
begin
  if not (select private.is_org_member(p_org_id)) then
    raise exception 'FORBIDDEN: caller is not a member of org %', p_org_id;
  end if;

  select coalesce(jsonb_agg(to_jsonb(r)), '[]'::jsonb) into v_rows
  from (
    select
      m.org_id,
      m.user_id,
      m.role,
      m.scoped_node_id,
      u.email,
      coalesce(
        nullif(trim(u.raw_user_meta_data ->> 'full_name'), ''),
        u.email,
        'User ' || left(m.user_id::text, 8)
      ) as display_label
    from public.org_members m
    left join auth.users u on u.id = m.user_id
    where m.org_id = p_org_id
    order by
      case m.role
        when 'owner' then 1
        when 'admin' then 2
        when 'warehouse_manager' then 3
        when 'location_manager' then 4
        else 5
      end,
      coalesce(u.email, m.user_id::text)
  ) r;

  return v_rows;
end;
$$;

create or replace function public.create_org_invitation(
  p_org_id uuid,
  p_email text,
  p_role text,
  p_scoped_node_id uuid default null
)
returns jsonb
language plpgsql
security definer
volatile
set search_path = ''
as $$
declare
  v_user_id uuid := (select auth.uid());
  v_caller_role text;
  v_clean_email text := lower(trim(coalesce(p_email, '')));
  v_code text;
  v_row public.org_invitations%rowtype;
begin
  if v_user_id is null then
    raise exception 'FORBIDDEN: caller is not authenticated';
  end if;

  select role into v_caller_role
  from public.org_members
  where org_id = p_org_id and user_id = v_user_id;

  if v_caller_role not in ('owner', 'admin') then
    raise exception 'FORBIDDEN: only owners and admins can invite team members';
  end if;

  if p_role = 'owner' and v_caller_role <> 'owner' then
    raise exception 'FORBIDDEN: only owners can invite another owner';
  end if;

  if position('@' in v_clean_email) <= 1 then
    raise exception 'INVALID_INPUT: enter a valid email address';
  end if;

  if p_role in ('location_manager', 'cashier') and p_scoped_node_id is null then
    raise exception 'INVALID_INPUT: scoped_node_id is required for % invitations', p_role;
  end if;

  if p_scoped_node_id is not null and not exists (
    select 1 from public.stock_nodes
    where id = p_scoped_node_id and org_id = p_org_id and is_system = false
  ) then
    raise exception 'INVALID_INPUT: scoped_node_id does not belong to org';
  end if;

  v_code := 'GX-' || upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 4))
    || '-' || upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 4));

  insert into public.org_invitations (
    org_id,
    email,
    role,
    scoped_node_id,
    invite_code,
    invited_by
  ) values (
    p_org_id,
    v_clean_email,
    p_role,
    case when p_role in ('owner','admin','warehouse_manager') then null else p_scoped_node_id end,
    v_code,
    v_user_id
  )
  returning * into v_row;

  return to_jsonb(v_row);
end;
$$;

create or replace function public.list_org_invitations(
  p_org_id uuid
)
returns jsonb
language plpgsql
security definer
stable
set search_path = ''
as $$
declare
  v_rows jsonb;
begin
  if not (select private.has_org_role(p_org_id, array['owner','admin'])) then
    raise exception 'FORBIDDEN: only owners and admins can view invitations';
  end if;

  select coalesce(jsonb_agg(to_jsonb(r)), '[]'::jsonb) into v_rows
  from (
    select *
    from public.org_invitations
    where org_id = p_org_id
    order by created_at desc
    limit 100
  ) r;

  return v_rows;
end;
$$;

create or replace function public.revoke_org_invitation(
  p_org_id uuid,
  p_invitation_id uuid
)
returns jsonb
language plpgsql
security definer
volatile
set search_path = ''
as $$
declare
  v_row public.org_invitations%rowtype;
begin
  if not (select private.has_org_role(p_org_id, array['owner','admin'])) then
    raise exception 'FORBIDDEN: only owners and admins can revoke invitations';
  end if;

  update public.org_invitations
  set status = 'revoked'
  where id = p_invitation_id
    and org_id = p_org_id
    and status = 'pending'
  returning * into v_row;

  if not found then
    raise exception 'NOT_FOUND: pending invitation not found';
  end if;

  return to_jsonb(v_row);
end;
$$;

create or replace function public.accept_org_invitation(
  p_invite_code text
)
returns jsonb
language plpgsql
security definer
volatile
set search_path = ''
as $$
declare
  v_user_id uuid := (select auth.uid());
  v_user_email text;
  v_inv public.org_invitations%rowtype;
  v_org public.organizations%rowtype;
begin
  if v_user_id is null then
    raise exception 'FORBIDDEN: caller must be signed in to accept an invitation';
  end if;

  select lower(trim(email)) into v_user_email
  from auth.users
  where id = v_user_id;

  select * into v_inv
  from public.org_invitations
  where upper(invite_code) = upper(trim(coalesce(p_invite_code, '')))
  for update;

  if not found then
    raise exception 'NOT_FOUND: invitation code not found';
  end if;

  if v_inv.status <> 'pending' then
    raise exception 'INVALID_STATE: invitation is already %', v_inv.status;
  end if;

  if v_inv.expires_at < now() then
    update public.org_invitations set status = 'expired' where id = v_inv.id;
    raise exception 'EXPIRED: invitation code has expired';
  end if;

  if v_user_email is null or lower(trim(v_inv.email)) <> v_user_email then
    raise exception 'FORBIDDEN: signed-in email does not match this invitation';
  end if;

  insert into public.org_members (org_id, user_id, role, scoped_node_id)
  values (v_inv.org_id, v_user_id, v_inv.role, v_inv.scoped_node_id)
  on conflict (org_id, user_id) do update set
    role = excluded.role,
    scoped_node_id = excluded.scoped_node_id;

  update public.org_invitations
  set status = 'accepted', accepted_at = now()
  where id = v_inv.id;

  select * into v_org from public.organizations where id = v_inv.org_id;

  return jsonb_build_object(
    'id', v_org.id,
    'name', v_org.name,
    'slug', v_org.slug,
    'role', v_inv.role,
    'scoped_node_id', v_inv.scoped_node_id
  );
end;
$$;

create or replace function public.update_product_uom(
  p_org_id uuid,
  p_uom_id uuid,
  p_name text,
  p_sell_price_minor bigint default null,
  p_is_default_receive boolean default false,
  p_is_default_sell boolean default false
)
returns jsonb
language plpgsql
security definer
volatile
set search_path = ''
as $$
declare
  v_row public.product_uoms%rowtype;
begin
  if not (select private.has_org_role(p_org_id, array['owner','admin','warehouse_manager'])) then
    raise exception 'FORBIDDEN: insufficient role to update UOM';
  end if;

  if p_sell_price_minor is not null and p_sell_price_minor < 0 then
    raise exception 'INVALID_INPUT: sell_price_minor must be >= 0';
  end if;

  update public.product_uoms
  set
    name = coalesce(nullif(trim(p_name), ''), name),
    sell_price_minor = p_sell_price_minor,
    is_default_receive = coalesce(p_is_default_receive, false),
    is_default_sell = coalesce(p_is_default_sell, false)
  where id = p_uom_id
    and org_id = p_org_id
  returning * into v_row;

  if not found then
    raise exception 'NOT_FOUND: UOM not found';
  end if;

  return to_jsonb(v_row);
end;
$$;

create or replace function public.delete_product_uom(
  p_org_id uuid,
  p_uom_id uuid
)
returns void
language plpgsql
security definer
volatile
set search_path = ''
as $$
declare
  v_mult bigint;
begin
  if not (select private.has_org_role(p_org_id, array['owner','admin','warehouse_manager'])) then
    raise exception 'FORBIDDEN: insufficient role to delete UOM';
  end if;

  select multiplier_to_base into v_mult
  from public.product_uoms
  where id = p_uom_id and org_id = p_org_id;

  if not found then
    raise exception 'NOT_FOUND: UOM not found';
  end if;

  if v_mult = 1 then
    raise exception 'INVALID_OPERATION: base UOM (x1) cannot be deleted';
  end if;

  if exists (select 1 from public.stock_ledger where org_id = p_org_id and input_uom_id = p_uom_id limit 1)
     or exists (select 1 from public.stock_transfer_lines where org_id = p_org_id and input_uom_id = p_uom_id limit 1)
     or exists (select 1 from public.pos_sale_lines where org_id = p_org_id and product_uom_id = p_uom_id limit 1) then
    raise exception 'UOM_IN_USE: cannot delete UOM already referenced by historical movements or sales';
  end if;

  delete from public.product_uoms
  where id = p_uom_id and org_id = p_org_id;
end;
$$;

create or replace function public.delete_product_barcode(
  p_org_id uuid,
  p_barcode_id uuid
)
returns void
language plpgsql
security definer
volatile
set search_path = ''
as $$
begin
  if not (select private.has_org_role(p_org_id, array['owner','admin','warehouse_manager'])) then
    raise exception 'FORBIDDEN: insufficient role to delete barcode';
  end if;

  delete from public.product_barcodes
  where id = p_barcode_id and org_id = p_org_id;
end;
$$;

-- 5. Extend sync_pull_changes to stream org_settings and product_categories cleanly
create or replace function public.sync_pull_changes(
  p_org_id uuid,
  p_cursor bigint default 0,
  p_node_id uuid default null,
  p_limit int default 500
)
returns jsonb
language plpgsql
security definer
volatile
set search_path = ''
as $$
declare
  v_user_id uuid := (select auth.uid());
  v_cursor bigint := greatest(0, coalesce(p_cursor, 0));
  v_member record;
  v_allowed_nodes uuid[] := null;
  v_requested_nodes uuid[] := null;
  v_filter_nodes uuid[] := null;
  v_limit int := greatest(1, least(coalesce(p_limit, 500), 1000));
  v_cutoff bigint;
  v_has_more boolean := false;
  v_total_found int := 0;
  v_org_settings jsonb;
  v_categories jsonb;
  v_nodes jsonb;
  v_terminals jsonb;
  v_products jsonb;
  v_uoms jsonb;
  v_barcodes jsonb;
  v_balances jsonb;
  v_transfers jsonb;
  v_transfer_lines jsonb;
  v_discrepancies jsonb;
  v_tombstones jsonb;
begin
  if v_user_id is null then
    raise exception 'FORBIDDEN: caller is not authenticated';
  end if;

  select role, scoped_node_id into v_member
  from public.org_members
  where org_id = p_org_id
    and user_id = v_user_id;

  if not found then
    raise exception 'FORBIDDEN: caller is not a member of org %', p_org_id;
  end if;

  perform pg_advisory_xact_lock(hashtextextended('gx_sync_org:' || p_org_id::text, 0));

  if v_member.role not in ('owner', 'admin', 'warehouse_manager') then
    if v_member.scoped_node_id is null then
      v_allowed_nodes := array[]::uuid[];
    else
      v_allowed_nodes := private.allowed_node_subtree(p_org_id, v_member.scoped_node_id);
    end if;
  end if;

  if p_node_id is not null then
    v_requested_nodes := private.allowed_node_subtree(p_org_id, p_node_id);
    if v_allowed_nodes is not null then
      select coalesce(array_agg(n), array[]::uuid[]) into v_filter_nodes
      from unnest(v_allowed_nodes) n
      where n = any(v_requested_nodes);
    else
      v_filter_nodes := v_requested_nodes;
    end if;
  else
    v_filter_nodes := v_allowed_nodes;
  end if;

  with all_seqs as (
    select sync_seq from public.org_settings where org_id = p_org_id and sync_seq > v_cursor
    union all
    select sync_seq from public.product_categories where org_id = p_org_id and sync_seq > v_cursor
    union all
    select sync_seq from public.stock_nodes where org_id = p_org_id and sync_seq > v_cursor
    union all
    select sync_seq from public.pos_terminals
      where org_id = p_org_id and sync_seq > v_cursor
        and (v_filter_nodes is null or location_node_id = any(v_filter_nodes) or stock_node_id = any(v_filter_nodes))
    union all
    select sync_seq from public.products where org_id = p_org_id and sync_seq > v_cursor
    union all
    select sync_seq from public.product_uoms where org_id = p_org_id and sync_seq > v_cursor
    union all
    select sync_seq from public.product_barcodes where org_id = p_org_id and sync_seq > v_cursor
    union all
    select sync_seq from public.stock_balances
      where org_id = p_org_id and sync_seq > v_cursor
        and (v_filter_nodes is null or node_id = any(v_filter_nodes))
    union all
    select sync_seq from public.stock_transfers
      where org_id = p_org_id and sync_seq > v_cursor
        and (v_filter_nodes is null or from_node_id = any(v_filter_nodes) or to_node_id = any(v_filter_nodes))
    union all
    select tl.sync_seq from public.stock_transfer_lines tl
      join public.stock_transfers t on t.id = tl.transfer_id and t.org_id = tl.org_id
      where tl.org_id = p_org_id and tl.sync_seq > v_cursor
        and (v_filter_nodes is null or t.from_node_id = any(v_filter_nodes) or t.to_node_id = any(v_filter_nodes))
    union all
    select sync_seq from public.stock_discrepancies
      where org_id = p_org_id and sync_seq > v_cursor
        and (v_filter_nodes is null or node_id = any(v_filter_nodes))
    union all
    select sync_seq from public.sync_tombstones
      where org_id = p_org_id and sync_seq > v_cursor
  ),
  bounded as (
    select sync_seq from all_seqs order by sync_seq asc limit v_limit + 1
  ),
  page_slice as (
    select sync_seq from bounded order by sync_seq asc limit v_limit
  )
  select
    (select count(*) from bounded),
    (select max(sync_seq) from page_slice)
  into v_total_found, v_cutoff;

  if v_cutoff is null then
    return jsonb_build_object(
      'next_cursor', v_cursor,
      'has_more', false,
      'changes', jsonb_build_object(
        'org_settings', '[]'::jsonb,
        'product_categories', '[]'::jsonb,
        'stock_nodes', '[]'::jsonb,
        'pos_terminals', '[]'::jsonb,
        'products', '[]'::jsonb,
        'product_uoms', '[]'::jsonb,
        'product_barcodes', '[]'::jsonb,
        'stock_balances', '[]'::jsonb,
        'stock_transfers', '[]'::jsonb,
        'stock_transfer_lines', '[]'::jsonb,
        'stock_discrepancies', '[]'::jsonb,
        'tombstones', '[]'::jsonb
      )
    );
  end if;

  v_has_more := v_total_found > v_limit;

  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_org_settings
  from public.org_settings t
  where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff;

  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_categories
  from public.product_categories t
  where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff;

  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_nodes
  from public.stock_nodes t
  where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff;

  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_terminals
  from public.pos_terminals t
  where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff
    and (v_filter_nodes is null or t.location_node_id = any(v_filter_nodes) or t.stock_node_id = any(v_filter_nodes));

  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_products
  from public.products t
  where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff;

  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_uoms
  from public.product_uoms t
  where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff;

  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_barcodes
  from public.product_barcodes t
  where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff;

  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_balances
  from public.stock_balances t
  where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff
    and (v_filter_nodes is null or t.node_id = any(v_filter_nodes));

  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_transfers
  from public.stock_transfers t
  where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff
    and (v_filter_nodes is null or t.from_node_id = any(v_filter_nodes) or t.to_node_id = any(v_filter_nodes));

  select coalesce(jsonb_agg(to_jsonb(tl) order by tl.sync_seq), '[]'::jsonb) into v_transfer_lines
  from public.stock_transfer_lines tl
  join public.stock_transfers t on t.id = tl.transfer_id and t.org_id = tl.org_id
  where tl.org_id = p_org_id and tl.sync_seq > v_cursor and tl.sync_seq <= v_cutoff
    and (v_filter_nodes is null or t.from_node_id = any(v_filter_nodes) or t.to_node_id = any(v_filter_nodes));

  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_discrepancies
  from public.stock_discrepancies t
  where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff
    and (v_filter_nodes is null or t.node_id = any(v_filter_nodes));

  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_tombstones
  from public.sync_tombstones t
  where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff;

  return jsonb_build_object(
    'next_cursor', v_cutoff,
    'has_more', v_has_more,
    'changes', jsonb_build_object(
      'org_settings', v_org_settings,
      'product_categories', v_categories,
      'stock_nodes', v_nodes,
      'pos_terminals', v_terminals,
      'products', v_products,
      'product_uoms', v_uoms,
      'product_barcodes', v_barcodes,
      'stock_balances', v_balances,
      'stock_transfers', v_transfers,
      'stock_transfer_lines', v_transfer_lines,
      'stock_discrepancies', v_discrepancies,
      'tombstones', v_tombstones
    )
  );
end;
$$;

-- Strict RPC execute permissions
revoke execute on function public.upsert_org_settings(uuid, text, text, integer, boolean, text, text, bigint, text) from public, anon;
revoke execute on function public.list_org_members_detailed(uuid) from public, anon;
revoke execute on function public.create_org_invitation(uuid, text, text, uuid) from public, anon;
revoke execute on function public.list_org_invitations(uuid) from public, anon;
revoke execute on function public.revoke_org_invitation(uuid, uuid) from public, anon;
revoke execute on function public.accept_org_invitation(text) from public, anon;
revoke execute on function public.update_product_uom(uuid, uuid, text, bigint, boolean, boolean) from public, anon;
revoke execute on function public.delete_product_uom(uuid, uuid) from public, anon;
revoke execute on function public.delete_product_barcode(uuid, uuid) from public, anon;
revoke execute on function public.sync_pull_changes(uuid, bigint, uuid, int) from public, anon;

grant execute on function public.upsert_org_settings(uuid, text, text, integer, boolean, text, text, bigint, text) to authenticated;
grant execute on function public.list_org_members_detailed(uuid) to authenticated;
grant execute on function public.create_org_invitation(uuid, text, text, uuid) to authenticated;
grant execute on function public.list_org_invitations(uuid) to authenticated;
grant execute on function public.revoke_org_invitation(uuid, uuid) to authenticated;
grant execute on function public.accept_org_invitation(text) to authenticated;
grant execute on function public.update_product_uom(uuid, uuid, text, bigint, boolean, boolean) to authenticated;
grant execute on function public.delete_product_uom(uuid, uuid) to authenticated;
grant execute on function public.delete_product_barcode(uuid, uuid) to authenticated;
grant execute on function public.sync_pull_changes(uuid, bigint, uuid, int) to authenticated;
