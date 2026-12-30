-- Gene - Dec, 30, 2026: Milestone 8 Customer CRM, store credit ledger, loyalty points, tier pricing, and promotions

-- 1. Core CRM, ledger, tier pricing, and promotion tables
create table if not exists public.customers (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id) on delete cascade,
  code text not null check (length(trim(code)) between 1 and 64),
  name text not null check (length(trim(name)) between 1 and 160),
  email text not null default '',
  phone text not null default '',
  tier_code text not null default 'retail' check (tier_code in ('retail', 'vip', 'wholesale')),
  store_credit_minor bigint not null default 0,
  credit_limit_minor bigint not null default 0 check (credit_limit_minor >= 0),
  loyalty_points bigint not null default 0 check (loyalty_points >= 0),
  notes text not null default '',
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  sync_seq bigint not null default 0,
  unique (org_id, code),
  unique (org_id, id),
  check (store_credit_minor >= -credit_limit_minor)
);

create index if not exists customers_org_sync_idx
  on public.customers (org_id, sync_seq);

alter table public.customers enable row level security;
revoke all on public.customers from public, anon, authenticated;
grant select on public.customers to authenticated;

drop policy if exists customers_select on public.customers;
create policy customers_select on public.customers
  for select to authenticated
  using ((select private.is_org_member(org_id)));

drop trigger if exists customers_sync_seq_trg on public.customers;
create trigger customers_sync_seq_trg
  before insert or update on public.customers
  for each row execute function public.bump_sync_seq();

create table if not exists public.customer_credit_ledger (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id) on delete cascade,
  customer_id uuid not null references public.customers(id) on delete cascade,
  entry_type text not null check (entry_type in ('sale_redeem', 'return_refund', 'manual_topup', 'manual_deduct')),
  delta_minor bigint not null,
  balance_after_minor bigint not null,
  reference_sale_id uuid null references public.pos_sales(id) on delete set null,
  note text not null default '',
  created_by uuid null references auth.users(id) on delete set null,
  occurred_at timestamptz not null default now(),
  sync_seq bigint not null default 0
);

create index if not exists customer_credit_ledger_org_sync_idx
  on public.customer_credit_ledger (org_id, sync_seq);
create index if not exists customer_credit_ledger_cust_idx
  on public.customer_credit_ledger (org_id, customer_id, occurred_at desc);

alter table public.customer_credit_ledger enable row level security;
revoke all on public.customer_credit_ledger from public, anon, authenticated;
grant select on public.customer_credit_ledger to authenticated;

drop policy if exists customer_credit_ledger_select on public.customer_credit_ledger;
create policy customer_credit_ledger_select on public.customer_credit_ledger
  for select to authenticated
  using ((select private.is_org_member(org_id)));

drop trigger if exists customer_credit_ledger_sync_seq_trg on public.customer_credit_ledger;
create trigger customer_credit_ledger_sync_seq_trg
  before insert or update on public.customer_credit_ledger
  for each row execute function public.bump_sync_seq();

create table if not exists public.customer_loyalty_ledger (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id) on delete cascade,
  customer_id uuid not null references public.customers(id) on delete cascade,
  entry_type text not null check (entry_type in ('sale_earn', 'sale_redeem', 'return_clawback', 'adjustment')),
  delta_points bigint not null,
  points_after bigint not null,
  reference_sale_id uuid null references public.pos_sales(id) on delete set null,
  note text not null default '',
  occurred_at timestamptz not null default now(),
  sync_seq bigint not null default 0
);

create index if not exists customer_loyalty_ledger_org_sync_idx
  on public.customer_loyalty_ledger (org_id, sync_seq);
create index if not exists customer_loyalty_ledger_cust_idx
  on public.customer_loyalty_ledger (org_id, customer_id, occurred_at desc);

alter table public.customer_loyalty_ledger enable row level security;
revoke all on public.customer_loyalty_ledger from public, anon, authenticated;
grant select on public.customer_loyalty_ledger to authenticated;

drop policy if exists customer_loyalty_ledger_select on public.customer_loyalty_ledger;
create policy customer_loyalty_ledger_select on public.customer_loyalty_ledger
  for select to authenticated
  using ((select private.is_org_member(org_id)));

drop trigger if exists customer_loyalty_ledger_sync_seq_trg on public.customer_loyalty_ledger;
create trigger customer_loyalty_ledger_sync_seq_trg
  before insert or update on public.customer_loyalty_ledger
  for each row execute function public.bump_sync_seq();

create table if not exists public.product_tier_prices (
  org_id uuid not null references public.organizations(id) on delete cascade,
  product_id uuid not null references public.products(id) on delete cascade,
  product_uom_id uuid not null references public.product_uoms(id) on delete cascade,
  tier_code text not null check (tier_code in ('retail', 'vip', 'wholesale')),
  price_minor bigint not null check (price_minor >= 0),
  sync_seq bigint not null default 0,
  primary key (org_id, product_id, product_uom_id, tier_code)
);

create index if not exists product_tier_prices_org_sync_idx
  on public.product_tier_prices (org_id, sync_seq);

alter table public.product_tier_prices enable row level security;
revoke all on public.product_tier_prices from public, anon, authenticated;
grant select on public.product_tier_prices to authenticated;

drop policy if exists product_tier_prices_select on public.product_tier_prices;
create policy product_tier_prices_select on public.product_tier_prices
  for select to authenticated
  using ((select private.is_org_member(org_id)));

drop trigger if exists product_tier_prices_sync_seq_trg on public.product_tier_prices;
create trigger product_tier_prices_sync_seq_trg
  before insert or update on public.product_tier_prices
  for each row execute function public.bump_sync_seq();

create table if not exists public.promotions (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id) on delete cascade,
  code text not null check (length(trim(code)) between 1 and 64),
  name text not null check (length(trim(name)) between 1 and 160),
  promo_type text not null check (promo_type in ('percent_bps', 'fixed_minor')),
  value_int bigint not null check (value_int > 0),
  min_subtotal_minor bigint not null default 0 check (min_subtotal_minor >= 0),
  category_id uuid null references public.product_categories(id) on delete set null,
  auto_apply boolean not null default false,
  starts_at timestamptz null,
  ends_at timestamptz null,
  is_active boolean not null default true,
  sync_seq bigint not null default 0,
  unique (org_id, code)
);

create index if not exists promotions_org_sync_idx
  on public.promotions (org_id, sync_seq);

alter table public.promotions enable row level security;
revoke all on public.promotions from public, anon, authenticated;
grant select on public.promotions to authenticated;

drop policy if exists promotions_select on public.promotions;
create policy promotions_select on public.promotions
  for select to authenticated
  using ((select private.is_org_member(org_id)));

drop trigger if exists promotions_sync_seq_trg on public.promotions;
create trigger promotions_sync_seq_trg
  before insert or update on public.promotions
  for each row execute function public.bump_sync_seq();

-- 2. Extend sync_tombstones for customers, promotions, and composite-key product_tier_prices deletes
alter table public.sync_tombstones
  alter column record_id drop not null;
alter table public.sync_tombstones
  add column if not exists record_key text null;

alter table public.sync_tombstones
  drop constraint if exists sync_tombstones_table_name_check;
alter table public.sync_tombstones
  add constraint sync_tombstones_table_name_check check (
    table_name in (
      'stock_nodes',
      'pos_terminals',
      'products',
      'product_categories',
      'product_uoms',
      'product_barcodes',
      'suppliers',
      'customers',
      'product_tier_prices',
      'promotions'
    )
  );

create or replace function public.record_tier_price_tombstone()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if exists (select 1 from public.organizations where id = old.org_id) then
    insert into public.sync_tombstones (org_id, table_name, record_id, record_key)
    values (
      old.org_id,
      'product_tier_prices',
      null,
      old.product_id::text || ':' || old.product_uom_id::text || ':' || old.tier_code
    );
  end if;
  return old;
end;
$$;

revoke execute on function public.record_tier_price_tombstone() from public, anon, authenticated;

drop trigger if exists product_tier_prices_tombstone_trg on public.product_tier_prices;
create trigger product_tier_prices_tombstone_trg
  after delete on public.product_tier_prices
  for each row execute function public.record_tier_price_tombstone();

drop trigger if exists customers_tombstone_trg on public.customers;
create trigger customers_tombstone_trg
  after delete on public.customers
  for each row execute function public.record_sync_tombstone();

drop trigger if exists promotions_tombstone_trg on public.promotions;
create trigger promotions_tombstone_trg
  after delete on public.promotions
  for each row execute function public.record_sync_tombstone();

-- 3. Extend org_settings and pos_sales
alter table public.org_settings
  add column if not exists loyalty_earn_pts_per_major integer not null default 1
    check (loyalty_earn_pts_per_major >= 0),
  add column if not exists loyalty_point_value_minor integer not null default 1
    check (loyalty_point_value_minor >= 0);

