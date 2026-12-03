-- Deleting an auth user cascades to public.vehicles as `supabase_auth_admin`,
-- which has no privileges on that table, so the AFTER DELETE trigger that
-- reassigns the default vehicle failed with "permission denied for table
-- vehicles" and the whole user delete was rolled back (also from the
-- dashboard). Run the trigger as its owner instead. It only touches rows of
-- the deleted vehicle's own user (`old.user_id`), so bypassing RLS here is
-- safe; when the user itself is being deleted, those rows are removed by the
-- same cascade.
create or replace function public.vehicles_reassign_default()
returns trigger
language plpgsql
security definer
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

-- Trigger function only; nobody should call it through the API.
revoke execute on function public.vehicles_reassign_default() from public, anon, authenticated;
