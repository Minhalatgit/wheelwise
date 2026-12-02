-- Shared helper: keeps `updated_at` current on any table that has it.
create function public.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

-- One profile per auth user, created by a trigger on sign-up.
create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  full_name text not null default '' check (char_length(full_name) <= 100),
  phone text check (char_length(phone) <= 20),
  city text check (char_length(city) <= 60),
  -- Storage path in the `avatars` bucket (`<uid>/avatar.jpg`), never a URL.
  avatar_path text,
  accepted_terms_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.profiles enable row level security;

-- Rows are inserted by `handle_new_user` and removed by the cascade from
-- auth.users, so users may only read and update their own row.
create policy "profiles_select_own" on public.profiles
  for select to authenticated
  using ((select auth.uid()) = id);

create policy "profiles_update_own" on public.profiles
  for update to authenticated
  using ((select auth.uid()) = id)
  with check ((select auth.uid()) = id);

create trigger profiles_set_updated_at
  before update on public.profiles
  for each row execute function public.set_updated_at();

-- Creates the profile from the sign-up metadata:
-- `full_name`, `phone` (optional) and `accepted_terms` ("true" when the
-- user ticked the Terms and Privacy Policy box).
create function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, full_name, phone, accepted_terms_at)
  values (
    new.id,
    left(coalesce(new.raw_user_meta_data ->> 'full_name', ''), 100),
    nullif(left(coalesce(new.raw_user_meta_data ->> 'phone', ''), 20), ''),
    case
      when coalesce(new.raw_user_meta_data ->> 'accepted_terms', 'false') = 'true'
        then now()
    end
  );
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();