drop function if exists public.upsert_org_settings(uuid, text, text, integer, boolean, text, text, bigint, text);
create or replace function public.upsert_org_settings(
  p_org_id uuid,
  p_currency_code text,
  p_currency_symbol text,
  p_default_tax_rate_bps integer,
  p_tax_inclusive boolean,
  p_receipt_header text default '',
  p_receipt_footer text default 'Thank you for your business.',
  p_low_stock_default_threshold bigint default 10,
  p_sku_prefix text default 'SKU',
  p_loyalty_earn_pts_per_major integer default 1,
  p_loyalty_point_value_minor integer default 1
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

  if coalesce(p_loyalty_earn_pts_per_major, 0) < 0 or coalesce(p_loyalty_point_value_minor, 0) < 0 then
    raise exception 'INVALID_INPUT: loyalty settings must be >= 0';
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
    loyalty_earn_pts_per_major,
    loyalty_point_value_minor,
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
    coalesce(p_loyalty_earn_pts_per_major, 1),
    coalesce(p_loyalty_point_value_minor, 1),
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
    loyalty_earn_pts_per_major = excluded.loyalty_earn_pts_per_major,
    loyalty_point_value_minor = excluded.loyalty_point_value_minor,
    updated_at = now()
  returning * into v_row;

  return to_jsonb(v_row);
end;
$$;

revoke execute on function public.upsert_org_settings(uuid, text, text, integer, boolean, text, text, bigint, text, integer, integer) from public, anon;
grant execute on function public.upsert_org_settings(uuid, text, text, integer, boolean, text, text, bigint, text, integer, integer) to authenticated;

alter table public.pos_sales
  add column if not exists customer_id uuid null references public.customers(id) on delete set null,
  add column if not exists promo_code text null,
  add column if not exists loyalty_points_earned bigint not null default 0,
  add column if not exists loyalty_points_redeemed bigint not null default 0;

-- 4. Admin RPCs for customers, store credit ledger, loyalty ledger, tier prices, and promotions
create or replace function public.upsert_customer(
  p_org_id uuid,
  p_id uuid default null,
  p_code text default null,
  p_name text default null,
  p_email text default '',
  p_phone text default '',
  p_tier_code text default 'retail',
  p_credit_limit_minor bigint default 0,
  p_notes text default '',
  p_is_active boolean default true
)
returns jsonb
language plpgsql
security definer
volatile
set search_path = ''
as $$
declare
  v_clean_code text := upper(nullif(trim(coalesce(p_code, '')), ''));
  v_clean_name text := nullif(trim(coalesce(p_name, '')), '');
  v_tier text := coalesce(nullif(trim(coalesce(p_tier_code, '')), ''), 'retail');
  v_limit bigint := coalesce(p_credit_limit_minor, 0);
  v_existing public.customers%rowtype;
  v_row public.customers%rowtype;
begin
  if not (select private.has_org_role(p_org_id, array['owner', 'admin', 'warehouse_manager', 'location_manager'])) then
    raise exception 'FORBIDDEN: insufficient permission to manage customers';
  end if;
  if v_clean_name is null then
    raise exception 'INVALID_INPUT: customer name is required';
  end if;
  if v_tier not in ('retail', 'vip', 'wholesale') then
    raise exception 'INVALID_INPUT: tier_code must be retail, vip, or wholesale';
  end if;
  if v_limit < 0 then
    raise exception 'INVALID_INPUT: credit_limit_minor must be >= 0';
  end if;

  if p_id is not null then
    select * into v_existing from public.customers where id = p_id for update;
    if found then
      if v_existing.org_id <> p_org_id then
        raise exception 'FORBIDDEN: customer does not belong to org %', p_org_id;
      end if;
      if v_existing.store_credit_minor < -v_limit then
        raise exception 'INVALID_INPUT: current balance % is below new credit limit -%', v_existing.store_credit_minor, v_limit;
      end if;
      update public.customers
      set
        code = coalesce(v_clean_code, code),
        name = v_clean_name,
        email = coalesce(trim(p_email), ''),
        phone = coalesce(trim(p_phone), ''),
        tier_code = v_tier,
        credit_limit_minor = v_limit,
        notes = coalesce(trim(p_notes), ''),
        is_active = coalesce(p_is_active, true),
        updated_at = now()
      where id = p_id and org_id = p_org_id
      returning * into v_row;
      return to_jsonb(v_row);
    end if;
  end if;

  if v_clean_code is null then
    raise exception 'INVALID_INPUT: customer code is required';
  end if;

  insert into public.customers (
    id, org_id, code, name, email, phone, tier_code,
    credit_limit_minor, notes, is_active, updated_at
  ) values (
    coalesce(p_id, gen_random_uuid()),
    p_org_id,
    v_clean_code,
    v_clean_name,
    coalesce(trim(p_email), ''),
    coalesce(trim(p_phone), ''),
    v_tier,
    v_limit,
    coalesce(trim(p_notes), ''),
    coalesce(p_is_active, true),
    now()
  )
  returning * into v_row;

  return to_jsonb(v_row);
end;
$$;

create or replace function public.adjust_customer_store_credit(
  p_org_id uuid,
  p_customer_id uuid,
  p_delta_minor bigint,
  p_note text default ''
)
returns jsonb
language plpgsql
security definer
volatile
set search_path = ''
as $$
declare
  v_user_id uuid := (select auth.uid());
  v_cust public.customers%rowtype;
  v_next bigint;
  v_entry_type text;
begin
  if not (select private.has_org_role(p_org_id, array['owner', 'admin', 'warehouse_manager', 'location_manager'])) then
    raise exception 'FORBIDDEN: insufficient permission to adjust store credit';
  end if;
  if coalesce(p_delta_minor, 0) = 0 then
    raise exception 'INVALID_INPUT: delta_minor must be non-zero';
  end if;

  select * into v_cust
  from public.customers
  where id = p_customer_id and org_id = p_org_id
  for update;
  if not found then
    raise exception 'CUSTOMER_NOT_FOUND: customer % not found', p_customer_id;
  end if;

  v_next := v_cust.store_credit_minor + p_delta_minor;
  if v_next < -v_cust.credit_limit_minor then
    raise exception 'INSUFFICIENT_STORE_CREDIT: resulting balance % is below credit limit -%', v_next, v_cust.credit_limit_minor;
  end if;

  update public.customers
  set store_credit_minor = v_next, updated_at = now()
  where id = p_customer_id and org_id = p_org_id
  returning * into v_cust;

  v_entry_type := case when p_delta_minor > 0 then 'manual_topup' else 'manual_deduct' end;
  insert into public.customer_credit_ledger (
    org_id, customer_id, entry_type, delta_minor, balance_after_minor, note, created_by, occurred_at
  ) values (
    p_org_id, p_customer_id, v_entry_type, p_delta_minor, v_next, coalesce(trim(p_note), ''), v_user_id, now()
  );

  return to_jsonb(v_cust);
end;
$$;

create or replace function public.adjust_customer_loyalty(
  p_org_id uuid,
  p_customer_id uuid,
  p_delta_points bigint,
  p_note text default ''
)
returns jsonb
language plpgsql
security definer
volatile
set search_path = ''
as $$
declare
  v_cust public.customers%rowtype;
  v_next bigint;
begin
  if not (select private.has_org_role(p_org_id, array['owner', 'admin', 'warehouse_manager', 'location_manager'])) then
    raise exception 'FORBIDDEN: insufficient permission to adjust loyalty points';
  end if;
  if coalesce(p_delta_points, 0) = 0 then
    raise exception 'INVALID_INPUT: delta_points must be non-zero';
  end if;

  select * into v_cust
  from public.customers
  where id = p_customer_id and org_id = p_org_id
  for update;
  if not found then
    raise exception 'CUSTOMER_NOT_FOUND: customer % not found', p_customer_id;
  end if;

  v_next := v_cust.loyalty_points + p_delta_points;
  if v_next < 0 then
    raise exception 'INSUFFICIENT_LOYALTY_POINTS: resulting loyalty points (%) cannot be negative', v_next;
  end if;

  update public.customers
  set loyalty_points = v_next, updated_at = now()
  where id = p_customer_id and org_id = p_org_id
  returning * into v_cust;

  insert into public.customer_loyalty_ledger (
    org_id, customer_id, entry_type, delta_points, points_after, note, occurred_at
  ) values (
    p_org_id, p_customer_id, 'adjustment', p_delta_points, v_next, coalesce(trim(p_note), ''), now()
  );

  return to_jsonb(v_cust);
end;
$$;

create or replace function public.upsert_product_tier_price(
  p_org_id uuid,
  p_product_id uuid,
  p_product_uom_id uuid,
  p_tier_code text,
  p_price_minor bigint
)
returns jsonb
language plpgsql
security definer
volatile
set search_path = ''
as $$
declare
  v_tier text := trim(coalesce(p_tier_code, ''));
  v_row public.product_tier_prices%rowtype;
begin
  if not (select private.has_org_role(p_org_id, array['owner', 'admin', 'warehouse_manager'])) then
    raise exception 'FORBIDDEN: insufficient permission to manage tier prices';
  end if;
  if v_tier not in ('retail', 'vip', 'wholesale') then
    raise exception 'INVALID_INPUT: tier_code must be retail, vip, or wholesale';
  end if;
  if coalesce(p_price_minor, -1) < 0 then
    raise exception 'INVALID_INPUT: price_minor must be >= 0';
  end if;
  if not exists (
    select 1 from public.product_uoms
    where id = p_product_uom_id and product_id = p_product_id and org_id = p_org_id
  ) then
    raise exception 'UOM_NOT_FOUND: product UOM does not belong to product in org';
  end if;

  insert into public.product_tier_prices (
    org_id, product_id, product_uom_id, tier_code, price_minor
  ) values (
    p_org_id, p_product_id, p_product_uom_id, v_tier, p_price_minor
  )
  on conflict (org_id, product_id, product_uom_id, tier_code) do update set
    price_minor = excluded.price_minor
  returning * into v_row;

  return to_jsonb(v_row);
end;
$$;

create or replace function public.delete_product_tier_price(
  p_org_id uuid,
  p_product_id uuid,
  p_product_uom_id uuid,
  p_tier_code text
)
returns void
language plpgsql
security definer
volatile
set search_path = ''
as $$
begin
  if not (select private.has_org_role(p_org_id, array['owner', 'admin', 'warehouse_manager'])) then
    raise exception 'FORBIDDEN: insufficient permission to delete tier price';
  end if;

  delete from public.product_tier_prices
  where org_id = p_org_id
    and product_id = p_product_id
    and product_uom_id = p_product_uom_id
    and tier_code = trim(coalesce(p_tier_code, ''));
end;
$$;

create or replace function public.upsert_promotion(
  p_org_id uuid,
  p_id uuid default null,
  p_code text default null,
  p_name text default null,
  p_promo_type text default 'percent_bps',
  p_value_int bigint default 0,
  p_min_subtotal_minor bigint default 0,
  p_category_id uuid default null,
  p_auto_apply boolean default false,
  p_starts_at timestamptz default null,
  p_ends_at timestamptz default null,
  p_is_active boolean default true
)
returns jsonb
language plpgsql
security definer
volatile
set search_path = ''
as $$
declare
  v_clean_code text := upper(nullif(trim(coalesce(p_code, '')), ''));
  v_clean_name text := nullif(trim(coalesce(p_name, '')), '');
  v_type text := trim(coalesce(p_promo_type, ''));
  v_existing public.promotions%rowtype;
  v_row public.promotions%rowtype;
begin
  if not (select private.has_org_role(p_org_id, array['owner', 'admin', 'warehouse_manager'])) then
    raise exception 'FORBIDDEN: insufficient permission to manage promotions';
  end if;
  if v_clean_name is null then
    raise exception 'INVALID_INPUT: promotion name is required';
  end if;
  if v_type not in ('percent_bps', 'fixed_minor') then
    raise exception 'INVALID_INPUT: promo_type must be percent_bps or fixed_minor';
  end if;
  if coalesce(p_value_int, 0) <= 0 then
    raise exception 'INVALID_INPUT: value_int must be > 0';
  end if;
  if v_type = 'percent_bps' and p_value_int > 10000 then
    raise exception 'INVALID_INPUT: percent_bps must be <= 10000';
  end if;
  if coalesce(p_min_subtotal_minor, 0) < 0 then
    raise exception 'INVALID_INPUT: min_subtotal_minor must be >= 0';
  end if;
  if p_category_id is not null and not exists (
    select 1 from public.product_categories where id = p_category_id and org_id = p_org_id
  ) then
    raise exception 'CATEGORY_NOT_FOUND: category does not belong to org';
  end if;
  if p_starts_at is not null and p_ends_at is not null and p_ends_at < p_starts_at then
    raise exception 'INVALID_INPUT: ends_at must be >= starts_at';
  end if;

  if p_id is not null then
    select * into v_existing from public.promotions where id = p_id for update;
    if found then
      if v_existing.org_id <> p_org_id then
        raise exception 'FORBIDDEN: promotion does not belong to org %', p_org_id;
      end if;
      update public.promotions
      set
        code = coalesce(v_clean_code, code),
        name = v_clean_name,
        promo_type = v_type,
        value_int = p_value_int,
        min_subtotal_minor = coalesce(p_min_subtotal_minor, 0),
        category_id = p_category_id,
        auto_apply = coalesce(p_auto_apply, false),
        starts_at = p_starts_at,
        ends_at = p_ends_at,
        is_active = coalesce(p_is_active, true)
      where id = p_id and org_id = p_org_id
      returning * into v_row;
      return to_jsonb(v_row);
    end if;
  end if;

  if v_clean_code is null then
    raise exception 'INVALID_INPUT: promotion code is required';
  end if;

  insert into public.promotions (
    id, org_id, code, name, promo_type, value_int,
    min_subtotal_minor, category_id, auto_apply, starts_at, ends_at, is_active
  ) values (
    coalesce(p_id, gen_random_uuid()),
    p_org_id,
    v_clean_code,
    v_clean_name,
    v_type,
    p_value_int,
    coalesce(p_min_subtotal_minor, 0),
    p_category_id,
    coalesce(p_auto_apply, false),
    p_starts_at,
    p_ends_at,
    coalesce(p_is_active, true)
  )
  returning * into v_row;

  return to_jsonb(v_row);
end;
$$;

revoke execute on function public.upsert_customer(uuid, uuid, text, text, text, text, text, bigint, text, boolean) from public, anon;
revoke execute on function public.adjust_customer_store_credit(uuid, uuid, bigint, text) from public, anon;
revoke execute on function public.adjust_customer_loyalty(uuid, uuid, bigint, text) from public, anon;
revoke execute on function public.upsert_product_tier_price(uuid, uuid, uuid, text, bigint) from public, anon;
revoke execute on function public.delete_product_tier_price(uuid, uuid, uuid, text) from public, anon;
revoke execute on function public.upsert_promotion(uuid, uuid, text, text, text, bigint, bigint, uuid, boolean, timestamptz, timestamptz, boolean) from public, anon;

grant execute on function public.upsert_customer(uuid, uuid, text, text, text, text, text, bigint, text, boolean) to authenticated;
grant execute on function public.adjust_customer_store_credit(uuid, uuid, bigint, text) to authenticated;
grant execute on function public.adjust_customer_loyalty(uuid, uuid, bigint, text) to authenticated;
grant execute on function public.upsert_product_tier_price(uuid, uuid, uuid, text, bigint) to authenticated;
grant execute on function public.delete_product_tier_price(uuid, uuid, uuid, text) to authenticated;
grant execute on function public.upsert_promotion(uuid, uuid, text, text, text, bigint, bigint, uuid, boolean, timestamptz, timestamptz, boolean) to authenticated;

-- 5. Extend private.apply_commercial_pos_sale with tier pricing, promotions, store credit tender, and loyalty earn/redeem
create or replace function private.apply_commercial_pos_sale(
  p_org_id uuid,
  p_user_id uuid,
  p_device_id text,
  p_idem_key uuid,
  p_occurred_at timestamptz,
  p_payload jsonb,
  p_can_override_price boolean,
  p_customer_id uuid
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_terminal record;
  v_sale_id uuid;
  v_receipt_no text;
  v_shift_id uuid;
  v_shift public.pos_shifts%rowtype;
  v_sale_customer_id uuid;
  v_cust public.customers%rowtype;
  v_customer_name text;
  v_promo_code text;
  v_promo public.promotions%rowtype;
  v_promo_discount_minor bigint := 0;
  v_eligible_subtotal_minor bigint := 0;
  v_loyalty_redeemed bigint := 0;
  v_loyalty_earned bigint := 0;
  v_loyalty_earn_rate int := 1;
  v_loyalty_point_value int := 1;
  v_loyalty_discount_minor bigint := 0;
  v_manual_discount_minor bigint := 0;
  v_line jsonb;
  v_prod_id uuid;
  v_prod_cat_id uuid;
  v_uom_id uuid;
  v_qty_base bigint;
  v_input_qty bigint;
  v_catalog_price_minor bigint;
  v_tier_price_minor bigint;
  v_expected_price_minor bigint;
  v_unit_price_minor bigint;
  v_line_total_minor bigint;
  v_line_discount_minor bigint;
  v_line_tax_minor bigint;
  v_subtotal_minor bigint := 0;
  v_discount_minor bigint;
  v_tax_minor bigint;
  v_tax_inclusive boolean;
  v_expected_total_minor bigint;
  v_declared_total_minor bigint;
  v_max_cashier_discount_bps int := 0;
  v_payment jsonb;
  v_pay_method text;
  v_pay_amount bigint;
  v_tendered_minor bigint := 0;
  v_cash_paid_minor bigint := 0;
  v_store_credit_used bigint := 0;
  v_change_minor bigint := 0;
  v_next_credit bigint;
  v_next_points bigint;
begin
  if jsonb_typeof(p_payload -> 'lines') <> 'array' or jsonb_array_length(p_payload -> 'lines') = 0 then
    raise exception 'INVALID_PAYLOAD: pos_sale requires at least one line';
  end if;
  if jsonb_array_length(p_payload -> 'lines') > 500 then
    raise exception 'LINES_TOO_LARGE: max 500 lines per event';
  end if;

  select * into v_terminal
  from public.pos_terminals
  where id = (p_payload ->> 'pos_terminal_id')::uuid
    and org_id = p_org_id
    and is_active = true;

  if v_terminal is null then
    raise exception 'POS_NOT_FOUND: active POS terminal not found';
  end if;
  if not private.can_access_node(p_org_id, v_terminal.stock_node_id) then
    raise exception 'FORBIDDEN: user cannot sell from POS stock node';
  end if;
  if not private.is_physical_org_node(p_org_id, v_terminal.stock_node_id) then
    raise exception 'INVALID_NODE: POS stock node must be active';
  end if;

  v_shift_id := nullif(p_payload ->> 'shift_id', '')::uuid;
  if v_shift_id is not null then
    select * into v_shift
    from public.pos_shifts
    where id = v_shift_id
      and org_id = p_org_id
      and pos_terminal_id = v_terminal.id
    for update;
    if not found then
      raise exception 'SHIFT_NOT_FOUND: POS shift % not found for terminal', v_shift_id;
    end if;
  end if;

  select
    coalesce(max_cashier_discount_bps, 1000),
    coalesce(loyalty_earn_pts_per_major, 1),
    coalesce(loyalty_point_value_minor, 1)
  into v_max_cashier_discount_bps, v_loyalty_earn_rate, v_loyalty_point_value
  from public.org_settings
  where org_id = p_org_id;

  v_max_cashier_discount_bps := coalesce(v_max_cashier_discount_bps, 1000);
  v_loyalty_earn_rate := coalesce(v_loyalty_earn_rate, 1);
  v_loyalty_point_value := coalesce(v_loyalty_point_value, 1);

  v_sale_customer_id := nullif(p_payload ->> 'customer_id', '')::uuid;
  v_promo_code := nullif(upper(trim(coalesce(p_payload ->> 'promo_code', ''))), '');
  v_loyalty_redeemed := greatest(0, coalesce(nullif(p_payload ->> 'loyalty_points_redeemed', '')::bigint, 0));

  if v_sale_customer_id is not null then
    select * into v_cust
    from public.customers
    where id = v_sale_customer_id and org_id = p_org_id
    for update;
    if not found then
      raise exception 'CUSTOMER_NOT_FOUND: customer % not found in org', v_sale_customer_id;
    end if;
    if not v_cust.is_active then
      raise exception 'CUSTOMER_INACTIVE: customer % is inactive', v_sale_customer_id;
    end if;
    if v_loyalty_redeemed > v_cust.loyalty_points then
      raise exception 'INSUFFICIENT_LOYALTY_POINTS: requested % points, available %', v_loyalty_redeemed, v_cust.loyalty_points;
    end if;
    v_customer_name := coalesce(nullif(trim(coalesce(p_payload ->> 'customer_name', '')), ''), v_cust.name);
  else
    if v_loyalty_redeemed > 0 then
      raise exception 'LOYALTY_REQUIRES_CUSTOMER: cannot redeem loyalty points without customer_id';
    end if;
    v_customer_name := nullif(trim(coalesce(p_payload ->> 'customer_name', '')), '');
  end if;

  if v_promo_code is not null then
    select * into v_promo
    from public.promotions
    where org_id = p_org_id
      and upper(code) = v_promo_code
      and is_active = true
      and (starts_at is null or starts_at <= p_occurred_at)
      and (ends_at is null or ends_at >= p_occurred_at);
    if not found then
      raise exception 'PROMO_NOT_FOUND: active promotion % not found', v_promo_code;
    end if;
  end if;

  v_sale_id := coalesce(nullif(p_payload ->> 'sale_id', '')::uuid, gen_random_uuid());
  v_receipt_no := coalesce(nullif(p_payload ->> 'receipt_no', ''), 'RCP-' || left(replace(v_sale_id::text, '-', ''), 12));
  v_discount_minor := greatest(0, coalesce(nullif(p_payload ->> 'discount_minor', '')::bigint, 0));
  v_tax_minor := greatest(0, coalesce(nullif(p_payload ->> 'tax_minor', '')::bigint, 0));
  v_tax_inclusive := coalesce((p_payload ->> 'tax_inclusive')::boolean, false);
  v_declared_total_minor := nullif(p_payload ->> 'total_minor', '')::bigint;

  insert into public.pos_sales (
    id, org_id, pos_terminal_id, location_node_id, stock_node_id,
    shift_id, receipt_no, subtotal_minor, discount_minor, tax_minor, tax_inclusive,
    total_minor, tendered_minor, change_minor, customer_id, customer_name, promo_code,
    loyalty_points_earned, loyalty_points_redeemed, notes,
    status, idempotency_key, sold_by, device_id, sold_at
  )
  values (
    v_sale_id,
    p_org_id,
    v_terminal.id,
    v_terminal.location_node_id,
    v_terminal.stock_node_id,
    v_shift_id,
    v_receipt_no,
    0,
    v_discount_minor,
    v_tax_minor,
    v_tax_inclusive,
    coalesce(v_declared_total_minor, 0),
    0,
    0,
    v_sale_customer_id,
    v_customer_name,
    v_promo_code,
    0,
    v_loyalty_redeemed,
    nullif(trim(coalesce(p_payload ->> 'notes', '')), ''),
    'completed',
    p_idem_key,
    p_user_id,
    p_device_id,
    p_occurred_at
  );

  for v_line in
    select elem
    from jsonb_array_elements(p_payload -> 'lines') as elem
    order by coalesce(elem ->> 'product_id', '')
  loop
    v_prod_id := (v_line ->> 'product_id')::uuid;
    v_uom_id := nullif(v_line ->> 'product_uom_id', '')::uuid;
    v_qty_base := private.resolve_qty_base(
      p_org_id,
      v_prod_id,
      v_uom_id,
      nullif(v_line ->> 'input_qty', '')::bigint,
      nullif(v_line ->> 'qty_base', '')::bigint,
      true
    );
    v_input_qty := coalesce(nullif(v_line ->> 'input_qty', '')::bigint, v_qty_base);

    v_tier_price_minor := null;
    if v_uom_id is not null then
      select coalesce(u.sell_price_minor, p.price_minor * u.multiplier_to_base), p.category_id
      into v_catalog_price_minor, v_prod_cat_id
      from public.product_uoms u
      join public.products p on p.id = u.product_id and p.org_id = u.org_id
      where u.id = v_uom_id
        and u.org_id = p_org_id
        and u.product_id = v_prod_id;

      if v_sale_customer_id is not null then
        select tp.price_minor into v_tier_price_minor
        from public.product_tier_prices tp
        where tp.org_id = p_org_id
          and tp.product_id = v_prod_id
          and tp.product_uom_id = v_uom_id
          and tp.tier_code = v_cust.tier_code;
      end if;
    else
      select p.price_minor, p.category_id
      into v_catalog_price_minor, v_prod_cat_id
      from public.products p
      where p.id = v_prod_id
        and p.org_id = p_org_id;

      if v_sale_customer_id is not null then
        select tp.price_minor into v_tier_price_minor
        from public.product_tier_prices tp
        join public.product_uoms u on u.id = tp.product_uom_id and u.org_id = tp.org_id
        where tp.org_id = p_org_id
          and tp.product_id = v_prod_id
          and u.multiplier_to_base = 1
          and tp.tier_code = v_cust.tier_code
        limit 1;
      end if;
    end if;

    v_expected_price_minor := coalesce(v_tier_price_minor, v_catalog_price_minor);
    v_unit_price_minor := coalesce(nullif(v_line ->> 'unit_price_minor', '')::bigint, v_expected_price_minor);
    if v_unit_price_minor < 0 then
      raise exception 'INVALID_PRICE: unit_price_minor must be >= 0';
    end if;
    if v_unit_price_minor <> v_catalog_price_minor
       and (v_tier_price_minor is null or v_unit_price_minor <> v_tier_price_minor)
       and not p_can_override_price then
      raise exception 'FORBIDDEN: cashiers cannot override catalog unit price (expected %, got %)',
        v_expected_price_minor, v_unit_price_minor;
    end if;

    if v_line ? 'line_total_minor' and v_line ->> 'line_total_minor' is not null then
      v_line_total_minor := (v_line ->> 'line_total_minor')::bigint;
      if v_line_total_minor <> (v_input_qty * v_unit_price_minor) then
        raise exception 'TOTAL_MISMATCH: line_total_minor % does not equal % * %',
          v_line_total_minor, v_input_qty, v_unit_price_minor;
      end if;
    else
      v_line_total_minor := v_input_qty * v_unit_price_minor;
    end if;

    v_line_discount_minor := greatest(0, coalesce(nullif(v_line ->> 'discount_minor', '')::bigint, 0));
    v_line_tax_minor := greatest(0, coalesce(nullif(v_line ->> 'tax_minor', '')::bigint, 0));
    v_subtotal_minor := v_subtotal_minor + v_line_total_minor;

    if v_promo_code is not null then
      if v_promo.category_id is null or v_promo.category_id = v_prod_cat_id then
        v_eligible_subtotal_minor := v_eligible_subtotal_minor + v_line_total_minor;
      end if;
    end if;

    insert into public.pos_sale_lines (
      org_id, sale_id, product_id, product_uom_id,
      input_qty, qty_base, unit_price_minor, line_total_minor,
      discount_minor, tax_minor
    )
    values (
      p_org_id,
      v_sale_id,
      v_prod_id,
      v_uom_id,
      v_input_qty,
      v_qty_base,
      v_unit_price_minor,
      v_line_total_minor,
      v_line_discount_minor,
      v_line_tax_minor
    );

    perform private.post_double_entry_movement(
      p_org_id => p_org_id,
      p_from_node_id => v_terminal.stock_node_id,
      p_to_node_id => p_customer_id,
      p_product_id => v_prod_id,
      p_qty_base => v_qty_base,
      p_reason => 'pos_sale',
      p_idempotency_key => p_idem_key,
      p_input_uom_id => v_uom_id,
      p_input_qty => v_input_qty,
      p_reference_type => 'pos_sale',
      p_reference_id => v_sale_id,
      p_created_by => p_user_id,
      p_device_id => p_device_id,
      p_occurred_at => p_occurred_at,
      p_enforce_non_negative => false,
      p_record_negative_discrepancy => true
    );
  end loop;

  if v_promo_code is not null then
    if v_subtotal_minor < v_promo.min_subtotal_minor then
      raise exception 'PROMO_MIN_SUBTOTAL: subtotal % is below promo minimum %', v_subtotal_minor, v_promo.min_subtotal_minor;
    end if;
    if v_promo.promo_type = 'percent_bps' then
      v_promo_discount_minor := ((v_eligible_subtotal_minor * v_promo.value_int) + 5000) / 10000;
    else
      v_promo_discount_minor := least(v_eligible_subtotal_minor, v_promo.value_int);
    end if;
  end if;

  v_loyalty_discount_minor := v_loyalty_redeemed * v_loyalty_point_value;

  if v_discount_minor > v_subtotal_minor then
    raise exception 'INVALID_DISCOUNT: discount_minor % exceeds subtotal_minor %',
      v_discount_minor, v_subtotal_minor;
  end if;

  v_manual_discount_minor := greatest(0, v_discount_minor - v_promo_discount_minor - v_loyalty_discount_minor);
  if v_manual_discount_minor > 0 and not p_can_override_price then
    if ((v_subtotal_minor * coalesce(v_max_cashier_discount_bps, 0)) + 5000) / 10000 < v_manual_discount_minor then
      raise exception 'FORBIDDEN: discount exceeds cashier discount cap';
    end if;
  end if;

  v_expected_total_minor := case
    when v_tax_inclusive then v_subtotal_minor - v_discount_minor
    else v_subtotal_minor - v_discount_minor + v_tax_minor
  end;

  if v_declared_total_minor is not null and v_declared_total_minor <> v_expected_total_minor then
    raise exception 'TOTAL_MISMATCH: sale total_minor % does not match expected %',
      v_declared_total_minor, v_expected_total_minor;
  end if;

  if jsonb_typeof(p_payload -> 'payments') = 'array' and jsonb_array_length(p_payload -> 'payments') > 0 then
    for v_payment in select * from jsonb_array_elements(p_payload -> 'payments') loop
      v_pay_method := coalesce(nullif(trim(v_payment ->> 'payment_method'), ''), 'cash');
      v_pay_amount := coalesce((v_payment ->> 'amount_minor')::bigint, 0);
      if v_pay_amount <= 0 then
        raise exception 'INVALID_PAYMENT: payment amount_minor must be > 0';
      end if;
      v_tendered_minor := v_tendered_minor + v_pay_amount;
      if v_pay_method = 'cash' then
        v_cash_paid_minor := v_cash_paid_minor + v_pay_amount;
      elsif v_pay_method = 'store_credit' then
        v_store_credit_used := v_store_credit_used + v_pay_amount;
      end if;
      insert into public.pos_sale_payments (
        org_id, sale_id, payment_method, amount_minor, reference_no
      ) values (
        p_org_id,
        v_sale_id,
        v_pay_method,
        v_pay_amount,
        nullif(trim(coalesce(v_payment ->> 'reference_no', '')), '')
      );
    end loop;

    if v_tendered_minor < v_expected_total_minor then
      raise exception 'INSUFFICIENT_PAYMENT: tendered % is less than total %',
        v_tendered_minor, v_expected_total_minor;
    end if;
    v_change_minor := v_tendered_minor - v_expected_total_minor;
  else
    v_tendered_minor := v_expected_total_minor;
    v_cash_paid_minor := v_expected_total_minor;
    v_change_minor := 0;
  end if;

  if v_store_credit_used > 0 then
    if v_sale_customer_id is null then
      raise exception 'STORE_CREDIT_REQUIRES_CUSTOMER: store_credit payment requires customer_id';
    end if;
    if (v_cust.store_credit_minor + v_cust.credit_limit_minor) < v_store_credit_used then
      raise exception 'INSUFFICIENT_STORE_CREDIT: available credit % is less than %',
        (v_cust.store_credit_minor + v_cust.credit_limit_minor), v_store_credit_used;
    end if;
    v_next_credit := v_cust.store_credit_minor - v_store_credit_used;
    update public.customers
    set store_credit_minor = v_next_credit, updated_at = now()
    where id = v_sale_customer_id and org_id = p_org_id;

    insert into public.customer_credit_ledger (
      org_id, customer_id, entry_type, delta_minor, balance_after_minor,
      reference_sale_id, note, created_by, occurred_at
    ) values (
      p_org_id, v_sale_customer_id, 'sale_redeem', -v_store_credit_used, v_next_credit,
      v_sale_id, 'POS sale ' || v_receipt_no, p_user_id, p_occurred_at
    );
  end if;

  if v_sale_customer_id is not null then
    v_loyalty_earned := (greatest(0, v_expected_total_minor) / 100) * v_loyalty_earn_rate;
    v_next_points := v_cust.loyalty_points;

    if v_loyalty_redeemed > 0 then
      v_next_points := v_next_points - v_loyalty_redeemed;
      insert into public.customer_loyalty_ledger (
        org_id, customer_id, entry_type, delta_points, points_after,
        reference_sale_id, note, occurred_at
      ) values (
        p_org_id, v_sale_customer_id, 'sale_redeem', -v_loyalty_redeemed, v_next_points,
        v_sale_id, 'POS sale ' || v_receipt_no, p_occurred_at
      );
    end if;

    if v_loyalty_earned > 0 then
      v_next_points := v_next_points + v_loyalty_earned;
      insert into public.customer_loyalty_ledger (
        org_id, customer_id, entry_type, delta_points, points_after,
        reference_sale_id, note, occurred_at
      ) values (
        p_org_id, v_sale_customer_id, 'sale_earn', v_loyalty_earned, v_next_points,
        v_sale_id, 'POS sale ' || v_receipt_no, p_occurred_at
      );
    end if;

    if v_loyalty_redeemed > 0 or v_loyalty_earned > 0 then
      update public.customers
      set loyalty_points = v_next_points, updated_at = now()
      where id = v_sale_customer_id and org_id = p_org_id;
    end if;
  end if;

  update public.pos_sales
  set
    subtotal_minor = v_subtotal_minor,
    total_minor = v_expected_total_minor,
    tendered_minor = v_tendered_minor,
    change_minor = v_change_minor,
    loyalty_points_earned = v_loyalty_earned,
    loyalty_points_redeemed = v_loyalty_redeemed
  where id = v_sale_id and org_id = p_org_id;

  if v_shift_id is not null then
    if v_shift.status = 'open' then
      update public.pos_shifts
      set expected_cash_minor = expected_cash_minor + (v_cash_paid_minor - v_change_minor)
      where id = v_shift_id and org_id = p_org_id;
    end if;
  end if;
end;
$$;

revoke execute on function private.apply_commercial_pos_sale(uuid, uuid, text, uuid, timestamptz, jsonb, boolean, uuid) from public, anon, authenticated;

-- 6. Extend private.dispatch_pos_offline_event so pos_void refunds store_credit and reverses loyalty
create or replace function private.dispatch_pos_offline_event(
  p_org_id uuid,
  p_user_id uuid,
  p_device_id text,
  p_idem_key uuid,
  p_event_type text,
  p_occurred_at timestamptz,
  p_payload jsonb,
  p_customer_id uuid
)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_terminal public.pos_terminals%rowtype;
  v_shift public.pos_shifts%rowtype;
  v_sale public.pos_sales%rowtype;
  v_sale_line public.pos_sale_lines%rowtype;
  v_cust public.customers%rowtype;
  v_shift_id uuid;
  v_terminal_id uuid;
  v_float_minor bigint;
  v_movement_id uuid;
  v_move_type text;
  v_amount_minor bigint;
  v_counted_minor bigint;
  v_sale_id uuid;
  v_reason text;
  v_cash_net bigint := 0;
  v_sc_refund bigint := 0;
  v_next_credit bigint;
  v_next_points bigint;
  v_clawback bigint;
begin
  if p_event_type = 'pos_shift_open' then
    v_shift_id := coalesce(nullif(p_payload ->> 'shift_id', '')::uuid, gen_random_uuid());
    v_terminal_id := (p_payload ->> 'pos_terminal_id')::uuid;
    v_float_minor := coalesce(nullif(p_payload ->> 'opening_float_minor', '')::bigint, 0);

    if v_float_minor < 0 then
      raise exception 'INVALID_INPUT: opening_float_minor must be >= 0';
    end if;

    select * into v_terminal
    from public.pos_terminals
    where id = v_terminal_id and org_id = p_org_id and is_active = true;
    if not found then
      raise exception 'POS_NOT_FOUND: active POS terminal not found';
    end if;

    if not private.can_access_node(p_org_id, v_terminal.location_node_id)
       and not private.can_access_node(p_org_id, v_terminal.stock_node_id) then
      raise exception 'FORBIDDEN: terminal is outside caller scope';
    end if;

    if exists (
      select 1 from public.pos_shifts
      where org_id = p_org_id and pos_terminal_id = v_terminal_id and status = 'open'
    ) then
      raise exception 'SHIFT_ALREADY_OPEN: an open shift already exists on terminal %', v_terminal_id;
    end if;

    insert into public.pos_shifts (
      id, org_id, pos_terminal_id, cashier_user_id, status,
      opening_float_minor, expected_cash_minor, opened_at, notes
    ) values (
      v_shift_id,
      p_org_id,
      v_terminal_id,
      p_user_id,
      'open',
      v_float_minor,
      v_float_minor,
      p_occurred_at,
      coalesce(trim(p_payload ->> 'notes'), '')
    );
    return true;

  elsif p_event_type = 'pos_cash_movement' then
    v_movement_id := coalesce(nullif(p_payload ->> 'movement_id', '')::uuid, gen_random_uuid());
    v_shift_id := (p_payload ->> 'shift_id')::uuid;
    v_move_type := p_payload ->> 'movement_type';
    v_amount_minor := coalesce(nullif(p_payload ->> 'amount_minor', '')::bigint, 0);

    if v_amount_minor <= 0 then
      raise exception 'INVALID_INPUT: amount_minor must be > 0';
    end if;
    if v_move_type not in ('paid_in', 'paid_out', 'safe_drop') then
      raise exception 'INVALID_INPUT: unsupported movement_type %', v_move_type;
    end if;

    select * into v_shift
    from public.pos_shifts
    where id = v_shift_id and org_id = p_org_id and status = 'open'
    for update;
    if not found then
      raise exception 'SHIFT_NOT_FOUND: open POS shift % not found', v_shift_id;
    end if;

    select * into v_terminal from public.pos_terminals where id = v_shift.pos_terminal_id;
    if not private.can_access_node(p_org_id, v_terminal.location_node_id)
       and not private.can_access_node(p_org_id, v_terminal.stock_node_id) then
      raise exception 'FORBIDDEN: shift terminal is outside caller scope';
    end if;

    insert into public.pos_shift_cash_movements (
      id, org_id, shift_id, movement_type, amount_minor, reason, created_by, occurred_at
    ) values (
      v_movement_id,
      p_org_id,
      v_shift_id,
      v_move_type,
      v_amount_minor,
      coalesce(trim(p_payload ->> 'reason'), ''),
      p_user_id,
      p_occurred_at
    );

    update public.pos_shifts
    set expected_cash_minor = expected_cash_minor + case when v_move_type = 'paid_in' then v_amount_minor else -v_amount_minor end
    where id = v_shift_id and org_id = p_org_id;
    return true;

  elsif p_event_type = 'pos_shift_close' then
    v_shift_id := (p_payload ->> 'shift_id')::uuid;
    v_counted_minor := nullif(p_payload ->> 'counted_cash_minor', '')::bigint;
    if v_counted_minor is null or v_counted_minor < 0 then
      raise exception 'INVALID_INPUT: counted_cash_minor must be >= 0';
    end if;

    select * into v_shift
    from public.pos_shifts
    where id = v_shift_id and org_id = p_org_id and status = 'open'
    for update;
    if not found then
      raise exception 'SHIFT_NOT_FOUND: open POS shift % not found', v_shift_id;
    end if;

    select * into v_terminal from public.pos_terminals where id = v_shift.pos_terminal_id;
    if not private.can_access_node(p_org_id, v_terminal.location_node_id)
       and not private.can_access_node(p_org_id, v_terminal.stock_node_id) then
      raise exception 'FORBIDDEN: shift terminal is outside caller scope';
    end if;

    update public.pos_shifts
    set
      status = 'closed',
      counted_cash_minor = v_counted_minor,
      cash_variance_minor = v_counted_minor - expected_cash_minor,
      closed_at = p_occurred_at,
      notes = case
        when length(trim(coalesce(p_payload ->> 'notes', ''))) > 0 then trim(p_payload ->> 'notes')
        else notes
      end
    where id = v_shift_id and org_id = p_org_id;
    return true;

  elsif p_event_type = 'pos_void' then
    v_sale_id := (p_payload ->> 'sale_id')::uuid;
    v_reason := nullif(trim(coalesce(p_payload ->> 'reason', '')), '');

    if not private.has_org_role(p_org_id, array['owner', 'admin', 'warehouse_manager', 'location_manager']) then
      raise exception 'FORBIDDEN: insufficient permission to void POS sale';
    end if;

    select * into v_sale
    from public.pos_sales
    where id = v_sale_id and org_id = p_org_id
    for update;
    if not found then
      raise exception 'SALE_NOT_FOUND: POS sale % not found', v_sale_id;
    end if;

    if not private.can_access_node(p_org_id, v_sale.stock_node_id)
       and not private.can_access_node(p_org_id, v_sale.location_node_id) then
      raise exception 'FORBIDDEN: sale is outside caller scope';
    end if;

    if v_sale.status <> 'completed' then
      raise exception 'SALE_CANNOT_VOID: sale % has status %', v_sale_id, v_sale.status;
    end if;

    if exists (
      select 1 from public.pos_sale_lines
      where org_id = p_org_id and sale_id = v_sale_id and returned_base > 0
    ) then
      raise exception 'SALE_HAS_RETURNS: sale % already has returned items', v_sale_id;
    end if;

    for v_sale_line in
      select * from public.pos_sale_lines
      where org_id = p_org_id and sale_id = v_sale_id
      order by id
    loop
      perform private.post_double_entry_movement(
        p_org_id => p_org_id,
        p_from_node_id => p_customer_id,
        p_to_node_id => v_sale.stock_node_id,
        p_product_id => v_sale_line.product_id,
        p_qty_base => v_sale_line.qty_base,
        p_reason => 'pos_void',
        p_idempotency_key => p_idem_key,
        p_input_uom_id => v_sale_line.product_uom_id,
        p_input_qty => v_sale_line.input_qty,
        p_reference_type => 'pos_sale',
        p_reference_id => v_sale_id,
        p_created_by => p_user_id,
        p_device_id => p_device_id,
        p_occurred_at => p_occurred_at,
        p_note => v_reason
      );
    end loop;

    if v_sale.shift_id is not null then
      select * into v_shift
      from public.pos_shifts
      where id = v_sale.shift_id and org_id = p_org_id and status = 'open'
      for update;
      if found then
        if exists (
          select 1 from public.pos_sale_payments
          where org_id = p_org_id and sale_id = v_sale_id
        ) then
          select greatest(0, coalesce(sum(amount_minor) filter (where payment_method = 'cash'), 0) - coalesce(v_sale.change_minor, 0))
          into v_cash_net
          from public.pos_sale_payments
          where org_id = p_org_id and sale_id = v_sale_id;
        else
          v_cash_net := v_sale.total_minor;
        end if;
        if v_cash_net > 0 then
          update public.pos_shifts
          set expected_cash_minor = expected_cash_minor - v_cash_net
          where id = v_shift.id and org_id = p_org_id;
        end if;
      end if;
    end if;

    if v_sale.customer_id is not null then
      select coalesce(sum(amount_minor), 0) into v_sc_refund
      from public.pos_sale_payments
      where org_id = p_org_id and sale_id = v_sale_id and payment_method = 'store_credit';

      if v_sc_refund > 0 or coalesce(v_sale.loyalty_points_redeemed, 0) > 0 or coalesce(v_sale.loyalty_points_earned, 0) > 0 then
        select * into v_cust
        from public.customers
        where id = v_sale.customer_id and org_id = p_org_id
        for update;

        if found then
          if v_sc_refund > 0 then
            v_next_credit := v_cust.store_credit_minor + v_sc_refund;
            update public.customers
            set store_credit_minor = v_next_credit, updated_at = now()
            where id = v_cust.id and org_id = p_org_id;

            insert into public.customer_credit_ledger (
              org_id, customer_id, entry_type, delta_minor, balance_after_minor,
              reference_sale_id, note, created_by, occurred_at
            ) values (
              p_org_id, v_cust.id, 'return_refund', v_sc_refund, v_next_credit,
              v_sale_id, coalesce(v_reason, 'Void POS sale ' || v_sale.receipt_no), p_user_id, p_occurred_at
            );
          end if;

          v_next_points := v_cust.loyalty_points;
          if coalesce(v_sale.loyalty_points_redeemed, 0) > 0 then
            v_next_points := v_next_points + v_sale.loyalty_points_redeemed;
            insert into public.customer_loyalty_ledger (
              org_id, customer_id, entry_type, delta_points, points_after,
              reference_sale_id, note, occurred_at
            ) values (
              p_org_id, v_cust.id, 'adjustment', v_sale.loyalty_points_redeemed, v_next_points,
              v_sale_id, 'Restore redeemed points on void ' || v_sale.receipt_no, p_occurred_at
            );
          end if;

          if coalesce(v_sale.loyalty_points_earned, 0) > 0 then
            v_clawback := least(v_next_points, v_sale.loyalty_points_earned);
            if v_clawback > 0 then
              v_next_points := v_next_points - v_clawback;
              insert into public.customer_loyalty_ledger (
                org_id, customer_id, entry_type, delta_points, points_after,
                reference_sale_id, note, occurred_at
              ) values (
                p_org_id, v_cust.id, 'return_clawback', -v_clawback, v_next_points,
                v_sale_id, 'Clawback earned points on void ' || v_sale.receipt_no, p_occurred_at
              );
            end if;
          end if;

          if v_next_points <> v_cust.loyalty_points then
            update public.customers
            set loyalty_points = v_next_points, updated_at = now()
            where id = v_cust.id and org_id = p_org_id;
          end if;
        end if;
      end if;
    end if;

    update public.pos_sales
    set
      status = 'voided',
      void_reason = v_reason,
      voided_at = p_occurred_at,
      voided_by = p_user_id
    where id = v_sale_id and org_id = p_org_id;
    return true;
  end if;

  return false;
end;
$$;

revoke execute on function private.dispatch_pos_offline_event(uuid, uuid, text, uuid, text, timestamptz, jsonb, uuid) from public, anon, authenticated;

-- 7. Update sync_push_batch so pos_return handles store_credit refunds and loyalty clawback
create or replace function public.sync_push_batch(
  p_org_id uuid,
  p_device_id text,
  p_events jsonb
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := (select auth.uid());
  v_device_id text := nullif(trim(coalesce(p_device_id, '')), '');
  v_results jsonb := '[]'::jsonb;
  v_event jsonb;
  v_raw_key text;
  v_idem_key uuid;
  v_event_type text;
  v_occurred_at timestamptz;
  v_payload jsonb;
  v_existing record;
  v_line jsonb;
  v_line_id uuid;
  v_prod_id uuid;
  v_uom_id uuid;
  v_seen_products uuid[];
  v_expected_line_count int;
  v_qty_base bigint;
  v_can_override_price boolean;
  v_supplier_id uuid;
  v_customer_id uuid;
  v_transit_id uuid;
  v_quarantine_id uuid;
  v_adjustment_id uuid;
  v_from_node_id uuid;
  v_to_node_id uuid;
  v_target_node_id uuid;
  v_transfer record;
  v_transfer_id uuid;
  v_transfer_line record;
  v_has_variance boolean;
  v_received_base bigint;
  v_damaged_base bigint;
  v_shortage_base bigint;
  v_terminal record;
  v_orig_sale record;
  v_orig_sale_id uuid;
  v_remaining_base bigint;
  v_to_allocate bigint;
  v_take bigint;
  v_sale_line public.pos_sale_lines%rowtype;
  v_total_sold_base bigint;
  v_total_returned_base bigint;
  v_event_returned_base bigint;
  v_refund_method text;
  v_refund_minor bigint;
  v_orig_cash_net bigint;
  v_cash_refund_minor bigint;
  v_return_shift_id uuid;
  v_open_shift public.pos_shifts%rowtype;
  v_return_customer_id uuid;
  v_cust public.customers%rowtype;
  v_next_credit bigint;
  v_proportional_pts bigint;
  v_clawback_pts bigint;
  v_next_points bigint;
  v_adj_reason text;
  v_delta_base bigint;
  v_seq bigint;
  v_handled boolean;
begin
  if v_user_id is null or not private.is_org_member(p_org_id) then
    raise exception 'FORBIDDEN: caller is not a member of org %', p_org_id;
  end if;
  if v_device_id is null or char_length(v_device_id) > 128 then
    raise exception 'INVALID_DEVICE_ID: device_id must be 1 to 128 characters';
  end if;
  if jsonb_typeof(p_events) <> 'array' then
    raise exception 'INVALID_PAYLOAD: p_events must be a JSON array';
  end if;
  if jsonb_array_length(p_events) > 200 then
    raise exception 'BATCH_TOO_LARGE: max 200 events per batch';
  end if;

  perform pg_advisory_xact_lock_shared(hashtextextended('gx_sync_org:' || p_org_id::text, 0));

  v_can_override_price := private.has_org_role(
    p_org_id,
    array['owner', 'admin', 'warehouse_manager', 'location_manager']
  );

  v_supplier_id := private.get_system_node_id(p_org_id, 'supplier');
  v_customer_id := private.get_system_node_id(p_org_id, 'customer');
  v_transit_id := private.get_system_node_id(p_org_id, 'in_transit');
  v_quarantine_id := private.get_system_node_id(p_org_id, 'quarantine');
  v_adjustment_id := private.get_system_node_id(p_org_id, 'adjustment');

  for v_event in select * from jsonb_array_elements(p_events) loop
    v_raw_key := v_event ->> 'idempotency_key';

    begin
      if v_raw_key is null or trim(v_raw_key) = '' then
        raise exception 'INVALID_IDEMPOTENCY_KEY: idempotency_key is required';
      end if;

      v_idem_key := v_raw_key::uuid;
      v_event_type := v_event ->> 'event_type';
      v_occurred_at := coalesce((v_event ->> 'occurred_at')::timestamptz, now());
      v_payload := coalesce(v_event -> 'payload', '{}'::jsonb);

      perform pg_advisory_xact_lock(
        hashtextextended(p_org_id::text || ':' || v_idem_key::text, 0)
      );

      select result_status, result_payload into v_existing
      from public.processed_events
      where org_id = p_org_id and idempotency_key = v_idem_key;

      if found then
        v_results := v_results || jsonb_build_array(
          jsonb_build_object(
            'idempotency_key', v_idem_key,
            'status', 'duplicate',
            'result_payload', v_existing.result_payload
          )
        );
        continue;
      end if;

      v_handled := private.dispatch_warehouse_ops_event(
        p_org_id, v_user_id, v_device_id, v_idem_key, v_event_type,
        v_occurred_at, v_payload, v_supplier_id, v_quarantine_id, v_adjustment_id
      );

      if not v_handled then
        v_handled := private.dispatch_pos_offline_event(
          p_org_id, v_user_id, v_device_id, v_idem_key, v_event_type,
          v_occurred_at, v_payload, v_customer_id
        );
      end if;

      if v_handled then
        null;
      elsif v_event_type = 'receive_stock' then
        v_target_node_id := (v_payload ->> 'target_node_id')::uuid;
        if not private.has_org_role(p_org_id, array['owner', 'admin', 'warehouse_manager', 'location_manager'])
           or not private.can_access_node(p_org_id, v_target_node_id) then
          raise exception 'FORBIDDEN: insufficient permission to receive stock at target node';
        end if;
        if not private.is_physical_org_node(p_org_id, v_target_node_id) then
          raise exception 'INVALID_NODE: target_node_id must be an active physical node';
        end if;
        if jsonb_typeof(v_payload -> 'lines') <> 'array' or jsonb_array_length(v_payload -> 'lines') = 0 then
          raise exception 'INVALID_PAYLOAD: receive_stock requires at least one line';
        end if;
        if jsonb_array_length(v_payload -> 'lines') > 500 then
          raise exception 'LINES_TOO_LARGE: max 500 lines per event';
        end if;
        for v_line in
          select elem from jsonb_array_elements(v_payload -> 'lines') as elem
          order by coalesce(elem ->> 'product_id', '')
        loop
          v_prod_id := (v_line ->> 'product_id')::uuid;
          v_uom_id := nullif(v_line ->> 'input_uom_id', '')::uuid;
          v_qty_base := private.resolve_qty_base(
            p_org_id, v_prod_id, v_uom_id,
            nullif(v_line ->> 'input_qty', '')::bigint,
            nullif(v_line ->> 'qty_base', '')::bigint, true
          );
          perform private.post_double_entry_movement(
            p_org_id => p_org_id, p_from_node_id => v_supplier_id, p_to_node_id => v_target_node_id,
            p_product_id => v_prod_id, p_qty_base => v_qty_base, p_reason => 'receive',
            p_idempotency_key => v_idem_key, p_input_uom_id => v_uom_id,
            p_input_qty => nullif(v_line ->> 'input_qty', '')::bigint,
            p_reference_type => 'receive',
            p_reference_id => nullif(v_payload ->> 'reference_id', '')::uuid,
            p_created_by => v_user_id, p_device_id => v_device_id, p_occurred_at => v_occurred_at
          );
        end loop;

      elsif v_event_type = 'transfer_request' then
        v_from_node_id := (v_payload ->> 'from_node_id')::uuid;
        v_to_node_id := (v_payload ->> 'to_node_id')::uuid;
        if not private.has_org_role(p_org_id, array['owner', 'admin', 'warehouse_manager', 'location_manager'])
           or not private.can_access_node(p_org_id, v_to_node_id) then
          raise exception 'FORBIDDEN: insufficient permission to request transfer';
        end if;
        if not private.is_physical_org_node(p_org_id, v_from_node_id)
           or not private.is_physical_org_node(p_org_id, v_to_node_id) then
          raise exception 'INVALID_NODE: transfer nodes must be active physical nodes';
        end if;
        if jsonb_typeof(v_payload -> 'lines') <> 'array' or jsonb_array_length(v_payload -> 'lines') = 0 then
          raise exception 'INVALID_PAYLOAD: transfer_request requires at least one line';
        end if;
        if jsonb_array_length(v_payload -> 'lines') > 500 then
          raise exception 'LINES_TOO_LARGE: max 500 lines per event';
        end if;
        v_transfer_id := coalesce(nullif(v_payload ->> 'transfer_id', '')::uuid, gen_random_uuid());
        insert into public.stock_transfers (
          id, org_id, transfer_no, from_node_id, to_node_id, status, notes, requested_by
        ) values (
          v_transfer_id, p_org_id,
          coalesce(nullif(v_payload ->> 'transfer_no', ''), 'REQ-' || left(replace(v_transfer_id::text, '-', ''), 12)),
          v_from_node_id, v_to_node_id, 'requested', v_payload ->> 'notes', v_user_id
        );
        v_seen_products := array[]::uuid[];
        for v_line in
          select elem from jsonb_array_elements(v_payload -> 'lines') as elem
          order by coalesce(elem ->> 'product_id', '')
        loop
          v_prod_id := (v_line ->> 'product_id')::uuid;
          if v_prod_id = any(v_seen_products) then
            raise exception 'DUPLICATE_TRANSFER_LINE: duplicate product % in request', v_prod_id;
          end if;
          v_seen_products := array_append(v_seen_products, v_prod_id);
          v_uom_id := nullif(v_line ->> 'input_uom_id', '')::uuid;
          v_qty_base := private.resolve_qty_base(
            p_org_id, v_prod_id, v_uom_id,
            nullif(v_line ->> 'input_qty', '')::bigint,
            nullif(v_line ->> 'qty_base', '')::bigint, true
          );
          v_line_id := coalesce(nullif(v_line ->> 'line_id', '')::uuid, gen_random_uuid());
          insert into public.stock_transfer_lines (
            id, org_id, transfer_id, product_id, input_uom_id, requested_base, dispatched_base
          ) values (v_line_id, p_org_id, v_transfer_id, v_prod_id, v_uom_id, v_qty_base, 0);
        end loop;

      elsif v_event_type = 'transfer_cancel' then
        v_transfer_id := (v_payload ->> 'transfer_id')::uuid;
        select * into v_transfer from public.stock_transfers
        where id = v_transfer_id and org_id = p_org_id for update;
        if v_transfer is null then
          raise exception 'TRANSFER_NOT_FOUND: transfer % not found', v_transfer_id;
        end if;
        if not private.has_org_role(p_org_id, array['owner', 'admin', 'warehouse_manager', 'location_manager'])
           or (not private.can_access_node(p_org_id, v_transfer.from_node_id)
               and not private.can_access_node(p_org_id, v_transfer.to_node_id)) then
          raise exception 'FORBIDDEN: insufficient permission to cancel transfer';
        end if;
        if v_transfer.status not in ('draft', 'requested') then
          raise exception 'INVALID_TRANSFER_STATE: only draft or requested transfers can be cancelled';
        end if;
        update public.stock_transfers
        set status = 'cancelled', notes = coalesce(nullif(v_payload ->> 'reason', ''), notes)
        where id = v_transfer_id and org_id = p_org_id;

      elsif v_event_type = 'transfer_dispatch' then
        v_from_node_id := (v_payload ->> 'from_node_id')::uuid;
        v_to_node_id := (v_payload ->> 'to_node_id')::uuid;
        if not private.has_org_role(p_org_id, array['owner', 'admin', 'warehouse_manager', 'location_manager'])
           or not private.can_access_node(p_org_id, v_from_node_id) then
          raise exception 'FORBIDDEN: insufficient permission to dispatch transfer';
        end if;
        if not private.is_physical_org_node(p_org_id, v_from_node_id)
           or not private.is_physical_org_node(p_org_id, v_to_node_id) then
          raise exception 'INVALID_NODE: transfer nodes must be active physical nodes';
        end if;
        if jsonb_typeof(v_payload -> 'lines') <> 'array' or jsonb_array_length(v_payload -> 'lines') = 0 then
          raise exception 'INVALID_PAYLOAD: transfer_dispatch requires at least one line';
        end if;
        if jsonb_array_length(v_payload -> 'lines') > 500 then
          raise exception 'LINES_TOO_LARGE: max 500 lines per event';
        end if;
        v_transfer_id := coalesce(nullif(v_payload ->> 'transfer_id', '')::uuid, gen_random_uuid());
        select * into v_transfer from public.stock_transfers where id = v_transfer_id for update;
        if found then
          if v_transfer.org_id <> p_org_id or v_transfer.status not in ('draft', 'requested') then
            raise exception 'INVALID_TRANSFER_STATE: transfer % cannot be dispatched', v_transfer_id;
          end if;
          if v_transfer.from_node_id <> v_from_node_id or v_transfer.to_node_id <> v_to_node_id then
            raise exception 'TRANSFER_NODE_MISMATCH: dispatch nodes must match transfer %', v_transfer_id;
          end if;
          update public.stock_transfers
          set status = 'dispatched', dispatched_by = v_user_id, dispatched_at = v_occurred_at,
              notes = coalesce(v_payload ->> 'notes', notes)
          where id = v_transfer_id;
        else
          insert into public.stock_transfers (
            id, org_id, transfer_no, from_node_id, to_node_id, status, notes, dispatched_by, dispatched_at
          ) values (
            v_transfer_id, p_org_id,
            coalesce(nullif(v_payload ->> 'transfer_no', ''), 'TRF-' || left(replace(v_transfer_id::text, '-', ''), 12)),
            v_from_node_id, v_to_node_id, 'dispatched', v_payload ->> 'notes', v_user_id, v_occurred_at
          );
        end if;
        v_seen_products := array[]::uuid[];
        for v_line in
          select elem from jsonb_array_elements(v_payload -> 'lines') as elem
          order by coalesce(elem ->> 'product_id', '')
        loop
          v_prod_id := (v_line ->> 'product_id')::uuid;
          if v_prod_id = any(v_seen_products) then
            raise exception 'DUPLICATE_TRANSFER_LINE: duplicate product % in dispatch', v_prod_id;
          end if;
          v_seen_products := array_append(v_seen_products, v_prod_id);
          v_uom_id := nullif(v_line ->> 'input_uom_id', '')::uuid;
          v_qty_base := private.resolve_qty_base(
            p_org_id, v_prod_id, v_uom_id,
            nullif(v_line ->> 'input_qty', '')::bigint,
            nullif(v_line ->> 'qty_base', '')::bigint, true
          );
          v_line_id := coalesce(nullif(v_line ->> 'line_id', '')::uuid, gen_random_uuid());
          insert into public.stock_transfer_lines (
            id, org_id, transfer_id, product_id, input_uom_id, requested_base, dispatched_base
          ) values (
            v_line_id, p_org_id, v_transfer_id, v_prod_id, v_uom_id,
            coalesce(nullif(v_line ->> 'requested_base', '')::bigint, v_qty_base), v_qty_base
          )
          on conflict (transfer_id, product_id) do update
            set dispatched_base = excluded.dispatched_base,
                input_uom_id = coalesce(excluded.input_uom_id, public.stock_transfer_lines.input_uom_id);
          perform private.post_double_entry_movement(
            p_org_id => p_org_id, p_from_node_id => v_from_node_id, p_to_node_id => v_transit_id,
            p_product_id => v_prod_id, p_qty_base => v_qty_base, p_reason => 'transfer_dispatch',
            p_idempotency_key => v_idem_key, p_input_uom_id => v_uom_id,
            p_input_qty => nullif(v_line ->> 'input_qty', '')::bigint,
            p_reference_type => 'stock_transfer', p_reference_id => v_transfer_id,
            p_created_by => v_user_id, p_device_id => v_device_id, p_occurred_at => v_occurred_at,
            p_enforce_non_negative => true
          );
        end loop;

      elsif v_event_type = 'transfer_receive' then
        v_transfer_id := (v_payload ->> 'transfer_id')::uuid;
        select * into v_transfer from public.stock_transfers
        where id = v_transfer_id and org_id = p_org_id for update;
        if v_transfer is null then
          raise exception 'TRANSFER_NOT_FOUND: transfer % not found', v_transfer_id;
        end if;
        if v_transfer.status <> 'dispatched' then
          raise exception 'INVALID_TRANSFER_STATE: transfer % has status %', v_transfer_id, v_transfer.status;
        end if;
        if not private.has_org_role(p_org_id, array['owner', 'admin', 'warehouse_manager', 'location_manager'])
           or not private.can_access_node(p_org_id, v_transfer.to_node_id) then
          raise exception 'FORBIDDEN: insufficient permission to receive transfer';
        end if;
        if jsonb_typeof(v_payload -> 'lines') <> 'array' or jsonb_array_length(v_payload -> 'lines') = 0 then
          raise exception 'INVALID_PAYLOAD: transfer_receive requires at least one line';
        end if;
        if jsonb_array_length(v_payload -> 'lines') > 500 then
          raise exception 'LINES_TOO_LARGE: max 500 lines per event';
        end if;
        v_has_variance := false;
        v_seen_products := array[]::uuid[];
        for v_line in
          select elem from jsonb_array_elements(v_payload -> 'lines') as elem
          order by coalesce(elem ->> 'product_id', '')
        loop
          v_prod_id := (v_line ->> 'product_id')::uuid;
          if v_prod_id = any(v_seen_products) then
            raise exception 'DUPLICATE_TRANSFER_LINE: duplicate product % in receive payload', v_prod_id;
          end if;
          v_seen_products := array_append(v_seen_products, v_prod_id);
          select * into v_transfer_line from public.stock_transfer_lines
          where transfer_id = v_transfer_id and org_id = p_org_id and product_id = v_prod_id
          for update;
          if v_transfer_line is null then
            raise exception 'TRANSFER_LINE_NOT_FOUND: product % not on transfer %', v_prod_id, v_transfer_id;
          end if;
          v_received_base := coalesce((v_line ->> 'received_base')::bigint, 0);
          v_damaged_base := coalesce((v_line ->> 'damaged_base')::bigint, 0);
          if v_received_base < 0 or v_damaged_base < 0
             or (v_received_base + v_damaged_base) > v_transfer_line.dispatched_base then
            raise exception 'INVALID_RECEIVE_QTY: received (%) + damaged (%) exceeds dispatched (%)',
              v_received_base, v_damaged_base, v_transfer_line.dispatched_base;
          end if;
          v_shortage_base := v_transfer_line.dispatched_base - v_received_base - v_damaged_base;
          if v_received_base > 0 then
            perform private.post_double_entry_movement(
              p_org_id => p_org_id, p_from_node_id => v_transit_id, p_to_node_id => v_transfer.to_node_id,
              p_product_id => v_transfer_line.product_id, p_qty_base => v_received_base,
              p_reason => 'transfer_receive', p_idempotency_key => v_idem_key,
              p_reference_type => 'stock_transfer', p_reference_id => v_transfer_id,
              p_created_by => v_user_id, p_device_id => v_device_id, p_occurred_at => v_occurred_at
            );
          end if;
          if v_damaged_base > 0 then
            v_has_variance := true;
            perform private.post_double_entry_movement(
              p_org_id => p_org_id, p_from_node_id => v_transit_id, p_to_node_id => v_quarantine_id,
              p_product_id => v_transfer_line.product_id, p_qty_base => v_damaged_base,
              p_reason => 'transfer_damage', p_idempotency_key => v_idem_key,
              p_reference_type => 'stock_transfer', p_reference_id => v_transfer_id,
              p_created_by => v_user_id, p_device_id => v_device_id, p_occurred_at => v_occurred_at
            );
            insert into public.stock_discrepancies (
              org_id, node_id, product_id, discrepancy_type,
              expected_base, actual_base, variance_base, reference_type, reference_id
            ) values (
              p_org_id, v_transfer.to_node_id, v_transfer_line.product_id, 'transfer_damage',
              v_transfer_line.dispatched_base, v_received_base, -v_damaged_base, 'stock_transfer', v_transfer_id
            );
          end if;
          if v_shortage_base > 0 then
            v_has_variance := true;
            perform private.post_double_entry_movement(
              p_org_id => p_org_id, p_from_node_id => v_transit_id, p_to_node_id => v_adjustment_id,
              p_product_id => v_transfer_line.product_id, p_qty_base => v_shortage_base,
              p_reason => 'transfer_shortage', p_idempotency_key => v_idem_key,
              p_reference_type => 'stock_transfer', p_reference_id => v_transfer_id,
              p_created_by => v_user_id, p_device_id => v_device_id, p_occurred_at => v_occurred_at
            );
            insert into public.stock_discrepancies (
              org_id, node_id, product_id, discrepancy_type,
              expected_base, actual_base, variance_base, reference_type, reference_id
            ) values (
              p_org_id, v_transfer.to_node_id, v_transfer_line.product_id, 'transfer_shortage',
              v_transfer_line.dispatched_base, v_received_base, -v_shortage_base, 'stock_transfer', v_transfer_id
            );
          end if;
          update public.stock_transfer_lines
          set received_base = v_received_base, damaged_base = v_damaged_base
          where id = v_transfer_line.id;
        end loop;
        select count(*) into v_expected_line_count
        from public.stock_transfer_lines
        where transfer_id = v_transfer_id and org_id = p_org_id and dispatched_base > 0;
        if (
          select count(*) from public.stock_transfer_lines
          where transfer_id = v_transfer_id and org_id = p_org_id and dispatched_base > 0
            and product_id = any(v_seen_products)
        ) <> v_expected_line_count then
          raise exception 'INCOMPLETE_TRANSFER_RECEIVE: missing one or more dispatched lines on transfer %', v_transfer_id;
        end if;
        update public.stock_transfers
        set status = case when v_has_variance then 'partially_received' else 'received' end,
            received_by = v_user_id, received_at = v_occurred_at
        where id = v_transfer_id;

      elsif v_event_type = 'direct_transfer' then
        v_from_node_id := (v_payload ->> 'from_node_id')::uuid;
        v_to_node_id := (v_payload ->> 'to_node_id')::uuid;
        if not private.has_org_role(p_org_id, array['owner', 'admin', 'warehouse_manager', 'location_manager'])
           or not private.can_access_node(p_org_id, v_from_node_id)
           or not private.can_access_node(p_org_id, v_to_node_id) then
          raise exception 'FORBIDDEN: insufficient permission for direct transfer';
        end if;
        if not private.is_physical_org_node(p_org_id, v_from_node_id)
           or not private.is_physical_org_node(p_org_id, v_to_node_id) then
          raise exception 'INVALID_NODE: direct transfer nodes must be active physical nodes';
        end if;
        if jsonb_typeof(v_payload -> 'lines') <> 'array' or jsonb_array_length(v_payload -> 'lines') = 0 then
          raise exception 'INVALID_PAYLOAD: direct_transfer requires at least one line';
        end if;
        if jsonb_array_length(v_payload -> 'lines') > 500 then
          raise exception 'LINES_TOO_LARGE: max 500 lines per event';
        end if;
        for v_line in
          select elem from jsonb_array_elements(v_payload -> 'lines') as elem
          order by coalesce(elem ->> 'product_id', '')
        loop
          v_prod_id := (v_line ->> 'product_id')::uuid;
          v_uom_id := nullif(v_line ->> 'input_uom_id', '')::uuid;
          v_qty_base := private.resolve_qty_base(
            p_org_id, v_prod_id, v_uom_id,
            nullif(v_line ->> 'input_qty', '')::bigint,
            nullif(v_line ->> 'qty_base', '')::bigint, true
          );
          perform private.post_double_entry_movement(
            p_org_id => p_org_id, p_from_node_id => v_from_node_id, p_to_node_id => v_to_node_id,
            p_product_id => v_prod_id, p_qty_base => v_qty_base, p_reason => 'direct_transfer',
            p_idempotency_key => v_idem_key, p_input_uom_id => v_uom_id,
            p_input_qty => nullif(v_line ->> 'input_qty', '')::bigint,
            p_reference_type => 'direct_transfer',
            p_reference_id => nullif(v_payload ->> 'transfer_id', '')::uuid,
            p_created_by => v_user_id, p_device_id => v_device_id, p_occurred_at => v_occurred_at,
            p_enforce_non_negative => true
          );
        end loop;

      elsif v_event_type = 'pos_sale' then
        perform private.apply_commercial_pos_sale(
          p_org_id, v_user_id, v_device_id, v_idem_key, v_occurred_at,
          v_payload, v_can_override_price, v_customer_id
        );

      elsif v_event_type = 'pos_return' then
        if jsonb_typeof(v_payload -> 'lines') <> 'array' or jsonb_array_length(v_payload -> 'lines') = 0 then
          raise exception 'INVALID_PAYLOAD: pos_return requires at least one line';
        end if;
        if jsonb_array_length(v_payload -> 'lines') > 500 then
          raise exception 'LINES_TOO_LARGE: max 500 lines per event';
        end if;
        select * into v_terminal from public.pos_terminals
        where id = (v_payload ->> 'pos_terminal_id')::uuid and org_id = p_org_id;
        if v_terminal is null then
          raise exception 'POS_NOT_FOUND: POS terminal not found';
        end if;
        if not private.can_access_node(p_org_id, v_terminal.stock_node_id) then
          raise exception 'FORBIDDEN: user cannot post return at POS stock node';
        end if;

        v_refund_method := coalesce(nullif(trim(v_payload ->> 'refund_method'), ''), 'original');
        if v_refund_method not in ('cash', 'original', 'store_credit') then
          raise exception 'INVALID_INPUT: unsupported refund_method %', v_refund_method;
        end if;
        v_return_shift_id := nullif(v_payload ->> 'shift_id', '')::uuid;

        v_orig_sale_id := nullif(v_payload ->> 'original_sale_id', '')::uuid;
        if v_orig_sale_id is null then
          if not private.has_org_role(p_org_id, array['owner', 'admin', 'warehouse_manager', 'location_manager']) then
            raise exception 'FORBIDDEN: cashiers must link returns to an original sale';
          end if;
        else
          select * into v_orig_sale from public.pos_sales
          where id = v_orig_sale_id and org_id = p_org_id for update;
          if v_orig_sale is null then
            raise exception 'SALE_NOT_FOUND: original sale % not found', v_orig_sale_id;
          end if;
          if not private.can_access_node(p_org_id, v_orig_sale.stock_node_id)
             and not private.can_access_node(p_org_id, v_orig_sale.location_node_id) then
            raise exception 'FORBIDDEN: user cannot refund sale outside their scope';
          end if;
          if v_orig_sale.status not in ('completed', 'partially_refunded') then
            raise exception 'SALE_ALREADY_REFUNDED: sale % has status %', v_orig_sale_id, v_orig_sale.status;
          end if;
        end if;

        v_return_customer_id := coalesce(
          case when v_orig_sale_id is not null then v_orig_sale.customer_id else null end,
          nullif(v_payload ->> 'customer_id', '')::uuid
        );
        if v_refund_method = 'store_credit' and v_return_customer_id is null then
          raise exception 'STORE_CREDIT_REQUIRES_CUSTOMER: store_credit refund requires a customer';
        end if;

        v_event_returned_base := 0;
        for v_line in
          select elem from jsonb_array_elements(v_payload -> 'lines') as elem
          order by coalesce(elem ->> 'product_id', '')
        loop
          v_prod_id := (v_line ->> 'product_id')::uuid;
          v_uom_id := nullif(v_line ->> 'product_uom_id', '')::uuid;
          v_qty_base := private.resolve_qty_base(
            p_org_id, v_prod_id, v_uom_id,
            nullif(v_line ->> 'input_qty', '')::bigint,
            nullif(v_line ->> 'qty_base', '')::bigint, false
          );
          if not coalesce((v_line ->> 'is_damaged')::boolean, false)
             and not private.is_physical_org_node(p_org_id, v_terminal.stock_node_id) then
            raise exception 'INVALID_NODE: POS stock node must be active for sellable returns';
          end if;

          if v_orig_sale_id is not null then
            select coalesce(sum(qty_base - returned_base), 0) into v_remaining_base
            from public.pos_sale_lines
            where org_id = p_org_id and sale_id = v_orig_sale_id and product_id = v_prod_id;

            if v_qty_base > v_remaining_base then
              raise exception 'RETURN_EXCEEDS_SOLD: product % return exceeds remaining returnable qty (%)', v_prod_id, v_remaining_base;
            end if;

            v_to_allocate := v_qty_base;
            for v_sale_line in
              select * from public.pos_sale_lines
              where org_id = p_org_id
                and sale_id = v_orig_sale_id
                and product_id = v_prod_id
                and returned_base < qty_base
              order by id
              for update
            loop
              exit when v_to_allocate <= 0;
              v_take := least(v_to_allocate, v_sale_line.qty_base - v_sale_line.returned_base);
              update public.pos_sale_lines
              set returned_base = returned_base + v_take
              where id = v_sale_line.id and org_id = p_org_id;
              v_to_allocate := v_to_allocate - v_take;
            end loop;
          end if;

          v_event_returned_base := v_event_returned_base + v_qty_base;

          perform private.post_double_entry_movement(
            p_org_id => p_org_id, p_from_node_id => v_customer_id,
            p_to_node_id => case when coalesce((v_line ->> 'is_damaged')::boolean, false) then v_quarantine_id else v_terminal.stock_node_id end,
            p_product_id => v_prod_id, p_qty_base => v_qty_base, p_reason => 'pos_return',
            p_idempotency_key => v_idem_key, p_input_uom_id => v_uom_id,
            p_input_qty => nullif(v_line ->> 'input_qty', '')::bigint,
            p_reference_type => 'pos_sale', p_reference_id => v_orig_sale_id,
            p_created_by => v_user_id, p_device_id => v_device_id, p_occurred_at => v_occurred_at
          );
        end loop;

        if v_orig_sale_id is not null then
          select coalesce(sum(qty_base), 0), coalesce(sum(returned_base), 0)
          into v_total_sold_base, v_total_returned_base
          from public.pos_sale_lines
          where org_id = p_org_id and sale_id = v_orig_sale_id;

          update public.pos_sales
          set status = case
            when v_total_sold_base > 0 and v_total_returned_base >= v_total_sold_base then 'refunded'
            else 'partially_refunded'
          end
          where id = v_orig_sale_id and org_id = p_org_id;

          v_refund_minor := 0;
          if v_total_sold_base > 0 and v_event_returned_base > 0 then
            v_refund_minor := ((v_orig_sale.total_minor * v_event_returned_base) + (v_total_sold_base / 2)) / v_total_sold_base;
          end if;

          if v_refund_method in ('cash', 'original') and v_refund_minor > 0 then
            v_cash_refund_minor := 0;

            if v_refund_method = 'cash' then
              v_cash_refund_minor := v_refund_minor;
            else
              if exists (
                select 1 from public.pos_sale_payments
                where org_id = p_org_id and sale_id = v_orig_sale_id
              ) then
                select greatest(0, coalesce(sum(amount_minor) filter (where payment_method = 'cash'), 0) - coalesce(v_orig_sale.change_minor, 0))
                into v_orig_cash_net
                from public.pos_sale_payments
                where org_id = p_org_id and sale_id = v_orig_sale_id;
              else
                v_orig_cash_net := v_orig_sale.total_minor;
              end if;
              if v_orig_cash_net > 0 and v_orig_sale.total_minor > 0 then
                v_cash_refund_minor := least(
                  v_orig_cash_net,
                  ((v_refund_minor * v_orig_cash_net) + (v_orig_sale.total_minor / 2)) / v_orig_sale.total_minor
                );
              end if;
            end if;

            if v_cash_refund_minor > 0 then
              if coalesce(v_return_shift_id, v_orig_sale.shift_id) is not null then
                select * into v_open_shift
                from public.pos_shifts
                where id = coalesce(v_return_shift_id, v_orig_sale.shift_id)
                  and org_id = p_org_id
                  and status = 'open'
                for update;
              else
                select * into v_open_shift
                from public.pos_shifts
                where org_id = p_org_id
                  and pos_terminal_id = v_terminal.id
                  and status = 'open'
                for update;
              end if;

              if found then
                update public.pos_shifts
                set expected_cash_minor = expected_cash_minor - v_cash_refund_minor
                where id = v_open_shift.id and org_id = p_org_id;
              end if;
            end if;
          elsif v_refund_method = 'store_credit' and v_refund_minor > 0 and v_return_customer_id is not null then
            select * into v_cust
            from public.customers
            where id = v_return_customer_id and org_id = p_org_id
            for update;
            if not found then
              raise exception 'CUSTOMER_NOT_FOUND: customer % not found in org', v_return_customer_id;
            end if;
            v_next_credit := v_cust.store_credit_minor + v_refund_minor;
            update public.customers
            set store_credit_minor = v_next_credit, updated_at = now()
            where id = v_cust.id and org_id = p_org_id;

            insert into public.customer_credit_ledger (
              org_id, customer_id, entry_type, delta_minor, balance_after_minor,
              reference_sale_id, note, created_by, occurred_at
            ) values (
              p_org_id, v_cust.id, 'return_refund', v_refund_minor, v_next_credit,
              v_orig_sale_id, 'Return refund ' || v_orig_sale.receipt_no, v_user_id, v_occurred_at
            );
          end if;

          if v_orig_sale.customer_id is not null
             and coalesce(v_orig_sale.loyalty_points_earned, 0) > 0
             and v_total_sold_base > 0
             and v_event_returned_base > 0 then
            select * into v_cust
            from public.customers
            where id = v_orig_sale.customer_id and org_id = p_org_id
            for update;
            if found then
              v_proportional_pts := ((v_orig_sale.loyalty_points_earned * v_event_returned_base) + (v_total_sold_base / 2)) / v_total_sold_base;
              v_clawback_pts := least(v_cust.loyalty_points, v_proportional_pts);
              if v_clawback_pts > 0 then
                v_next_points := v_cust.loyalty_points - v_clawback_pts;
                update public.customers
                set loyalty_points = v_next_points, updated_at = now()
                where id = v_cust.id and org_id = p_org_id;

                insert into public.customer_loyalty_ledger (
                  org_id, customer_id, entry_type, delta_points, points_after,
                  reference_sale_id, note, occurred_at
                ) values (
                  p_org_id, v_cust.id, 'return_clawback', -v_clawback_pts, v_next_points,
                  v_orig_sale_id, 'Return clawback ' || v_orig_sale.receipt_no, v_occurred_at
                );
              end if;
            end if;
          end if;
        end if;

      elsif v_event_type = 'stock_adjustment' then
        v_target_node_id := (v_payload ->> 'target_node_id')::uuid;
        v_prod_id := (v_payload ->> 'product_id')::uuid;
        if not private.has_org_role(p_org_id, array['owner', 'admin', 'warehouse_manager', 'location_manager'])
           or not private.can_access_node(p_org_id, v_target_node_id) then
          raise exception 'FORBIDDEN: insufficient permission for stock adjustment';
        end if;
        if not private.is_physical_org_node(p_org_id, v_target_node_id) then
          raise exception 'INVALID_NODE: target_node_id must be an active physical node';
        end if;
        if not exists (select 1 from public.products where id = v_prod_id and org_id = p_org_id) then
          raise exception 'PRODUCT_NOT_FOUND: product % does not belong to org %', v_prod_id, p_org_id;
        end if;
        v_adj_reason := coalesce(nullif(v_payload ->> 'reason', ''), 'adjustment');
        if v_adj_reason not in ('adjustment', 'opening_balance') then
          raise exception 'INVALID_REASON: adjustment reason % is not allowed', v_adj_reason;
        end if;
        v_delta_base := (v_payload ->> 'delta_base')::bigint;
        if v_delta_base is null or v_delta_base = 0 or v_delta_base = -9223372036854775808 then
          raise exception 'INVALID_DELTA: delta_base must be a valid non-zero value';
        end if;
        if v_delta_base > 0 then
          perform private.post_double_entry_movement(
            p_org_id => p_org_id, p_from_node_id => v_adjustment_id, p_to_node_id => v_target_node_id,
            p_product_id => v_prod_id, p_qty_base => v_delta_base, p_reason => v_adj_reason,
            p_idempotency_key => v_idem_key, p_reference_type => 'adjustment',
            p_created_by => v_user_id, p_device_id => v_device_id, p_occurred_at => v_occurred_at,
            p_note => nullif(v_payload ->> 'note', '')
          );
        else
          perform private.post_double_entry_movement(
            p_org_id => p_org_id, p_from_node_id => v_target_node_id, p_to_node_id => v_adjustment_id,
            p_product_id => v_prod_id, p_qty_base => abs(v_delta_base), p_reason => v_adj_reason,
            p_idempotency_key => v_idem_key, p_reference_type => 'adjustment',
            p_created_by => v_user_id, p_device_id => v_device_id, p_occurred_at => v_occurred_at,
            p_record_negative_discrepancy => true, p_note => nullif(v_payload ->> 'note', '')
          );
        end if;

      else
        raise exception 'UNSUPPORTED_EVENT: unknown event_type %', v_event_type;
      end if;

      select last_value into v_seq from public.gx_sync_seq;
      insert into public.processed_events (
        org_id, idempotency_key, device_id, event_type, result_status, result_payload
      ) values (
        p_org_id, v_idem_key, v_device_id, v_event_type, 'applied',
        jsonb_build_object('server_sync_seq', v_seq)
      );

      v_results := v_results || jsonb_build_array(
        jsonb_build_object(
          'idempotency_key', v_idem_key,
          'status', 'applied',
          'server_sync_seq', v_seq
        )
      );

    exception when others then
      v_results := v_results || jsonb_build_array(
        jsonb_build_object(
          'idempotency_key', v_raw_key,
          'status', 'rejected',
          'error_code', sqlstate,
          'error_message', sqlerrm
        )
      );
    end;
  end loop;

  return v_results;
end;
$$;

revoke execute on function public.sync_push_batch(uuid, text, jsonb) from public, anon;
grant execute on function public.sync_push_batch(uuid, text, jsonb) to authenticated;

-- 8. Stream customers, credit/loyalty ledgers, tier prices, promotions, and composite tombstones in sync_pull_changes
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
  v_valuations jsonb;
  v_transfers jsonb;
  v_transfer_lines jsonb;
  v_discrepancies jsonb;
  v_reorder_policies jsonb;
  v_suppliers jsonb;
  v_purchase_orders jsonb;
  v_po_lines jsonb;
  v_lots jsonb;
  v_lot_balances jsonb;
  v_stocktakes jsonb;
  v_stocktake_lines jsonb;
  v_pos_shifts jsonb;
  v_pos_shift_cash_movements jsonb;
  v_pos_sales jsonb;
  v_customers jsonb;
  v_customer_credit_ledger jsonb;
  v_customer_loyalty_ledger jsonb;
  v_product_tier_prices jsonb;
  v_promotions jsonb;
  v_tombstones jsonb;
begin
  if v_user_id is null then
    raise exception 'FORBIDDEN: caller is not authenticated';
  end if;

  select role, scoped_node_id into v_member
  from public.org_members
  where org_id = p_org_id and user_id = v_user_id;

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
      from unnest(v_allowed_nodes) n where n = any(v_requested_nodes);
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
    select sync_seq from public.stock_valuations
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
    select sync_seq from public.node_reorder_policies
      where org_id = p_org_id and sync_seq > v_cursor
        and (v_filter_nodes is null or node_id = any(v_filter_nodes))
    union all
    select sync_seq from public.suppliers where org_id = p_org_id and sync_seq > v_cursor
    union all
    select sync_seq from public.purchase_orders
      where org_id = p_org_id and sync_seq > v_cursor
        and (v_filter_nodes is null or target_node_id = any(v_filter_nodes))
    union all
    select pol.sync_seq from public.purchase_order_lines pol
      join public.purchase_orders po on po.id = pol.po_id and po.org_id = pol.org_id
      where pol.org_id = p_org_id and pol.sync_seq > v_cursor
        and (v_filter_nodes is null or po.target_node_id = any(v_filter_nodes))
    union all
    select sync_seq from public.inventory_lots where org_id = p_org_id and sync_seq > v_cursor
    union all
    select sync_seq from public.lot_balances
      where org_id = p_org_id and sync_seq > v_cursor
        and (v_filter_nodes is null or node_id = any(v_filter_nodes))
    union all
    select sync_seq from public.stocktake_sessions
      where org_id = p_org_id and sync_seq > v_cursor
        and (v_filter_nodes is null or node_id = any(v_filter_nodes))
    union all
    select stl.sync_seq from public.stocktake_lines stl
      join public.stocktake_sessions st on st.id = stl.session_id and st.org_id = stl.org_id
      where stl.org_id = p_org_id and stl.sync_seq > v_cursor
        and (v_filter_nodes is null or st.node_id = any(v_filter_nodes))
    union all
    select sh.sync_seq from public.pos_shifts sh
      join public.pos_terminals t on t.id = sh.pos_terminal_id and t.org_id = sh.org_id
      where sh.org_id = p_org_id and sh.sync_seq > v_cursor
        and (v_filter_nodes is null or t.location_node_id = any(v_filter_nodes) or t.stock_node_id = any(v_filter_nodes))
    union all
    select m.sync_seq from public.pos_shift_cash_movements m
      join public.pos_shifts sh on sh.id = m.shift_id and sh.org_id = m.org_id
      join public.pos_terminals t on t.id = sh.pos_terminal_id and t.org_id = sh.org_id
      where m.org_id = p_org_id and m.sync_seq > v_cursor
        and (v_filter_nodes is null or t.location_node_id = any(v_filter_nodes) or t.stock_node_id = any(v_filter_nodes))
    union all
    select sync_seq from public.pos_sales
      where org_id = p_org_id and sync_seq > v_cursor
        and (v_filter_nodes is null or location_node_id = any(v_filter_nodes) or stock_node_id = any(v_filter_nodes))
    union all
    select sync_seq from public.customers where org_id = p_org_id and sync_seq > v_cursor
    union all
    select sync_seq from public.customer_credit_ledger where org_id = p_org_id and sync_seq > v_cursor
    union all
    select sync_seq from public.customer_loyalty_ledger where org_id = p_org_id and sync_seq > v_cursor
    union all
    select sync_seq from public.product_tier_prices where org_id = p_org_id and sync_seq > v_cursor
    union all
    select sync_seq from public.promotions where org_id = p_org_id and sync_seq > v_cursor
    union all
    select sync_seq from public.sync_tombstones where org_id = p_org_id and sync_seq > v_cursor
  ),
  bounded as (
    select sync_seq from all_seqs order by sync_seq asc limit v_limit + 1
  ),
  page_slice as (
    select sync_seq from bounded order by sync_seq asc limit v_limit
  )
  select (select count(*) from bounded), (select max(sync_seq) from page_slice)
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
        'stock_valuations', '[]'::jsonb,
        'stock_transfers', '[]'::jsonb,
        'stock_transfer_lines', '[]'::jsonb,
        'stock_discrepancies', '[]'::jsonb,
        'node_reorder_policies', '[]'::jsonb,
        'suppliers', '[]'::jsonb,
        'purchase_orders', '[]'::jsonb,
        'purchase_order_lines', '[]'::jsonb,
        'inventory_lots', '[]'::jsonb,
        'lot_balances', '[]'::jsonb,
        'stocktake_sessions', '[]'::jsonb,
        'stocktake_lines', '[]'::jsonb,
        'pos_shifts', '[]'::jsonb,
        'pos_shift_cash_movements', '[]'::jsonb,
        'pos_sales', '[]'::jsonb,
        'customers', '[]'::jsonb,
        'customer_credit_ledger', '[]'::jsonb,
        'customer_loyalty_ledger', '[]'::jsonb,
        'product_tier_prices', '[]'::jsonb,
        'promotions', '[]'::jsonb,
        'tombstones', '[]'::jsonb
      )
    );
  end if;

  v_has_more := v_total_found > v_limit;

  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_org_settings
  from public.org_settings t where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff;
  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_categories
  from public.product_categories t where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff;
  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_nodes
  from public.stock_nodes t where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff;
  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_terminals
  from public.pos_terminals t where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff
    and (v_filter_nodes is null or t.location_node_id = any(v_filter_nodes) or t.stock_node_id = any(v_filter_nodes));
  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_products
  from public.products t where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff;
  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_uoms
  from public.product_uoms t where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff;
  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_barcodes
  from public.product_barcodes t where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff;
  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_balances
  from public.stock_balances t where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff
    and (v_filter_nodes is null or t.node_id = any(v_filter_nodes));
  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_valuations
  from public.stock_valuations t where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff
    and (v_filter_nodes is null or t.node_id = any(v_filter_nodes));
  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_transfers
  from public.stock_transfers t where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff
    and (v_filter_nodes is null or t.from_node_id = any(v_filter_nodes) or t.to_node_id = any(v_filter_nodes));
  select coalesce(jsonb_agg(to_jsonb(tl) order by tl.sync_seq), '[]'::jsonb) into v_transfer_lines
  from public.stock_transfer_lines tl
  join public.stock_transfers t on t.id = tl.transfer_id and t.org_id = tl.org_id
  where tl.org_id = p_org_id and tl.sync_seq > v_cursor and tl.sync_seq <= v_cutoff
    and (v_filter_nodes is null or t.from_node_id = any(v_filter_nodes) or t.to_node_id = any(v_filter_nodes));
  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_discrepancies
  from public.stock_discrepancies t where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff
    and (v_filter_nodes is null or t.node_id = any(v_filter_nodes));
  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_reorder_policies
  from public.node_reorder_policies t where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff
    and (v_filter_nodes is null or t.node_id = any(v_filter_nodes));
  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_suppliers
  from public.suppliers t where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff;
  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_purchase_orders
  from public.purchase_orders t where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff
    and (v_filter_nodes is null or t.target_node_id = any(v_filter_nodes));
  select coalesce(jsonb_agg(to_jsonb(pol) order by pol.sync_seq), '[]'::jsonb) into v_po_lines
  from public.purchase_order_lines pol
  join public.purchase_orders po on po.id = pol.po_id and po.org_id = pol.org_id
  where pol.org_id = p_org_id and pol.sync_seq > v_cursor and pol.sync_seq <= v_cutoff
    and (v_filter_nodes is null or po.target_node_id = any(v_filter_nodes));
  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_lots
  from public.inventory_lots t where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff;
  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_lot_balances
  from public.lot_balances t where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff
    and (v_filter_nodes is null or t.node_id = any(v_filter_nodes));
  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_stocktakes
  from public.stocktake_sessions t where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff
    and (v_filter_nodes is null or t.node_id = any(v_filter_nodes));
  select coalesce(jsonb_agg(to_jsonb(stl) order by stl.sync_seq), '[]'::jsonb) into v_stocktake_lines
  from public.stocktake_lines stl
  join public.stocktake_sessions st on st.id = stl.session_id and st.org_id = stl.org_id
  where stl.org_id = p_org_id and stl.sync_seq > v_cursor and stl.sync_seq <= v_cutoff
    and (v_filter_nodes is null or st.node_id = any(v_filter_nodes));
  select coalesce(jsonb_agg(to_jsonb(sh) order by sh.sync_seq), '[]'::jsonb) into v_pos_shifts
  from public.pos_shifts sh
  join public.pos_terminals t on t.id = sh.pos_terminal_id and t.org_id = sh.org_id
  where sh.org_id = p_org_id and sh.sync_seq > v_cursor and sh.sync_seq <= v_cutoff
    and (v_filter_nodes is null or t.location_node_id = any(v_filter_nodes) or t.stock_node_id = any(v_filter_nodes));
  select coalesce(jsonb_agg(to_jsonb(m) order by m.sync_seq), '[]'::jsonb) into v_pos_shift_cash_movements
  from public.pos_shift_cash_movements m
  join public.pos_shifts sh on sh.id = m.shift_id and sh.org_id = m.org_id
  join public.pos_terminals t on t.id = sh.pos_terminal_id and t.org_id = sh.org_id
  where m.org_id = p_org_id and m.sync_seq > v_cursor and m.sync_seq <= v_cutoff
    and (v_filter_nodes is null or t.location_node_id = any(v_filter_nodes) or t.stock_node_id = any(v_filter_nodes));
  select coalesce(jsonb_agg((to_jsonb(s) || jsonb_build_object(
    'lines', coalesce((
      select jsonb_agg(to_jsonb(sl) order by sl.id)
      from public.pos_sale_lines sl
      where sl.sale_id = s.id and sl.org_id = p_org_id
    ), '[]'::jsonb),
    'payments', coalesce((
      select jsonb_agg(to_jsonb(sp) order by sp.created_at, sp.id)
      from public.pos_sale_payments sp
      where sp.sale_id = s.id and sp.org_id = p_org_id
    ), '[]'::jsonb)
  )) order by s.sync_seq), '[]'::jsonb) into v_pos_sales
  from public.pos_sales s
  where s.org_id = p_org_id and s.sync_seq > v_cursor and s.sync_seq <= v_cutoff
    and (v_filter_nodes is null or s.location_node_id = any(v_filter_nodes) or s.stock_node_id = any(v_filter_nodes));
  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_customers
  from public.customers t where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff;
  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_customer_credit_ledger
  from public.customer_credit_ledger t where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff;
  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_customer_loyalty_ledger
  from public.customer_loyalty_ledger t where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff;
  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_product_tier_prices
  from public.product_tier_prices t where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff;
  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_promotions
  from public.promotions t where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff;
  select coalesce(jsonb_agg(jsonb_build_object(
    'id', t.id,
    'org_id', t.org_id,
    'table_name', t.table_name,
    'record_id', coalesce(t.record_key, t.record_id::text),
    'deleted_at', t.deleted_at,
    'sync_seq', t.sync_seq
  ) order by t.sync_seq), '[]'::jsonb) into v_tombstones
  from public.sync_tombstones t where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff;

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
      'stock_valuations', v_valuations,
      'stock_transfers', v_transfers,
      'stock_transfer_lines', v_transfer_lines,
      'stock_discrepancies', v_discrepancies,
      'node_reorder_policies', v_reorder_policies,
      'suppliers', v_suppliers,
      'purchase_orders', v_purchase_orders,
      'purchase_order_lines', v_po_lines,
      'inventory_lots', v_lots,
      'lot_balances', v_lot_balances,
      'stocktake_sessions', v_stocktakes,
      'stocktake_lines', v_stocktake_lines,
      'pos_shifts', v_pos_shifts,
      'pos_shift_cash_movements', v_pos_shift_cash_movements,
      'pos_sales', v_pos_sales,
      'customers', v_customers,
      'customer_credit_ledger', v_customer_credit_ledger,
      'customer_loyalty_ledger', v_customer_loyalty_ledger,
      'product_tier_prices', v_product_tier_prices,
      'promotions', v_promotions,
      'tombstones', v_tombstones
    )
  );
end;
$$;

revoke execute on function public.sync_pull_changes(uuid, bigint, uuid, int) from public, anon;
grant execute on function public.sync_pull_changes(uuid, bigint, uuid, int) to authenticated;
