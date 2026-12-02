-- In-app notifications --------------------------------------------------
-- Stores a type and data only; the app renders the localized text, because
-- the database must not produce user-facing strings.
create table public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  type text not null check (
    type in ('welcome', 'oil_change_due', 'trip_saved', 'monthly_summary', 'fuel_average_improved')
  ),
  payload jsonb not null default '{}'::jsonb,
  read_at timestamptz,
  created_at timestamptz not null default now()
);

create index notifications_user_created_idx on public.notifications (user_id, created_at desc);

alter table public.notifications enable row level security;

-- Notifications are created by the database (triggers / functions), so
-- there is no insert policy. Users read, mark read and delete their own.
create policy "notifications_select_own" on public.notifications
  for select to authenticated
  using ((select auth.uid()) = user_id);

create policy "notifications_update_own" on public.notifications
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy "notifications_delete_own" on public.notifications
  for delete to authenticated
  using ((select auth.uid()) = user_id);

-- Welcome notification for every new profile.
create function public.add_welcome_notification()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.notifications (user_id, type) values (new.id, 'welcome');
  return new;
end;
$$;

create trigger profiles_add_welcome_notification
  after insert on public.profiles
  for each row execute function public.add_welcome_notification();

-- FAQs (public read, managed through migrations / seed) -----------------

create table public.faqs (
  id uuid primary key default gen_random_uuid(),
  question text not null,
  answer text not null,
  sort_order integer not null default 0,
  created_at timestamptz not null default now()
);

alter table public.faqs enable row level security;

create policy "faqs_select_all" on public.faqs
  for select to anon, authenticated
  using (true);

-- Support tickets -------------------------------------------------------

create table public.support_tickets (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  topic text not null check (topic in ('trip_tracking', 'fuel_or_expenses', 'account', 'other')),
  message text not null check (char_length(message) between 1 and 2000),
  -- Storage path in the `support-attachments` bucket, never a URL.
  attachment_path text,
  created_at timestamptz not null default now()
);

alter table public.support_tickets enable row level security;

create policy "support_tickets_select_own" on public.support_tickets
  for select to authenticated
  using ((select auth.uid()) = user_id);

create policy "support_tickets_insert_own" on public.support_tickets
  for insert to authenticated
  with check ((select auth.uid()) = user_id);

-- Push tokens (FCM, phase 3) --------------------------------------------

create table public.device_tokens (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  token text not null,
  platform text not null check (platform in ('ios', 'android')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, token)
);

alter table public.device_tokens enable row level security;

create policy "device_tokens_select_own" on public.device_tokens
  for select to authenticated
  using ((select auth.uid()) = user_id);

create policy "device_tokens_insert_own" on public.device_tokens
  for insert to authenticated
  with check ((select auth.uid()) = user_id);

create policy "device_tokens_update_own" on public.device_tokens
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy "device_tokens_delete_own" on public.device_tokens
  for delete to authenticated
  using ((select auth.uid()) = user_id);

create trigger device_tokens_set_updated_at
  before update on public.device_tokens
  for each row execute function public.set_updated_at();
