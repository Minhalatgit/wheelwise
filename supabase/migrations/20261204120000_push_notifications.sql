-- Push notifications (PLAN.md section 8) ---------------------------------

-- Saves the caller's device token. A device that changed users keeps one
-- owner, so the previous user's pushes don't reach it. Security definer:
-- RLS hides the other user's row.
create function public.register_device_token(p_token text, p_platform text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
begin
  if v_user_id is null then
    raise exception 'Not signed in' using errcode = '42501';
  end if;

  delete from public.device_tokens
    where token = p_token and user_id <> v_user_id;

  insert into public.device_tokens (user_id, token, platform)
    values (v_user_id, p_token, p_platform)
    on conflict (user_id, token) do update set platform = excluded.platform;
end;
$$;

revoke execute on function public.register_device_token(text, text)
  from public, anon;
grant execute on function public.register_device_token(text, text)
  to authenticated;

create extension if not exists pg_net;

-- Asks the `send-push` Edge Function to send a new notification. Its URL and
-- shared secret come from Vault (`send_push_url`, `send_push_secret`);
-- without them nothing is sent. The request is queued and sent after commit.
create function public.notifications_send_push()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_url text;
  v_secret text;
begin
  select decrypted_secret into v_url
    from vault.decrypted_secrets where name = 'send_push_url';
  select decrypted_secret into v_secret
    from vault.decrypted_secrets where name = 'send_push_secret';

  if v_url is null or v_secret is null or not exists (
    select 1 from public.device_tokens where user_id = new.user_id
  ) then
    return null;
  end if;

  perform net.http_post(
    url := v_url,
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'x-push-secret', v_secret
    ),
    body := jsonb_build_object('notification_id', new.id)
  );
  return null;
exception when others then
  -- A push problem must never undo the write that created the notification.
  raise warning 'send-push not queued: %', sqlerrm;
  return null;
end;
$$;

revoke execute on function public.notifications_send_push()
  from public, anon, authenticated;

create trigger notifications_send_push
  after insert on public.notifications
  for each row
  when (new.type in ('oil_change_due', 'monthly_summary', 'fuel_average_improved'))
  execute function public.notifications_send_push();
