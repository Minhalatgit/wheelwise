-- Oil change reminders ---------------------------------------------------

-- "Notify at N km left" on/off. The distance itself is
-- oil_notify_before_km.
alter table public.vehicles
  add column oil_km_reminder boolean not null default true;

-- When the "due soon" notification was created for the cycle this oil
-- change started. Each cycle is notified once.
alter table public.oil_changes
  add column due_notified_at timestamptz;

-- Adds an `oil_change_due` notification when the vehicle's latest oil change
-- leaves no more than oil_notify_before_km to go. Nothing happens without a
-- logged oil change. Security definer: users have no insert policy on
-- notifications.
create function public.add_oil_change_due_notification(p_vehicle_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_vehicle public.vehicles;
  v_change public.oil_changes;
  v_km_left integer;
begin
  select * into v_vehicle from public.vehicles where id = p_vehicle_id;
  if not found or not v_vehicle.oil_km_reminder then
    return;
  end if;

  select * into v_change from public.oil_changes
    where vehicle_id = p_vehicle_id and user_id = v_vehicle.user_id
    order by date desc, created_at desc, id desc
    limit 1;
  if not found then
    return;
  end if;

  v_km_left := v_change.odometer_km + v_vehicle.oil_interval_km
    - v_vehicle.odometer_km;
  if v_km_left > v_vehicle.oil_notify_before_km then
    return;
  end if;

  -- Claims the cycle; concurrent writes can't both notify.
  update public.oil_changes set due_notified_at = now()
    where id = v_change.id and due_notified_at is null;
  if not found then
    return;
  end if;

  insert into public.notifications (user_id, type, payload)
    values (
      v_vehicle.user_id,
      'oil_change_due',
      jsonb_build_object(
        'vehicle_id', v_vehicle.id,
        'vehicle_name', v_vehicle.make || ' ' || v_vehicle.model,
        'km_left', v_km_left
      )
    );
end;
$$;

revoke execute on function public.add_oil_change_due_notification(uuid)
  from public, anon, authenticated;

create function public.vehicles_check_oil_due()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.add_oil_change_due_notification(new.id);
  return null;
end;
$$;

create function public.oil_changes_check_oil_due()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.add_oil_change_due_notification(
    case when tg_op = 'DELETE' then old.vehicle_id else new.vehicle_id end
  );
  return null;
end;
$$;

revoke execute on function public.vehicles_check_oil_due()
  from public, anon, authenticated;
revoke execute on function public.oil_changes_check_oil_due()
  from public, anon, authenticated;

-- Deferred to the end of the transaction: log_oil_change writes the expense
-- (which raises the odometer) before the oil change, and checking in between
-- would report the old cycle as overdue.
create constraint trigger vehicles_oil_due
  after update of odometer_km, oil_interval_km, oil_notify_before_km, oil_km_reminder
  on public.vehicles
  deferrable initially deferred
  for each row execute function public.vehicles_check_oil_due();

create constraint trigger oil_changes_oil_due
  after insert or delete or update of date, odometer_km
  on public.oil_changes
  deferrable initially deferred
  for each row execute function public.oil_changes_check_oil_due();

-- Deletes an oil change together with the Service expense it created.
-- Returns that expense's receipt path (if any) so the app can remove the
-- file. Runs as the caller, so RLS applies.
create function public.delete_oil_change(p_id uuid)
returns text
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_expense_id uuid;
  v_receipt_path text;
begin
  delete from public.oil_changes where id = p_id
    returning expense_id into v_expense_id;
  if not found then
    raise exception 'Oil change not found' using errcode = 'no_data_found';
  end if;

  if v_expense_id is not null then
    delete from public.expenses where id = v_expense_id
      returning receipt_path into v_receipt_path;
  end if;

  return v_receipt_path;
end;
$$;
