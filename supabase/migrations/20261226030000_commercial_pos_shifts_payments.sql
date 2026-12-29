-- Gene - Dec, 25, 2026: Milestone 4 commercial POS shifts, cash drawer movements, split tender payments, tax/discount math, and COGS snapshot

-- 1. Exact integer basis-point tax helper matching Dart TaxMath.computeTaxMinor
create or replace function private.compute_tax_minor(
  p_amount_minor bigint,
  p_tax_rate_bps integer,
  p_inclusive boolean
)
returns bigint
language plpgsql
immutable
set search_path = ''
as $$
declare
  v_bps bigint := greatest(0, least(coalesce(p_tax_rate_bps, 0), 10000));
  v_denom bigint;
  v_net bigint;
begin
  if coalesce(p_amount_minor, 0) <= 0 or v_bps <= 0 then
    return 0;
  end if;

  if coalesce(p_inclusive, false) then
    v_denom := 10000 + v_bps;
    v_net := ((p_amount_minor * 10000) + (v_denom / 2)) / v_denom;
    return p_amount_minor - v_net;
  end if;

  return ((p_amount_minor * v_bps) + 5000) / 10000;
end;
$$;

revoke execute on function private.compute_tax_minor(bigint, integer, boolean) from public, anon, authenticated;

-- 2. Cashier shifts & cash drawer movements
create table if not exists public.pos_shifts (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id) on delete cascade,
  pos_terminal_id uuid not null references public.pos_terminals(id) on delete restrict,
  cashier_user_id uuid null references auth.users(id) on delete set null,
  status text not null default 'open' check (status in ('open', 'closed')),
  opening_float_minor bigint not null default 0 check (opening_float_minor >= 0),
  expected_cash_minor bigint not null default 0,
  counted_cash_minor bigint null check (counted_cash_minor is null or counted_cash_minor >= 0),
  cash_variance_minor bigint null,
  opened_at timestamptz not null default now(),
  closed_at timestamptz null,
  notes text not null default '',
  sync_seq bigint not null default 0
);

create index if not exists pos_shifts_org_terminal_idx
  on public.pos_shifts (org_id, pos_terminal_id, status, opened_at desc);

create unique index if not exists pos_shifts_one_open_per_terminal_uq
  on public.pos_shifts (org_id, pos_terminal_id)
  where status = 'open';

alter table public.pos_shifts enable row level security;

revoke all on public.pos_shifts from public, anon, authenticated;
grant select on public.pos_shifts to authenticated;

drop policy if exists pos_shifts_select on public.pos_shifts;
create policy pos_shifts_select on public.pos_shifts
  for select to authenticated
  using (
    exists (
      select 1
      from public.pos_terminals t
      where t.id = pos_terminal_id
        and t.org_id = org_id
        and (
          (select private.can_access_node(org_id, t.location_node_id))
          or (select private.can_access_node(org_id, t.stock_node_id))
        )
    )
  );

drop trigger if exists pos_shifts_sync_seq_trg on public.pos_shifts;
create trigger pos_shifts_sync_seq_trg
  before insert or update on public.pos_shifts
  for each row execute function public.bump_sync_seq();

create table if not exists public.pos_shift_cash_movements (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id) on delete cascade,
  shift_id uuid not null references public.pos_shifts(id) on delete cascade,
  movement_type text not null check (movement_type in ('paid_in', 'paid_out', 'safe_drop')),
  amount_minor bigint not null check (amount_minor > 0),
  reason text not null default '',
  created_by uuid null references auth.users(id) on delete set null,
  occurred_at timestamptz not null default now(),
  sync_seq bigint not null default 0
);

create index if not exists pos_shift_cash_movements_shift_idx
  on public.pos_shift_cash_movements (org_id, shift_id, occurred_at desc);

alter table public.pos_shift_cash_movements enable row level security;

