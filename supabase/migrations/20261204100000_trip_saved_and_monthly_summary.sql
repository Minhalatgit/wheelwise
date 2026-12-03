-- "Trip saved" notification ---------------------------------------------

-- Security definer: users have no insert policy on notifications. Trips
-- deliberately do not touch vehicles.odometer_km.
create function public.add_trip_saved_notification()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.notifications (user_id, type, payload)
    values (
      new.user_id,
      'trip_saved',
      jsonb_strip_nulls(
        jsonb_build_object(
          'trip_id', new.id,
          'vehicle_id', new.vehicle_id,
          'distance_m', new.distance_m,
          'start_label', new.start_label,
          'end_label', new.end_label
        )
      )
    );
  return new;
end;
$$;

revoke execute on function public.add_trip_saved_notification()
  from public, anon, authenticated;

create trigger trips_add_saved_notification
  after insert on public.trips
  for each row execute function public.add_trip_saved_notification();

-- "Monthly summary ready" notification ----------------------------------

-- At most one per user and month, so the job can safely run again.
create unique index notifications_one_monthly_summary
  on public.notifications (user_id, (payload ->> 'month'))
  where type = 'monthly_summary';

-- Notifies every user who spent something (fuel plus expenses) in the month
-- starting at p_month. Returns how many notifications were created.
create function public.add_monthly_summary_notifications(p_month date)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_start date := date_trunc('month', p_month)::date;
  v_end date := (date_trunc('month', p_month) + interval '1 month')::date;
  v_count integer;
begin
  insert into public.notifications (user_id, type, payload)
    select
      spent.user_id,
      'monthly_summary',
      jsonb_build_object(
        'month', to_char(v_start, 'YYYY-MM-DD'),
        'total_spent', sum(spent.amount)
      )
    from (
      select user_id, total_amount as amount from public.fuel_entries
        where date >= v_start and date < v_end
      union all
      select user_id, amount from public.expenses
        where date >= v_start and date < v_end
    ) as spent
    group by spent.user_id
    having sum(spent.amount) > 0
    on conflict do nothing;

  get diagnostics v_count = row_count;
  return v_count;
end;
$$;

revoke execute on function public.add_monthly_summary_notifications(date)
  from public, anon, authenticated;
grant execute on function public.add_monthly_summary_notifications(date)
  to service_role;

create extension if not exists pg_cron with schema pg_catalog;

-- 04:00 UTC on the 1st (09:00 in Pakistan), for the month just ended.
select cron.schedule(
  'wheelwise-monthly-summary',
  '0 4 1 * *',
  $job$
    select public.add_monthly_summary_notifications(
      (date_trunc('month', now() at time zone 'Asia/Karachi') - interval '1 month')::date
    )
  $job$
);
