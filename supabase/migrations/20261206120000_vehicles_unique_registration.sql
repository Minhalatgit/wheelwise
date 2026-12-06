-- A user cannot have two vehicles with the same registration number.
-- "Same" ignores case and every non-alphanumeric character, so
-- LEA-1234, lea 1234 and LEA1234 are one plate. The user's own text is stored
-- unchanged.

-- 1. Repair existing duplicates without deleting anything. Per user, the
--    oldest vehicle (created_at, then id) keeps its plate; each later vehicle
--    with the same normalised plate gets " (2)", " (3)", ... appended. The
--    base is cut so the result stays within the 20-character check, and the
--    new plate must not match any other plate of that user.
create temporary table _plate_keys (user_id uuid not null, key text not null)
  on commit drop;

insert into _plate_keys (user_id, key)
select distinct user_id, upper(regexp_replace(registration_no, '[^a-zA-Z0-9]', '', 'g'))
from public.vehicles;

create index on _plate_keys (user_id, key);

do $$
declare
  v record;
  n integer;
  suffix text;
  candidate text;
  candidate_key text;
begin
  for v in
    select id, user_id, registration_no
    from (
      select id, user_id, registration_no,
             row_number() over (
               partition by user_id,
                            upper(regexp_replace(registration_no, '[^a-zA-Z0-9]', '', 'g'))
               order by created_at, id
             ) as rn
      from public.vehicles
    ) ranked
    where rn > 1
    order by user_id, rn, id
  loop
    n := 2;
    loop
      suffix := ' (' || n || ')';
      candidate := left(v.registration_no, 20 - length(suffix)) || suffix;
      candidate_key := upper(regexp_replace(candidate, '[^a-zA-Z0-9]', '', 'g'));
      exit when not exists (
        select 1 from _plate_keys
        where user_id = v.user_id and key = candidate_key
      );
      n := n + 1;
    end loop;

    insert into _plate_keys (user_id, key) values (v.user_id, candidate_key);
    update public.vehicles set registration_no = candidate where id = v.id;
  end loop;
end $$;

-- 2. Enforce it. Deleting a vehicle frees its plate. RLS is unchanged.
create unique index vehicles_unique_registration_per_user
  on public.vehicles (
    user_id,
    upper(regexp_replace(registration_no, '[^a-zA-Z0-9]', '', 'g'))
  );
