-- Multi-tenant Row Level Security for gx_sync
-- Helper functions live in private schema (not exposed to PostgREST) and wrap auth.uid()
-- in a scalar subquery so Postgres caches it once per query instead of per row.

grant usage on schema private to authenticated;

create or replace function private.is_org_member(p_org_id uuid)
returns boolean
language sql
security definer
stable
set search_path = ''
as $$
  select exists (
    select 1
    from public.org_members m
    where m.org_id = p_org_id
      and m.user_id = (select auth.uid())
  );
$$;

create or replace function private.has_org_role(p_org_id uuid, p_roles text[])
returns boolean
language sql
security definer
stable
set search_path = ''
as $$
  select exists (
    select 1
    from public.org_members m
    where m.org_id = p_org_id
      and m.user_id = (select auth.uid())
      and m.role = any(p_roles)
  );
$$;

create or replace function private.can_access_node(p_org_id uuid, p_node_id uuid)
returns boolean
language sql
security definer
stable
set search_path = ''
as $$
  with recursive member_scope as (
    select m.role, m.scoped_node_id
    from public.org_members m
    where m.org_id = p_org_id
      and m.user_id = (select auth.uid())
  ),
  allowed_nodes as (
    select n.id
    from public.stock_nodes n
    join member_scope ms on ms.scoped_node_id = n.id
    where n.org_id = p_org_id
    union all
    select child.id
    from public.stock_nodes child
    join allowed_nodes an on child.parent_id = an.id
    where child.org_id = p_org_id
  )
  select exists (
    select 1 from member_scope ms
    where ms.role in ('owner', 'admin', 'warehouse_manager')
       or ms.scoped_node_id is null
  ) or exists (
    select 1 from allowed_nodes an where an.id = p_node_id
  );
$$;

revoke execute on function private.is_org_member(uuid) from public, anon;
revoke execute on function private.has_org_role(uuid, text[]) from public, anon;
revoke execute on function private.can_access_node(uuid, uuid) from public, anon;
grant execute on function private.is_org_member(uuid) to authenticated;
grant execute on function private.has_org_role(uuid, text[]) to authenticated;
grant execute on function private.can_access_node(uuid, uuid) to authenticated;

-- Enable RLS across all tenant tables
alter table public.organizations enable row level security;
alter table public.org_members enable row level security;
alter table public.stock_nodes enable row level security;
alter table public.pos_terminals enable row level security;
alter table public.products enable row level security;
alter table public.product_uoms enable row level security;
alter table public.product_barcodes enable row level security;
alter table public.stock_ledger enable row level security;
alter table public.stock_balances enable row level security;
alter table public.stock_transfers enable row level security;
alter table public.stock_transfer_lines enable row level security;
alter table public.pos_sales enable row level security;
alter table public.pos_sale_lines enable row level security;
alter table public.processed_events enable row level security;
alter table public.stock_discrepancies enable row level security;

-- organizations & org_members
create policy organizations_select on public.organizations
  for select to authenticated
  using ((select private.is_org_member(id)));

create policy org_members_select on public.org_members
  for select to authenticated
  using ((select private.is_org_member(org_id)));

create policy org_members_manage on public.org_members
  for all to authenticated
  using ((select private.has_org_role(org_id, array['owner', 'admin'])))
  with check ((select private.has_org_role(org_id, array['owner', 'admin'])));

-- stock_nodes & pos_terminals
create policy stock_nodes_select on public.stock_nodes
  for select to authenticated
  using ((select private.is_org_member(org_id)));

create policy stock_nodes_manage on public.stock_nodes
  for all to authenticated
  using (
    not is_system
    and (select private.has_org_role(org_id, array['owner', 'admin', 'warehouse_manager']))
  )
  with check (
    not is_system
    and (select private.has_org_role(org_id, array['owner', 'admin', 'warehouse_manager']))
  );

create policy pos_terminals_select on public.pos_terminals
  for select to authenticated
  using ((select private.is_org_member(org_id)));

create policy pos_terminals_manage on public.pos_terminals
  for all to authenticated
  using ((select private.has_org_role(org_id, array['owner', 'admin', 'warehouse_manager', 'location_manager'])))
  with check ((select private.has_org_role(org_id, array['owner', 'admin', 'warehouse_manager', 'location_manager'])));

-- catalog tables (products, product_uoms, product_barcodes)
create policy products_select on public.products
  for select to authenticated
  using ((select private.is_org_member(org_id)));

create policy products_manage on public.products
  for all to authenticated
  using ((select private.has_org_role(org_id, array['owner', 'admin', 'warehouse_manager'])))
  with check ((select private.has_org_role(org_id, array['owner', 'admin', 'warehouse_manager'])));

create policy product_uoms_select on public.product_uoms
  for select to authenticated
  using ((select private.is_org_member(org_id)));

create policy product_uoms_manage on public.product_uoms
  for all to authenticated
  using ((select private.has_org_role(org_id, array['owner', 'admin', 'warehouse_manager'])))
  with check ((select private.has_org_role(org_id, array['owner', 'admin', 'warehouse_manager'])));

create policy product_barcodes_select on public.product_barcodes
  for select to authenticated
  using ((select private.is_org_member(org_id)));

create policy product_barcodes_manage on public.product_barcodes
  for all to authenticated
  using ((select private.has_org_role(org_id, array['owner', 'admin', 'warehouse_manager'])))
  with check ((select private.has_org_role(org_id, array['owner', 'admin', 'warehouse_manager'])));

-- Inventory & transactional tables: read-only for members via RLS.
-- All writes must pass through validated RPCs (sync_push_batch).
create policy stock_ledger_select on public.stock_ledger
  for select to authenticated
  using ((select private.is_org_member(org_id)));

create policy stock_balances_select on public.stock_balances
  for select to authenticated
  using ((select private.is_org_member(org_id)));

create policy stock_transfers_select on public.stock_transfers
  for select to authenticated
  using ((select private.is_org_member(org_id)));

create policy stock_transfer_lines_select on public.stock_transfer_lines
  for select to authenticated
  using ((select private.is_org_member(org_id)));

create policy pos_sales_select on public.pos_sales
  for select to authenticated
  using ((select private.is_org_member(org_id)));

create policy pos_sale_lines_select on public.pos_sale_lines
  for select to authenticated
  using ((select private.is_org_member(org_id)));

create policy processed_events_select on public.processed_events
  for select to authenticated
  using ((select private.is_org_member(org_id)));

-- Discrepancies: readable by members, resolvable by managers/admins
create policy stock_discrepancies_select on public.stock_discrepancies
  for select to authenticated
  using ((select private.is_org_member(org_id)));

create policy stock_discrepancies_resolve on public.stock_discrepancies
  for update to authenticated
  using ((select private.has_org_role(org_id, array['owner', 'admin', 'warehouse_manager', 'location_manager'])))
  with check ((select private.has_org_role(org_id, array['owner', 'admin', 'warehouse_manager', 'location_manager'])));
