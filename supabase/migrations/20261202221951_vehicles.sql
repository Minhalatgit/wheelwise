create table public.vehicles (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  type text not null check (type in ('car', 'bike')),
  make text not null check (char_length(make) between 1 and 50),
  model text not null check (char_length(model) between 1 and 50),
  year smallint not null check (year between 1950 and 2100),
  registration_no text not null check (char_length(registration_no) between 1 and 20),
  fuel_type text not null check (fuel_type in ('petrol', 'diesel', 'cng', 'hybrid')),
  odometer_km integer not null default 0 check (odometer_km >= 0),
  oil_interval_km integer not null check (oil_interval_km > 0),
  oil_notify_before_km integer not null default 300 check (oil_notify_before_km >= 0),
  oil_time_reminder boolean not null default false,
  oil_time_interval_months smallint not null default 3 check (oil_time_interval_months > 0),
  is_default boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index vehicles_user_id_idx on public.vehicles (user_id);

-- At most one default vehicle per user.
create unique index vehicles_one_default_per_user
  on public.vehicles (user_id)
  where is_default;

alter table public.vehicles enable row level security;

create policy "vehicles_select_own" on public.vehicles
  for select to authenticated
  using ((select auth.uid()) = user_id);

create policy "vehicles_insert_own" on public.vehicles
  for insert to authenticated
  with check ((select auth.uid()) = user_id);

create policy "vehicles_update_own" on public.vehicles
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy "vehicles_delete_own" on public.vehicles
  for delete to authenticated
  using ((select auth.uid()) = user_id);

create trigger vehicles_set_updated_at
  before update on public.vehicles
  for each row execute function public.set_updated_at();

-- Default vehicle rules, kept in the database so the client can't break them:
-- * a user's first vehicle becomes the default;
-- * making a vehicle the default clears the flag on the user's other vehicles,
--   so the app only ever sends `is_default = true` for the chosen one.
create function public.vehicles_manage_default()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if tg_op = 'INSERT' and not exists (
    select 1 from public.vehicles where user_id = new.user_id
  ) then
    new.is_default := true;
  end if;

  if new.is_default and (tg_op = 'INSERT' or not old.is_default) then
    update public.vehicles
      set is_default = false
      where user_id = new.user_id and is_default and id <> new.id;
  end if;

  return new;
end;
$$;

create trigger vehicles_manage_default
  before insert or update of is_default on public.vehicles
  for each row execute function public.vehicles_manage_default();

-- Deleting the default vehicle makes the most recently added remaining
-- vehicle the default.
create function public.vehicles_reassign_default()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if old.is_default then
    update public.vehicles
      set is_default = true
      where id = (
        select id from public.vehicles
          where user_id = old.user_id
          order by created_at desc
          limit 1
      );
  end if;
  return old;
end;
$$;

create trigger vehicles_reassign_default
  after delete on public.vehicles
  for each row execute function public.vehicles_reassign_default();

-- The app watches vehicles (default vehicle, odometer) through Realtime.
alter publication supabase_realtime add table public.vehicles;
