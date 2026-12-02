-- Trips are recorded in phase 2 (manual start / end). The table exists now so
-- the schema is complete and Home can already read it.
create table public.trips (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  vehicle_id uuid not null references public.vehicles (id) on delete cascade,
  started_at timestamptz not null,
  ended_at timestamptz not null,
  distance_m integer not null default 0 check (distance_m >= 0),
  duration_s integer not null default 0 check (duration_s >= 0),
  -- Google encoded polyline of the route.
  polyline text,
  start_label text check (char_length(start_label) <= 120),
  end_label text check (char_length(end_label) <= 120),
  created_at timestamptz not null default now(),
  check (ended_at >= started_at)
);

create index trips_vehicle_started_idx on public.trips (vehicle_id, started_at desc);
create index trips_user_id_idx on public.trips (user_id);

alter table public.trips enable row level security;

create policy "trips_select_own" on public.trips
  for select to authenticated
  using ((select auth.uid()) = user_id);

create policy "trips_insert_own" on public.trips
  for insert to authenticated
  with check ((select auth.uid()) = user_id and public.owns_vehicle(vehicle_id));

create policy "trips_update_own" on public.trips
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id and public.owns_vehicle(vehicle_id));

create policy "trips_delete_own" on public.trips
  for delete to authenticated
  using ((select auth.uid()) = user_id);