revoke all on public.pos_shift_cash_movements from public, anon, authenticated;
grant select on public.pos_shift_cash_movements to authenticated;

drop policy if exists pos_shift_cash_movements_select on public.pos_shift_cash_movements;
create policy pos_shift_cash_movements_select on public.pos_shift_cash_movements
  for select to authenticated
  using ((select private.is_org_member(org_id)));

drop trigger if exists pos_shift_cash_movements_sync_seq_trg on public.pos_shift_cash_movements;
create trigger pos_shift_cash_movements_sync_seq_trg
  before insert or update on public.pos_shift_cash_movements
  for each row execute function public.bump_sync_seq();

-- 3. Extend org_settings, pos_sales, and pos_sale_lines and add pos_sale_payments for split tender
alter table public.org_settings
  add column if not exists max_cashier_discount_bps integer not null default 1000
    check (max_cashier_discount_bps between 0 and 10000);

alter table public.pos_sales
  add column if not exists shift_id uuid null references public.pos_shifts(id) on delete set null,
  add column if not exists subtotal_minor bigint not null default 0,
  add column if not exists discount_minor bigint not null default 0,
  add column if not exists tax_minor bigint not null default 0,
  add column if not exists tax_inclusive boolean not null default false,
  add column if not exists tendered_minor bigint not null default 0,
  add column if not exists change_minor bigint not null default 0,
  add column if not exists customer_name text null,
  add column if not exists notes text null,
  add column if not exists discount_reason text null;

alter table public.pos_sale_lines
  add column if not exists discount_minor bigint not null default 0,
  add column if not exists tax_minor bigint not null default 0,
  add column if not exists unit_cost_minor bigint not null default 0;

create table if not exists public.pos_sale_payments (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id) on delete cascade,
  sale_id uuid not null references public.pos_sales(id) on delete cascade,
  payment_method text not null check (payment_method in ('cash','card','ewallet','bank_transfer','store_credit')),
  amount_minor bigint not null check (amount_minor > 0),
  reference_no text null,
  created_at timestamptz not null default now(),
  sync_seq bigint not null default 0
);

create index if not exists pos_sale_payments_sale_idx
  on public.pos_sale_payments (org_id, sale_id);

alter table public.pos_sale_payments enable row level security;

revoke all on public.pos_sale_payments from public, anon, authenticated;
grant select on public.pos_sale_payments to authenticated;

drop policy if exists pos_sale_payments_select on public.pos_sale_payments;
create policy pos_sale_payments_select on public.pos_sale_payments
  for select to authenticated
  using ((select private.is_org_member(org_id)));

drop trigger if exists pos_sale_payments_sync_seq_trg on public.pos_sale_payments;
create trigger pos_sale_payments_sync_seq_trg
  before insert or update on public.pos_sale_payments
  for each row execute function public.bump_sync_seq();

-- 4. Shift management RPCs + enriched list_pos_sales returning payments
create or replace function public.open_pos_shift(
  p_org_id uuid,
  p_pos_terminal_id uuid,
  p_opening_float_minor bigint default 0,
  p_notes text default ''
)
returns jsonb
language plpgsql
security definer
volatile
set search_path = ''
as $$
declare
  v_user_id uuid := (select auth.uid());
  v_term public.pos_terminals%rowtype;
  v_row public.pos_shifts%rowtype;
