-- Google sign-in puts the name in `name` (not `full_name`) of the user
-- metadata, so the profile was created with an empty name and the Home
-- greeting had nobody to greet. Fall back to `name`.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, full_name, phone, accepted_terms_at)
  values (
    new.id,
    left(
      coalesce(
        nullif(trim(new.raw_user_meta_data ->> 'full_name'), ''),
        nullif(trim(new.raw_user_meta_data ->> 'name'), ''),
        ''
      ),
      100
    ),
    nullif(left(coalesce(new.raw_user_meta_data ->> 'phone', ''), 20), ''),
    case
      when coalesce(new.raw_user_meta_data ->> 'accepted_terms', 'false') = 'true'
        then now()
    end
  );
  return new;
end;
$$;
