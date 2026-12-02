-- True when `vehicle` belongs to the signed-in user. Used by insert/update
-- policies so a row can't be attached to someone else's vehicle.
create function public.owns_vehicle(vehicle uuid)
returns boolean
language sql
stable
security invoker
set search_path = ''
as $$
  select exists (
    select 1 from public.vehicles
      where id = vehicle and user_id = (select auth.uid())
  );
$$;

-- Raises the vehicle's odometer to `new.odometer_km` when that reading is
-- higher. Never lowers it. Shared by fuel entries, expenses and oil changes.
create function public.bump_vehicle_odometer()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.odometer_km is not null then
    update public.vehicles
      set odometer_km = new.odometer_km
      where id = new.vehicle_id and odometer_km < new.odometer_km;
  end if;
  return new;
end;
$$;

-- Fuel ------------------------------------------------------------------

create table public.fuel_entries (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  vehicle_id uuid not null references public.vehicles (id) on delete cascade,
  date date not null,
  odometer_km integer not null check (odometer_km >= 0),
  litres numeric(8, 2) not null check (litres > 0),
  price_per_litre numeric(10, 2) not null check (price_per_litre > 0),
  total_amount numeric(12, 2) not null check (total_amount >= 0),
  is_full_tank boolean not null default true,
  station text check (char_length(station) <= 80),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index fuel_entries_vehicle_date_idx on public.fuel_entries (vehicle_id, date desc);
create index fuel_entries_user_id_idx on public.fuel_entries (user_id);

alter table public.fuel_entries enable row level security;

create policy "fuel_entries_select_own" on public.fuel_entries
  for select to authenticated
  using ((select auth.uid()) = user_id);

create policy "fuel_entries_insert_own" on public.fuel_entries
  for insert to authenticated
  with check ((select auth.uid()) = user_id and public.owns_vehicle(vehicle_id));

create policy "fuel_entries_update_own" on public.fuel_entries
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id and public.owns_vehicle(vehicle_id));

create policy "fuel_entries_delete_own" on public.fuel_entries
  for delete to authenticated
  using ((select auth.uid()) = user_id);

create trigger fuel_entries_set_updated_at
  before update on public.fuel_entries
  for each row execute function public.set_updated_at();

create trigger fuel_entries_bump_odometer
  after insert or update of odometer_km on public.fuel_entries
  for each row execute function public.bump_vehicle_odometer();

-- Expenses (fuel is tracked separately) ---------------------------------

create table public.expenses (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  vehicle_id uuid not null references public.vehicles (id) on delete cascade,
  category text not null check (
    category in ('service', 'repair', 'car_wash', 'parking', 'toll', 'insurance', 'tyres', 'other')
  ),
  amount numeric(12, 2) not null check (amount > 0),
  date date not null,
  odometer_km integer check (odometer_km >= 0),
  note text check (char_length(note) <= 500),
  -- Storage path in the `receipts` bucket (`<uid>/<file>`), never a URL.
  receipt_path text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index expenses_vehicle_date_idx on public.expenses (vehicle_id, date desc);
create index expenses_user_id_idx on public.expenses (user_id);

alter table public.expenses enable row level security;

create policy "expenses_select_own" on public.expenses
  for select to authenticated
  using ((select auth.uid()) = user_id);

create policy "expenses_insert_own" on public.expenses
  for insert to authenticated
  with check ((select auth.uid()) = user_id and public.owns_vehicle(vehicle_id));

create policy "expenses_update_own" on public.expenses
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id and public.owns_vehicle(vehicle_id));

create policy "expenses_delete_own" on public.expenses
  for delete to authenticated
  using ((select auth.uid()) = user_id);

create trigger expenses_set_updated_at
  before update on public.expenses
  for each row execute function public.set_updated_at();

create trigger expenses_bump_odometer
  after insert or update of odometer_km on public.expenses
  for each row execute function public.bump_vehicle_odometer();

-- Oil changes -----------------------------------------------------------

create table public.oil_changes (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  vehicle_id uuid not null references public.vehicles (id) on delete cascade,
  date date not null,
  odometer_km integer not null check (odometer_km >= 0),
  oil_description text check (char_length(oil_description) <= 80),
  cost numeric(12, 2) not null default 0 check (cost >= 0),
  -- The Service expense created with it (none when the cost is 0).
  expense_id uuid references public.expenses (id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index oil_changes_vehicle_date_idx on public.oil_changes (vehicle_id, date desc);
create index oil_changes_user_id_idx on public.oil_changes (user_id);

alter table public.oil_changes enable row level security;

create policy "oil_changes_select_own" on public.oil_changes
  for select to authenticated
  using ((select auth.uid()) = user_id);

create policy "oil_changes_insert_own" on public.oil_changes
  for insert to authenticated
  with check ((select auth.uid()) = user_id and public.owns_vehicle(vehicle_id));

create policy "oil_changes_update_own" on public.oil_changes
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id and public.owns_vehicle(vehicle_id));

create policy "oil_changes_delete_own" on public.oil_changes
  for delete to authenticated
  using ((select auth.uid()) = user_id);

create trigger oil_changes_set_updated_at
  before update on public.oil_changes
  for each row execute function public.set_updated_at();

create trigger oil_changes_bump_odometer
  after insert or update of odometer_km on public.oil_changes
  for each row execute function public.bump_vehicle_odometer();

-- Logs an oil change and, when it cost something, the matching Service
-- expense, in one transaction. Runs as the caller, so RLS applies.
create function public.log_oil_change(
  p_vehicle_id uuid,
  p_date date,
  p_odometer_km integer,
  p_oil_description text,
  p_cost numeric
)
returns public.oil_changes
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_expense_id uuid;
  v_oil_change public.oil_changes;
begin
  if p_cost > 0 then
    insert into public.expenses (vehicle_id, category, amount, date, odometer_km, note)
      values (p_vehicle_id, 'service', p_cost, p_date, p_odometer_km, p_oil_description)
      returning id into v_expense_id;
  end if;

  insert into public.oil_changes (vehicle_id, date, odometer_km, oil_description, cost, expense_id)
    values (p_vehicle_id, p_date, p_odometer_km, p_oil_description, coalesce(p_cost, 0), v_expense_id)
    returning * into v_oil_change;

  return v_oil_change;
end;
$$;