begin
  if v_user_id is null then
    raise exception 'FORBIDDEN: caller is not authenticated';
  end if;

  if coalesce(p_opening_float_minor, 0) < 0 then
    raise exception 'INVALID_INPUT: opening_float_minor must be >= 0';
  end if;

  select * into v_term
  from public.pos_terminals
  where id = p_pos_terminal_id and org_id = p_org_id and is_active = true;

  if not found then
    raise exception 'NOT_FOUND: active POS terminal not found';
  end if;

  if not (select private.can_access_node(p_org_id, v_term.location_node_id))
     and not (select private.can_access_node(p_org_id, v_term.stock_node_id)) then
    raise exception 'FORBIDDEN: terminal is outside caller scope';
  end if;

  insert into public.pos_shifts (
    org_id,
    pos_terminal_id,
    cashier_user_id,
    status,
    opening_float_minor,
    expected_cash_minor,
    notes
  ) values (
    p_org_id,
    p_pos_terminal_id,
    v_user_id,
    'open',
    coalesce(p_opening_float_minor, 0),
    coalesce(p_opening_float_minor, 0),
    coalesce(trim(p_notes), '')
  )
  returning * into v_row;

  return to_jsonb(v_row) || jsonb_build_object('cash_movements', '[]'::jsonb);
end;
$$;

create or replace function public.record_pos_cash_movement(
  p_org_id uuid,
  p_shift_id uuid,
  p_movement_type text,
  p_amount_minor bigint,
  p_reason text default ''
)
returns jsonb
language plpgsql
security definer
volatile
set search_path = ''
as $$
declare
  v_user_id uuid := (select auth.uid());
  v_shift public.pos_shifts%rowtype;
  v_term public.pos_terminals%rowtype;
  v_delta bigint;
  v_row public.pos_shift_cash_movements%rowtype;
begin
  if v_user_id is null then
    raise exception 'FORBIDDEN: caller is not authenticated';
  end if;

  if coalesce(p_amount_minor, 0) <= 0 then
    raise exception 'INVALID_INPUT: amount_minor must be > 0';
  end if;

  if p_movement_type not in ('paid_in', 'paid_out', 'safe_drop') then
    raise exception 'INVALID_INPUT: unsupported movement_type %', p_movement_type;
  end if;

  select * into v_shift
  from public.pos_shifts
  where id = p_shift_id and org_id = p_org_id and status = 'open'
  for update;

  if not found then
    raise exception 'NOT_FOUND: open POS shift not found';
  end if;

  select * into v_term from public.pos_terminals where id = v_shift.pos_terminal_id;
  if not (select private.can_access_node(p_org_id, v_term.location_node_id))
     and not (select private.can_access_node(p_org_id, v_term.stock_node_id)) then
    raise exception 'FORBIDDEN: shift terminal is outside caller scope';
  end if;

  insert into public.pos_shift_cash_movements (
    org_id, shift_id, movement_type, amount_minor, reason, created_by
  ) values (
    p_org_id, p_shift_id, p_movement_type, p_amount_minor, coalesce(trim(p_reason), ''), v_user_id
  ) returning * into v_row;

  v_delta := case when p_movement_type = 'paid_in' then p_amount_minor else -p_amount_minor end;
  update public.pos_shifts
  set expected_cash_minor = expected_cash_minor + v_delta
  where id = p_shift_id;

  return to_jsonb(v_row);
end;
$$;

create or replace function public.close_pos_shift(
  p_org_id uuid,
  p_shift_id uuid,
  p_counted_cash_minor bigint,
  p_notes text default ''
)
returns jsonb
language plpgsql
security definer
volatile
set search_path = ''
as $$
declare
  v_user_id uuid := (select auth.uid());
  v_shift public.pos_shifts%rowtype;
  v_term public.pos_terminals%rowtype;
  v_cash_sales bigint := 0;
  v_cash_moves bigint := 0;
  v_expected bigint;
  v_moves jsonb;
