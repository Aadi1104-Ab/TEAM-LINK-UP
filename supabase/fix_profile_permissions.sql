-- Run this once in Supabase SQL Editor to fix "permission denied for table users"

begin;

-- Ensure API roles can access schema objects (RLS still controls row access)
grant usage on schema public to anon, authenticated, service_role;
grant select, insert, update, delete on all tables in schema public to authenticated;
grant select on all tables in schema public to anon;
grant usage, select on all sequences in schema public to authenticated, anon;
grant execute on all functions in schema public to authenticated, anon;

-- Keep defaults for future tables/functions
alter default privileges in schema public grant select on tables to anon;
alter default privileges in schema public grant select, insert, update, delete on tables to authenticated;
alter default privileges in schema public grant usage, select on sequences to anon, authenticated;
alter default privileges in schema public grant execute on functions to anon, authenticated;

-- Critical RLS policies for profile setup/auth flow
alter table if exists public.users enable row level security;

drop policy if exists users_select on public.users;
create policy users_select on public.users
for select to authenticated
using (true);

drop policy if exists users_insert_self on public.users;
create policy users_insert_self on public.users
for insert to authenticated
with check (auth.uid() = id or public.is_staff(auth.uid()));

drop policy if exists users_update_self_or_staff on public.users;
create policy users_update_self_or_staff on public.users
for update to authenticated
using (auth.uid() = id or public.is_staff(auth.uid()))
with check (auth.uid() = id or public.is_staff(auth.uid()));

-- Backfill missing profile rows for existing auth users
insert into public.users (id, email, name)
select
  au.id,
  au.email,
  coalesce(au.raw_user_meta_data ->> 'name', split_part(au.email, '@', 1), 'User')
from auth.users au
left join public.users u on u.id = au.id
where u.id is null
on conflict (id) do nothing;

commit;
