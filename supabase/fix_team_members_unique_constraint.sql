-- Fix: allow users to join/create multiple teams (different purposes)
-- Error seen: duplicate key value violates unique constraint "team_members_user_id_key"

begin;

alter table public.team_members
  drop constraint if exists team_members_user_id_key;

-- Keep only per-team uniqueness
create unique index if not exists team_members_team_user_uidx
  on public.team_members (team_id, user_id);

commit;