begin
  if v_user_id is null then
    raise exception 'FORBIDDEN: caller is not authenticated';
  end if;

  if coalesce(p_counted_cash_minor, -1) < 0 then
    raise exception 'INVALID_INPUT: counted_cash_minor must be >= 0';
  end if;

  select * into v_shift
  from public.pos_shifts
  where id = p_shift_id and org_id = p_org_id and status = 'open'
  for update;

  if not found then
    raise exception 'NOT_FOUND: open POS shift not found';
  end if;

  select * into v_term from public.pos_terminals where id = v_shift.pos_terminal_id;
  if not (select private.can_access_node(p_org_id, v_term.location_node_id))
     and not (select private.can_access_node(p_org_id, v_term.stock_node_id)) then
    raise exception 'FORBIDDEN: shift terminal is outside caller scope';
  end if;

  select coalesce(sum(
    case
      when exists (select 1 from public.pos_sale_payments p where p.sale_id = s.id) then
        coalesce((select sum(p.amount_minor) from public.pos_sale_payments p where p.sale_id = s.id and p.payment_method = 'cash'), 0) - s.change_minor
      else s.total_minor
    end
  ), 0) into v_cash_sales
  from public.pos_sales s
  where s.org_id = p_org_id
    and s.shift_id = p_shift_id
    and s.status = 'completed';

  select coalesce(sum(
    case when m.movement_type = 'paid_in' then m.amount_minor else -m.amount_minor end
  ), 0) into v_cash_moves
  from public.pos_shift_cash_movements m
  where m.org_id = p_org_id and m.shift_id = p_shift_id;

  v_expected := v_shift.opening_float_minor + v_cash_sales + v_cash_moves;

  update public.pos_shifts
  set
    status = 'closed',
    expected_cash_minor = v_expected,
    counted_cash_minor = p_counted_cash_minor,
    cash_variance_minor = p_counted_cash_minor - v_expected,
    closed_at = now(),
    notes = case when length(trim(coalesce(p_notes, ''))) > 0 then trim(p_notes) else notes end
  where id = p_shift_id
  returning * into v_shift;

  select coalesce(jsonb_agg(to_jsonb(m) order by m.occurred_at asc), '[]'::jsonb) into v_moves
  from public.pos_shift_cash_movements m
  where m.org_id = p_org_id and m.shift_id = p_shift_id;

  return to_jsonb(v_shift) || jsonb_build_object('cash_movements', v_moves);
end;
$$;

create or replace function public.list_pos_shifts(
  p_org_id uuid,
  p_terminal_id uuid default null,
  p_limit int default 30
)
returns jsonb
language plpgsql
security definer
stable
set search_path = ''
as $$
declare
  v_user_id uuid := (select auth.uid());
  v_member record;
  v_allowed_nodes uuid[] := null;
  v_limit int := greatest(1, least(coalesce(p_limit, 30), 100));
  v_rows jsonb;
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

  if v_member.role not in ('owner', 'admin', 'warehouse_manager') then
    if v_member.scoped_node_id is null then
      v_allowed_nodes := array[]::uuid[];
    else
      v_allowed_nodes := private.allowed_node_subtree(p_org_id, v_member.scoped_node_id);
    end if;
  end if;

  select coalesce(jsonb_agg(to_jsonb(r)), '[]'::jsonb) into v_rows
  from (
    select
      sh.*,
      coalesce((
        select jsonb_agg(to_jsonb(m) order by m.occurred_at asc)
        from public.pos_shift_cash_movements m
        where m.shift_id = sh.id and m.org_id = p_org_id
      ), '[]'::jsonb) as cash_movements
    from public.pos_shifts sh
    join public.pos_terminals t on t.id = sh.pos_terminal_id and t.org_id = sh.org_id
    where sh.org_id = p_org_id
      and (p_terminal_id is null or sh.pos_terminal_id = p_terminal_id)
      and (v_allowed_nodes is null
           or t.location_node_id = any(v_allowed_nodes)
           or t.stock_node_id = any(v_allowed_nodes))
    order by sh.opened_at desc
    limit v_limit
  ) r;

  return v_rows;
end;
$$;

