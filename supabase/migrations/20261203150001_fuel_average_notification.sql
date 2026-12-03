-- "Fuel average improved" notification ----------------------------------

-- A vehicle's average (km/L) for the month starting at p_month, or null.
-- Same definition as the app's CalculateFuelAverage: between consecutive
-- full tanks (in odometer order), the fuel used is everything filled after
-- the first up to and including the second; a stretch counts for the month
-- of the full tank that ends it.
create or replace function public.fuel_month_average(p_vehicle_id uuid, p_month date)
returns numeric
language sql
stable
security invoker
set search_path = ''
as $$
  with entries as (
    select date, odometer_km, litres, is_full_tank,
      -- Full tanks before this entry: entries sharing it fill one stretch.
      coalesce(
        sum(is_full_tank::int) over (
          order by odometer_km, date, created_at
          rows between unbounded preceding and 1 preceding
        ), 0
      ) as stretch
    from public.fuel_entries
    where vehicle_id = p_vehicle_id
      and date < (p_month + interval '1 month')::date
  ),
  stretches as (
    select stretch,
      sum(litres) as litres,
      max(odometer_km) filter (where is_full_tank) as end_km,
      max(date) filter (where is_full_tank) as end_date
    from entries
    group by stretch
  ),
  measured as (
    select litres, end_km, end_date,
      lag(end_km) over (order by stretch) as start_km
    from stretches
  )
  select sum(end_km - start_km) / nullif(sum(litres), 0)
  from measured
  where end_km > start_km and end_date >= p_month;
$$;

revoke execute on function public.fuel_month_average(uuid, date)
  from public, anon, authenticated;

-- At most one per vehicle and month, even with concurrent saves.
create unique index if not exists notifications_one_fuel_average_per_month
  on public.notifications (user_id, (payload ->> 'vehicle_id'), (payload ->> 'month'))
  where type = 'fuel_average_improved';

-- Notifies when the saved entry's month has a better average (as shown, to
-- one decimal) than the month before. Back-filled older months are ignored.
-- Security definer: users have no insert policy on notifications.
create or replace function public.add_fuel_average_notification()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_month date := date_trunc('month', new.date)::date;
  v_current numeric;
  v_previous numeric;
  v_name text;
begin
  if v_month < (date_trunc('month', current_date) - interval '1 month')::date then
    return new;
  end if;

  v_current := round(public.fuel_month_average(new.vehicle_id, v_month), 1);
  v_previous := round(
    public.fuel_month_average(new.vehicle_id, (v_month - interval '1 month')::date), 1
  );
  if v_current is null or v_previous is null or v_current <= v_previous then
    return new;
  end if;

  select make || ' ' || model into v_name
    from public.vehicles where id = new.vehicle_id;

  insert into public.notifications (user_id, type, payload)
    values (
      new.user_id,
      'fuel_average_improved',
      jsonb_build_object(
        'vehicle_id', new.vehicle_id,
        'vehicle_name', v_name,
        'month', to_char(v_month, 'YYYY-MM-DD'),
        'km_per_litre', v_current,
        'previous_km_per_litre', v_previous
      )
    )
    on conflict do nothing;

  return new;
end;
$$;

drop trigger if exists fuel_entries_notify_average on public.fuel_entries;
create trigger fuel_entries_notify_average
  after insert or update of vehicle_id, date, odometer_km, litres, is_full_tank
  on public.fuel_entries
  for each row execute function public.add_fuel_average_notification();