-- Enrich list_pos_sales to include split-tender payment records alongside lines
create or replace function public.list_pos_sales(
  p_org_id uuid,
  p_terminal_id uuid default null,
  p_limit int default 50
)
returns jsonb
language plpgsql
security definer
stable
set search_path = ''
as $$
declare
  v_user_id uuid := (select auth.uid());
  v_member record;
  v_allowed_nodes uuid[] := null;
  v_limit int := greatest(1, least(coalesce(p_limit, 50), 200));
  v_rows jsonb;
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

  if v_member.role not in ('owner', 'admin', 'warehouse_manager') then
    if v_member.scoped_node_id is null then
      v_allowed_nodes := array[]::uuid[];
    else
      v_allowed_nodes := private.allowed_node_subtree(p_org_id, v_member.scoped_node_id);
    end if;
  end if;

  select coalesce(jsonb_agg(to_jsonb(r)), '[]'::jsonb) into v_rows
  from (
    select
      s.*,
      coalesce((
        select jsonb_agg(to_jsonb(sl) order by sl.id)
        from public.pos_sale_lines sl
        where sl.sale_id = s.id and sl.org_id = p_org_id
      ), '[]'::jsonb) as lines,
      coalesce((
        select jsonb_agg(to_jsonb(sp) order by sp.created_at, sp.id)
        from public.pos_sale_payments sp
        where sp.sale_id = s.id and sp.org_id = p_org_id
      ), '[]'::jsonb) as payments
    from public.pos_sales s
    where s.org_id = p_org_id
      and (p_terminal_id is null or s.pos_terminal_id = p_terminal_id)
      and (v_allowed_nodes is null
           or s.location_node_id = any(v_allowed_nodes)
           or s.stock_node_id = any(v_allowed_nodes))
    order by s.sold_at desc, s.sync_seq desc
    limit v_limit
  ) r;

  return v_rows;
end;
$$;

-- 5. Commercial POS sale handler helper & updated sync_push_batch hook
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
  v_shift_id uuid;
  -- Gene - Dec, 29, 2026: use rowtype so v_shift.status is null instead of unassigned when shift_id is omitted
  -- v_shift record;
  v_shift public.pos_shifts%rowtype;
  v_line jsonb;
  v_prod_id uuid;
  v_uom_id uuid;
  v_qty_base bigint;
  v_input_qty bigint;
  v_catalog_price_minor bigint;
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
  v_change_minor bigint := 0;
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

  select coalesce(max_cashier_discount_bps, 1000) into v_max_cashier_discount_bps
  from public.org_settings
  where org_id = p_org_id;

  v_sale_id := coalesce(nullif(p_payload ->> 'sale_id', '')::uuid, gen_random_uuid());
  v_discount_minor := greatest(0, coalesce(nullif(p_payload ->> 'discount_minor', '')::bigint, 0));
  v_tax_minor := greatest(0, coalesce(nullif(p_payload ->> 'tax_minor', '')::bigint, 0));
  v_tax_inclusive := coalesce((p_payload ->> 'tax_inclusive')::boolean, false);
  v_declared_total_minor := nullif(p_payload ->> 'total_minor', '')::bigint;

  insert into public.pos_sales (
    id, org_id, pos_terminal_id, location_node_id, stock_node_id,
    shift_id, receipt_no, subtotal_minor, discount_minor, tax_minor, tax_inclusive,
    total_minor, tendered_minor, change_minor, customer_name, notes,
    status, idempotency_key, sold_by, device_id, sold_at
  )
  values (
    v_sale_id,
    p_org_id,
    v_terminal.id,
    v_terminal.location_node_id,
    v_terminal.stock_node_id,
    v_shift_id,
    coalesce(nullif(p_payload ->> 'receipt_no', ''), 'RCP-' || left(replace(v_sale_id::text, '-', ''), 12)),
    0,
    v_discount_minor,
    v_tax_minor,
    v_tax_inclusive,
    coalesce(v_declared_total_minor, 0),
    0,
    0,
    nullif(trim(coalesce(p_payload ->> 'customer_name', '')), ''),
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

    if v_uom_id is not null then
      select coalesce(u.sell_price_minor, p.price_minor * u.multiplier_to_base)
      into v_catalog_price_minor
      from public.product_uoms u
      join public.products p on p.id = u.product_id and p.org_id = u.org_id
      where u.id = v_uom_id
        and u.org_id = p_org_id
        and u.product_id = v_prod_id;
    else
      select p.price_minor
      into v_catalog_price_minor
      from public.products p
      where p.id = v_prod_id
        and p.org_id = p_org_id;
    end if;

    v_unit_price_minor := coalesce(nullif(v_line ->> 'unit_price_minor', '')::bigint, v_catalog_price_minor);
    if v_unit_price_minor < 0 then
      raise exception 'INVALID_PRICE: unit_price_minor must be >= 0';
    end if;
    if v_unit_price_minor <> v_catalog_price_minor and not p_can_override_price then
      raise exception 'FORBIDDEN: cashiers cannot override catalog unit price (expected %, got %)',
        v_catalog_price_minor, v_unit_price_minor;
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

  if v_discount_minor > v_subtotal_minor then
    raise exception 'INVALID_DISCOUNT: discount_minor % exceeds subtotal_minor %',
      v_discount_minor, v_subtotal_minor;
  end if;

  if v_discount_minor > 0 and not p_can_override_price then
    if ((v_subtotal_minor * coalesce(v_max_cashier_discount_bps, 0)) + 5000) / 10000 < v_discount_minor then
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

  update public.pos_sales
  set
    subtotal_minor = v_subtotal_minor,
    total_minor = v_expected_total_minor,
    tendered_minor = v_tendered_minor,
    change_minor = v_change_minor
  where id = v_sale_id and org_id = p_org_id;

  -- Gene - Dec, 29, 2026: check shift status in a nested if so PL/pgSQL skips v_shift when shift_id is null
  -- if v_shift_id is not null and v_shift.status = 'open' then
  --   update public.pos_shifts
  --   set expected_cash_minor = expected_cash_minor + (v_cash_paid_minor - v_change_minor)
  --   where id = v_shift_id and org_id = p_org_id;
  -- end if;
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

-- Route sync_push_batch pos_sale events through private.apply_commercial_pos_sale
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
  v_sold_base bigint;
  v_returned_base bigint;
  v_total_sold_base bigint;
  v_total_returned_base bigint;
  v_adj_reason text;
  v_delta_base bigint;
  v_seq bigint;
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
      where org_id = p_org_id
        and idempotency_key = v_idem_key;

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

      if v_event_type = 'receive_stock' then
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
            nullif(v_line ->> 'qty_base', '')::bigint,
            true
          );

          perform private.post_double_entry_movement(
            p_org_id => p_org_id,
            p_from_node_id => v_supplier_id,
            p_to_node_id => v_target_node_id,
            p_product_id => v_prod_id,
            p_qty_base => v_qty_base,
            p_reason => 'receive',
            p_idempotency_key => v_idem_key,
            p_input_uom_id => v_uom_id,
            p_input_qty => nullif(v_line ->> 'input_qty', '')::bigint,
            p_reference_type => 'receive',
            p_reference_id => nullif(v_payload ->> 'reference_id', '')::uuid,
            p_created_by => v_user_id,
            p_device_id => v_device_id,
            p_occurred_at => v_occurred_at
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
        )
        values (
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
            nullif(v_line ->> 'qty_base', '')::bigint,
            true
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
            nullif(v_line ->> 'qty_base', '')::bigint,
            true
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
            p_org_id => p_org_id,
            p_from_node_id => v_from_node_id,
            p_to_node_id => v_transit_id,
            p_product_id => v_prod_id,
            p_qty_base => v_qty_base,
            p_reason => 'transfer_dispatch',
            p_idempotency_key => v_idem_key,
            p_input_uom_id => v_uom_id,
            p_input_qty => nullif(v_line ->> 'input_qty', '')::bigint,
            p_reference_type => 'stock_transfer',
            p_reference_id => v_transfer_id,
            p_created_by => v_user_id,
            p_device_id => v_device_id,
            p_occurred_at => v_occurred_at,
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
            nullif(v_line ->> 'qty_base', '')::bigint,
            true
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
          p_org_id,
          v_user_id,
          v_device_id,
          v_idem_key,
          v_occurred_at,
          v_payload,
          v_can_override_price,
          v_customer_id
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
          if v_orig_sale.status <> 'completed' then
            raise exception 'SALE_ALREADY_REFUNDED: sale % has status %', v_orig_sale_id, v_orig_sale.status;
          end if;
        end if;

        for v_line in
          select elem from jsonb_array_elements(v_payload -> 'lines') as elem
          order by coalesce(elem ->> 'product_id', '')
        loop
          v_prod_id := (v_line ->> 'product_id')::uuid;
          v_uom_id := nullif(v_line ->> 'product_uom_id', '')::uuid;
          v_qty_base := private.resolve_qty_base(
            p_org_id, v_prod_id, v_uom_id,
            nullif(v_line ->> 'input_qty', '')::bigint,
            nullif(v_line ->> 'qty_base', '')::bigint,
            false
          );
          if not coalesce((v_line ->> 'is_damaged')::boolean, false)
             and not private.is_physical_org_node(p_org_id, v_terminal.stock_node_id) then
            raise exception 'INVALID_NODE: POS stock node must be active for sellable returns';
          end if;
          if v_orig_sale_id is not null then
            select coalesce(sum(qty_base), 0) into v_sold_base
            from public.pos_sale_lines
            where org_id = p_org_id and sale_id = v_orig_sale_id and product_id = v_prod_id;

            select coalesce(sum(delta_base) filter (where delta_base > 0), 0) into v_returned_base
            from public.stock_ledger
            where org_id = p_org_id and reference_type = 'pos_sale'
              and reference_id = v_orig_sale_id and reason = 'pos_return' and product_id = v_prod_id;

            if (v_returned_base + v_qty_base) > v_sold_base then
              raise exception 'RETURN_EXCEEDS_SOLD: product % return exceeds sold qty (%)', v_prod_id, v_sold_base;
            end if;
          end if;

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
          select coalesce(sum(qty_base), 0) into v_total_sold_base
          from public.pos_sale_lines where org_id = p_org_id and sale_id = v_orig_sale_id;
          select coalesce(sum(delta_base) filter (where delta_base > 0), 0) into v_total_returned_base
          from public.stock_ledger
          where org_id = p_org_id and reference_type = 'pos_sale'
            and reference_id = v_orig_sale_id and reason = 'pos_return';
          if v_total_sold_base > 0 and v_total_returned_base >= v_total_sold_base then
            update public.pos_sales set status = 'refunded'
            where id = v_orig_sale_id and org_id = p_org_id and status = 'completed';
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

revoke execute on function public.open_pos_shift(uuid, uuid, bigint, text) from public, anon;
revoke execute on function public.record_pos_cash_movement(uuid, uuid, text, bigint, text) from public, anon;
revoke execute on function public.close_pos_shift(uuid, uuid, bigint, text) from public, anon;
revoke execute on function public.list_pos_shifts(uuid, uuid, int) from public, anon;
revoke execute on function public.list_pos_sales(uuid, uuid, int) from public, anon;

grant execute on function public.open_pos_shift(uuid, uuid, bigint, text) to authenticated;
grant execute on function public.record_pos_cash_movement(uuid, uuid, text, bigint, text) to authenticated;
grant execute on function public.close_pos_shift(uuid, uuid, bigint, text) to authenticated;
grant execute on function public.list_pos_shifts(uuid, uuid, int) to authenticated;
grant execute on function public.list_pos_sales(uuid, uuid, int) to authenticated;
