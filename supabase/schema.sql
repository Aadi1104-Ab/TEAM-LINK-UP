-- Link-UP Supabase schema
-- Run this in Supabase SQL Editor as project owner.

begin;

create extension if not exists pgcrypto;

-- ===== Enum types =====
do $$ begin
  create type public.user_social_visibility as enum ('always', 'on_application', 'hidden');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.user_gender as enum ('male', 'female', 'non_binary', 'prefer_not_to_say', 'other');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.user_role as enum ('student', 'moderator', 'super_admin', 'event_manager', 'god');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.team_purpose as enum ('hackathon', 'college_event', 'pbl', 'other');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.request_status as enum ('pending', 'approved', 'rejected');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.recruitment_status as enum ('open', 'closed', 'archived');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.recruitment_preferred_gender as enum ('male', 'female', 'any');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.application_status as enum ('pending', 'accepted', 'rejected');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.chatroom_type as enum ('dm', 'team', 'recruitment', 'group');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.notification_type as enum ('application', 'team_invite', 'message', 'system', 'event');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.friend_request_status as enum ('pending', 'accepted', 'declined', 'blocked');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.chatroom_role_type as enum ('owner', 'admin', 'moderator', 'member');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.message_report_status as enum ('pending', 'reviewing', 'resolved');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.event_type_enum as enum ('hackathon', 'workshop', 'seminar', 'competition', 'meetup', 'other');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.event_mode_enum as enum ('in_person', 'online', 'hybrid');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.event_visibility_enum as enum ('public', 'campus');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.event_registration_type as enum ('registration_required', 'open');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.event_registration_flow as enum ('auto_approval', 'form_review');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.event_status_enum as enum ('draft', 'scheduled', 'live', 'ended', 'cancelled');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.event_registration_status as enum ('pending', 'approved', 'waitlisted', 'rejected', 'cancelled');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.poll_mode_enum as enum ('single_choice', 'multiple_choice');
exception when duplicate_object then null; end $$;

-- ===== Core tables =====
create table if not exists public.users (
  id uuid primary key references auth.users(id) on delete cascade,
  email text not null unique,
  name text not null default 'User',
  profile_picture_url text,
  section text not null default '',
  year integer not null default 1 check (year between 1 and 4),
  skills text[] not null default '{}',
  github_url text,
  linkedin_url text,
  social_visibility public.user_social_visibility not null default 'on_application',
  geu_verified boolean not null default false,
  geu_email text,
  gender public.user_gender,
  role public.user_role not null default 'student',
  is_banned boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.teams (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  description text,
  year integer not null check (year between 1 and 4),
  leader_id uuid not null references public.users(id) on delete cascade,
  purpose public.team_purpose not null default 'pbl',
  max_size integer not null default 4 check (max_size between 1 and 10),
  is_full boolean not null default false,
  member_count integer not null default 1,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.team_members (
  id uuid primary key default gen_random_uuid(),
  team_id uuid not null references public.teams(id) on delete cascade,
  user_id uuid not null references public.users(id) on delete cascade,
  joined_at timestamptz not null default now(),
  unique(team_id, user_id)
);

create table if not exists public.team_join_requests (
  id uuid primary key default gen_random_uuid(),
  team_id uuid not null references public.teams(id) on delete cascade,
  requester_id uuid not null references public.users(id) on delete cascade,
  status public.request_status not null default 'pending',
  message text,
  created_at timestamptz not null default now(),
  reviewed_at timestamptz,
  unique(team_id, requester_id, status)
);

create table if not exists public.recruitment_posts (
  id uuid primary key default gen_random_uuid(),
  team_id uuid not null references public.teams(id) on delete cascade,
  posted_by uuid not null references public.users(id) on delete cascade,
  title text not null,
  description text not null,
  required_skills text[] not null default '{}',
  positions_available integer not null default 1 check (positions_available >= 0),
  preferred_gender public.recruitment_preferred_gender not null default 'any',
  expires_at timestamptz,
  status public.recruitment_status not null default 'open',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.applications (
  id uuid primary key default gen_random_uuid(),
  recruitment_post_id uuid not null references public.recruitment_posts(id) on delete cascade,
  applicant_id uuid not null references public.users(id) on delete cascade,
  message text,
  status public.application_status not null default 'pending',
  applied_at timestamptz not null default now(),
  reviewed_at timestamptz,
  unique(recruitment_post_id, applicant_id)
);

create table if not exists public.events (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  slug text unique,
  summary text,
  description text,
  event_type public.event_type_enum not null default 'other',
  event_mode public.event_mode_enum not null default 'in_person',
  visibility public.event_visibility_enum not null default 'campus',
  banner_url text,
  start_at timestamptz not null,
  end_at timestamptz not null,
  location text,
  meeting_link text,
  registration_type public.event_registration_type not null default 'registration_required',
  registration_flow public.event_registration_flow not null default 'auto_approval',
  registration_opens_at timestamptz,
  registration_closes_at timestamptz,
  max_participants integer,
  requires_geu_verification boolean not null default false,
  allow_waitlist boolean not null default true,
  auto_close boolean not null default true,
  status public.event_status_enum not null default 'draft',
  published_at timestamptz,
  created_by uuid references public.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (end_at > start_at)
);

create table if not exists public.event_forms (
  id uuid primary key default gen_random_uuid(),
  event_id uuid not null references public.events(id) on delete cascade,
  title text not null default 'Registration form',
  description text,
  form_schema jsonb not null,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(event_id)
);

create table if not exists public.event_registrations (
  id uuid primary key default gen_random_uuid(),
  event_id uuid not null references public.events(id) on delete cascade,
  user_id uuid not null references public.users(id) on delete cascade,
  status public.event_registration_status not null default 'pending',
  answers jsonb,
  submitted_at timestamptz not null default now(),
  reviewed_at timestamptz,
  reviewed_by uuid references public.users(id) on delete set null,
  cancellation_reason text,
  waitlist_position integer,
  unique(event_id, user_id)
);

create table if not exists public.event_polls (
  id uuid primary key default gen_random_uuid(),
  event_id uuid not null references public.events(id) on delete cascade,
  question text not null,
  description text,
  mode public.poll_mode_enum not null default 'single_choice',
  is_anonymous boolean not null default true,
  is_published boolean not null default false,
  opens_at timestamptz,
  closes_at timestamptz,
  created_by uuid references public.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.event_poll_options (
  id uuid primary key default gen_random_uuid(),
  poll_id uuid not null references public.event_polls(id) on delete cascade,
  label text not null,
  description text,
  sort_order integer not null default 0,
  created_at timestamptz not null default now()
);

create table if not exists public.event_poll_votes (
  id uuid primary key default gen_random_uuid(),
  poll_id uuid not null references public.event_polls(id) on delete cascade,
  option_id uuid not null references public.event_poll_options(id) on delete cascade,
  user_id uuid not null references public.users(id) on delete cascade,
  voted_at timestamptz not null default now(),
  unique(poll_id, option_id, user_id)
);

create table if not exists public.chatrooms (
  id uuid primary key default gen_random_uuid(),
  type public.chatroom_type not null,
  team_id uuid references public.teams(id) on delete cascade,
  recruitment_post_id uuid references public.recruitment_posts(id) on delete set null,
  name text,
  created_at timestamptz not null default now(),
  archived boolean not null default false
);

create table if not exists public.chatroom_members (
  id uuid primary key default gen_random_uuid(),
  chatroom_id uuid not null references public.chatrooms(id) on delete cascade,
  user_id uuid not null references public.users(id) on delete cascade,
  joined_at timestamptz not null default now(),
  last_read_at timestamptz not null default now(),
  unique(chatroom_id, user_id)
);

create table if not exists public.chatroom_roles (
  id uuid primary key default gen_random_uuid(),
  chatroom_id uuid not null references public.chatrooms(id) on delete cascade,
  user_id uuid not null references public.users(id) on delete cascade,
  role public.chatroom_role_type not null default 'member',
  can_post boolean not null default true,
  can_manage_members boolean not null default false,
  can_manage_messages boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(chatroom_id, user_id)
);

create table if not exists public.chatroom_mutes (
  id uuid primary key default gen_random_uuid(),
  chatroom_id uuid not null references public.chatrooms(id) on delete cascade,
  user_id uuid not null references public.users(id) on delete cascade,
  muted_until timestamptz,
  reason text,
  created_by uuid not null references public.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  unique(chatroom_id, user_id)
);

create table if not exists public.messages (
  id uuid primary key default gen_random_uuid(),
  chatroom_id uuid not null references public.chatrooms(id) on delete cascade,
  sender_id uuid not null references public.users(id) on delete cascade,
  content text not null,
  created_at timestamptz not null default now(),
  edited_at timestamptz,
  deleted boolean not null default false,
  reply_to_message_id uuid references public.messages(id) on delete set null,
  forwarded_from_message_id uuid references public.messages(id) on delete set null
);

create table if not exists public.message_reactions (
  id uuid primary key default gen_random_uuid(),
  message_id uuid not null references public.messages(id) on delete cascade,
  user_id uuid not null references public.users(id) on delete cascade,
  reaction text not null,
  created_at timestamptz not null default now(),
  unique(message_id, user_id, reaction)
);

create table if not exists public.message_reports (
  id uuid primary key default gen_random_uuid(),
  message_id uuid not null references public.messages(id) on delete cascade,
  reporter_id uuid not null references public.users(id) on delete cascade,
  reason text not null,
  created_at timestamptz not null default now(),
  status public.message_report_status not null default 'pending',
  reviewer_id uuid references public.users(id) on delete set null,
  reviewed_at timestamptz,
  decrypted_preview text
);

create table if not exists public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.users(id) on delete cascade,
  type public.notification_type not null,
  title text not null,
  message text not null,
  link text,
  read boolean not null default false,
  created_at timestamptz not null default now()
);

create table if not exists public.verification_otps (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.users(id) on delete cascade,
  email text not null,
  otp text not null,
  expires_at timestamptz not null,
  verified boolean not null default false,
  created_at timestamptz not null default now()
);

create table if not exists public.contacts (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references public.users(id) on delete cascade,
  contact_id uuid not null references public.users(id) on delete cascade,
  alias text,
  favorite boolean not null default false,
  created_at timestamptz not null default now(),
  unique(owner_id, contact_id),
  check (owner_id <> contact_id)
);

create table if not exists public.friend_requests (
  id uuid primary key default gen_random_uuid(),
  sender_id uuid not null references public.users(id) on delete cascade,
  receiver_id uuid not null references public.users(id) on delete cascade,
  status public.friend_request_status not null default 'pending',
  message text,
  created_at timestamptz not null default now(),
  responded_at timestamptz,
  unique(sender_id, receiver_id),
  check (sender_id <> receiver_id)
);

create table if not exists public.system_settings (
  key text primary key,
  category text not null default 'general',
  description text,
  value jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now(),
  updated_by uuid references public.users(id) on delete set null
);

-- ===== Indexes =====
create index if not exists idx_users_role on public.users(role);
create index if not exists idx_users_geu_verified on public.users(geu_verified);
create index if not exists idx_teams_leader on public.teams(leader_id);
create index if not exists idx_team_members_team on public.team_members(team_id);
create index if not exists idx_team_join_requests_team_status on public.team_join_requests(team_id, status);
create index if not exists idx_recruitment_posts_status on public.recruitment_posts(status);
create index if not exists idx_recruitment_posts_team on public.recruitment_posts(team_id);
create index if not exists idx_applications_post_status on public.applications(recruitment_post_id, status);
create index if not exists idx_events_status_dates on public.events(status, start_at, end_at);
create index if not exists idx_event_registrations_event_status on public.event_registrations(event_id, status);
create index if not exists idx_chatrooms_type on public.chatrooms(type);
create index if not exists idx_chatroom_members_user on public.chatroom_members(user_id);
create index if not exists idx_messages_chatroom_created on public.messages(chatroom_id, created_at desc);
create index if not exists idx_notifications_user_read on public.notifications(user_id, read, created_at desc);
create index if not exists idx_contacts_owner on public.contacts(owner_id);
create index if not exists idx_friend_requests_receiver_status on public.friend_requests(receiver_id, status);
create index if not exists idx_message_reports_status on public.message_reports(status, created_at desc);

-- ===== Helper functions =====
create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create or replace function public.is_staff(p_user_id uuid default auth.uid())
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.users u
    where u.id = p_user_id
      and u.role in ('moderator','super_admin','event_manager','god')
  );
$$;

create or replace function public.is_team_leader(p_team_id uuid, p_user_id uuid default auth.uid())
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.teams t
    where t.id = p_team_id and t.leader_id = p_user_id
  );
$$;

create or replace function public.is_chatroom_member(
  p_chatroom_id uuid,
  p_user_id uuid default auth.uid()
)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.chatroom_members cm
    where cm.chatroom_id = p_chatroom_id
      and cm.user_id = p_user_id
  );
$$;

create or replace function public.sync_team_member_count()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  target_team_id uuid;
  cnt integer;
  cap integer;
begin
  target_team_id := coalesce(new.team_id, old.team_id);
  if target_team_id is null then
    return coalesce(new, old);
  end if;

  select count(*)::integer into cnt
  from public.team_members
  where team_id = target_team_id;

  select max_size into cap
  from public.teams
  where id = target_team_id;

  update public.teams
  set member_count = cnt,
      is_full = (cnt >= coalesce(cap, 4)),
      updated_at = now()
  where id = target_team_id;

  return coalesce(new, old);
end;
$$;

create or replace function public.handle_new_auth_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_name text;
begin
  v_name := coalesce(new.raw_user_meta_data ->> 'name', split_part(new.email, '@', 1), 'User');

  insert into public.users (id, email, name)
  values (new.id, new.email, v_name)
  on conflict (id) do update set
    email = excluded.email,
    name = coalesce(public.users.name, excluded.name),
    updated_at = now();

  return new;
end;
$$;

-- ===== Business RPC functions =====
create or replace function public.create_notification(
  target_user uuid,
  notif_type text,
  notif_title text,
  notif_message text,
  notif_link text default null
)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.notifications (user_id, type, title, message, link, read)
  values (target_user, notif_type::public.notification_type, notif_title, notif_message, notif_link, false);
end;
$$;

create or replace function public.mark_expired_recruitments()
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  update public.recruitment_posts
  set status = 'archived',
      updated_at = now()
  where status = 'open'
    and expires_at is not null
    and expires_at <= now();
end;
$$;

create or replace function public.ensure_dm_chatroom(partner_id uuid)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user_id uuid := auth.uid();
  v_chatroom_id uuid;
begin
  if v_user_id is null then
    raise exception 'Authentication required';
  end if;

  if partner_id is null or partner_id = v_user_id then
    raise exception 'Invalid partner';
  end if;

  select c.id
  into v_chatroom_id
  from public.chatrooms c
  join public.chatroom_members m1 on m1.chatroom_id = c.id and m1.user_id = v_user_id
  join public.chatroom_members m2 on m2.chatroom_id = c.id and m2.user_id = partner_id
  where c.type = 'dm'
  order by c.created_at asc
  limit 1;

  if v_chatroom_id is null then
    insert into public.chatrooms(type, name, archived)
    values ('dm', null, false)
    returning id into v_chatroom_id;

    insert into public.chatroom_members(chatroom_id, user_id)
    values (v_chatroom_id, v_user_id), (v_chatroom_id, partner_id)
    on conflict do nothing;

    insert into public.chatroom_roles(chatroom_id, user_id, role, can_post, can_manage_members, can_manage_messages)
    values
      (v_chatroom_id, v_user_id, 'member', true, false, false),
      (v_chatroom_id, partner_id, 'member', true, false, false)
    on conflict (chatroom_id, user_id) do update
      set can_post = excluded.can_post,
          updated_at = now();
  end if;

  return v_chatroom_id;
end;
$$;

create or replace function public.create_group_chatroom(
  p_name text default null,
  p_participants uuid[] default '{}'
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_owner uuid := auth.uid();
  v_chatroom_id uuid;
  v_pid uuid;
begin
  if v_owner is null then
    raise exception 'Authentication required';
  end if;

  insert into public.chatrooms(type, name, archived)
  values ('group', nullif(trim(coalesce(p_name, '')), ''), false)
  returning id into v_chatroom_id;

  insert into public.chatroom_members(chatroom_id, user_id)
  values (v_chatroom_id, v_owner)
  on conflict do nothing;

  insert into public.chatroom_roles(chatroom_id, user_id, role, can_post, can_manage_members, can_manage_messages)
  values (v_chatroom_id, v_owner, 'owner', true, true, true)
  on conflict (chatroom_id, user_id) do update
    set role = excluded.role,
        can_manage_members = true,
        can_manage_messages = true,
        updated_at = now();

  foreach v_pid in array coalesce(p_participants, '{}') loop
    if v_pid is not null and v_pid <> v_owner then
      insert into public.chatroom_members(chatroom_id, user_id)
      values (v_chatroom_id, v_pid)
      on conflict do nothing;

      insert into public.chatroom_roles(chatroom_id, user_id, role, can_post, can_manage_members, can_manage_messages)
      values (v_chatroom_id, v_pid, 'member', true, false, false)
      on conflict (chatroom_id, user_id) do update
        set can_post = excluded.can_post,
            updated_at = now();
    end if;
  end loop;

  return v_chatroom_id;
end;
$$;

create or replace function public.get_chatroom_member_profiles(p_chatroom_ids uuid[])
returns table (
  chatroom_id uuid,
  user_id uuid,
  role public.chatroom_role_type,
  can_post boolean,
  can_manage_members boolean,
  can_manage_messages boolean,
  muted_until timestamptz,
  name text,
  email text,
  avatar text
)
language sql
security definer
set search_path = public
as $$
  select
    cm.chatroom_id,
    cm.user_id,
    cr.role,
    coalesce(cr.can_post, true) as can_post,
    coalesce(cr.can_manage_members, false) as can_manage_members,
    coalesce(cr.can_manage_messages, false) as can_manage_messages,
    mute.muted_until,
    u.name,
    u.email,
    u.profile_picture_url as avatar
  from public.chatroom_members cm
  join public.users u on u.id = cm.user_id
  left join public.chatroom_roles cr
    on cr.chatroom_id = cm.chatroom_id and cr.user_id = cm.user_id
  left join public.chatroom_mutes mute
    on mute.chatroom_id = cm.chatroom_id and mute.user_id = cm.user_id
  where cm.chatroom_id = any(coalesce(p_chatroom_ids, '{}'))
    and exists (
      select 1
      from public.chatroom_members me
      where me.chatroom_id = cm.chatroom_id
        and me.user_id = auth.uid()
    );
$$;

create or replace function public.get_user_conversations(p_user_id uuid)
returns table (
  chatroom_id uuid,
  chat_type public.chatroom_type,
  chat_name text,
  partner_id uuid,
  partner_name text,
  partner_email text,
  partner_avatar text,
  last_message_id uuid,
  last_message_sender_id uuid,
  last_message_content text,
  last_message_created_at timestamptz,
  unread_count bigint
)
language sql
security definer
set search_path = public
as $$
  with my_rooms as (
    select cm.chatroom_id, cm.last_read_at
    from public.chatroom_members cm
    where cm.user_id = p_user_id
  ),
  latest_message as (
    select distinct on (m.chatroom_id)
      m.chatroom_id,
      m.id,
      m.sender_id,
      m.content,
      m.created_at
    from public.messages m
    order by m.chatroom_id, m.created_at desc
  ),
  unread as (
    select m.chatroom_id, count(*)::bigint as unread_count
    from public.messages m
    join my_rooms mr on mr.chatroom_id = m.chatroom_id
    where m.created_at > coalesce(mr.last_read_at, 'epoch'::timestamptz)
      and m.sender_id <> p_user_id
    group by m.chatroom_id
  ),
  partner as (
    select
      cm.chatroom_id,
      u.id as partner_id,
      u.name as partner_name,
      u.email as partner_email,
      u.profile_picture_url as partner_avatar
    from public.chatroom_members cm
    join public.users u on u.id = cm.user_id
    join public.chatrooms c on c.id = cm.chatroom_id and c.type = 'dm'
    where cm.user_id <> p_user_id
  )
  select
    c.id as chatroom_id,
    c.type as chat_type,
    c.name as chat_name,
    p.partner_id,
    p.partner_name,
    p.partner_email,
    p.partner_avatar,
    lm.id as last_message_id,
    lm.sender_id as last_message_sender_id,
    lm.content as last_message_content,
    lm.created_at as last_message_created_at,
    coalesce(u.unread_count, 0) as unread_count
  from my_rooms mr
  join public.chatrooms c on c.id = mr.chatroom_id
  left join latest_message lm on lm.chatroom_id = c.id
  left join unread u on u.chatroom_id = c.id
  left join partner p on p.chatroom_id = c.id
  where c.archived = false
  order by coalesce(lm.created_at, c.created_at) desc;
$$;

create or replace function public.remove_contact_pair(friend_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_me uuid := auth.uid();
begin
  if v_me is null then
    raise exception 'Authentication required';
  end if;

  delete from public.contacts
  where (owner_id = v_me and contact_id = friend_id)
     or (owner_id = friend_id and contact_id = v_me);

  update public.friend_requests
  set status = 'blocked', responded_at = now()
  where (sender_id = v_me and receiver_id = friend_id)
     or (sender_id = friend_id and receiver_id = v_me);
end;
$$;

create or replace function public.delete_chatroom(p_chatroom_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if auth.uid() is null then
    raise exception 'Authentication required';
  end if;

  if not exists (
    select 1
    from public.chatroom_roles cr
    where cr.chatroom_id = p_chatroom_id
      and cr.user_id = auth.uid()
      and cr.can_manage_members = true
  ) and not public.is_staff(auth.uid()) then
    raise exception 'Not authorized to delete chatroom';
  end if;

  delete from public.chatrooms where id = p_chatroom_id;
end;
$$;

create or replace function public.admin_set_user_role(p_user_id uuid, p_role public.user_role)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if not public.is_staff(auth.uid()) then
    raise exception 'Only staff can update user roles';
  end if;

  update public.users
  set role = p_role,
      updated_at = now()
  where id = p_user_id;
end;
$$;

create or replace function public.admin_set_user_ban(p_user_id uuid, p_is_banned boolean)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if not public.is_staff(auth.uid()) then
    raise exception 'Only staff can ban users';
  end if;

  update public.users
  set is_banned = p_is_banned,
      updated_at = now()
  where id = p_user_id;
end;
$$;

create or replace function public.admin_set_user_verification(
  p_user_id uuid,
  p_verified boolean,
  p_geu_email text default null
)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if not public.is_staff(auth.uid()) then
    raise exception 'Only staff can verify users';
  end if;

  update public.users
  set geu_verified = p_verified,
      geu_email = case when p_verified then lower(p_geu_email) else null end,
      updated_at = now()
  where id = p_user_id;
end;
$$;

create or replace function public.admin_delete_user(p_user_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if not public.is_staff(auth.uid()) then
    raise exception 'Only staff can delete users';
  end if;

  delete from auth.users where id = p_user_id;
end;
$$;

create or replace function public.admin_delete_team(p_team_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if not public.is_staff(auth.uid()) then
    raise exception 'Only staff can delete teams';
  end if;

  delete from public.teams where id = p_team_id;
end;
$$;

create or replace function public.admin_create_user(
  p_email text,
  p_name text default null,
  p_role public.user_role default 'student',
  p_section text default '',
  p_year integer default 1,
  p_temporary_password text default null
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_id uuid := gen_random_uuid();
  v_password text := coalesce(nullif(p_temporary_password, ''), substr(encode(gen_random_bytes(12), 'base64'), 1, 12));
begin
  if not public.is_staff(auth.uid()) then
    raise exception 'Only staff can create users';
  end if;

  insert into auth.users (
    id,
    instance_id,
    aud,
    role,
    email,
    encrypted_password,
    email_confirmed_at,
    raw_app_meta_data,
    raw_user_meta_data,
    created_at,
    updated_at,
    confirmation_token,
    recovery_token,
    email_change_token_new,
    email_change
  )
  values (
    v_id,
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    lower(trim(p_email)),
    crypt(v_password, gen_salt('bf')),
    now(),
    jsonb_build_object('provider', 'email', 'providers', array['email'], 'role', p_role::text),
    jsonb_build_object('name', coalesce(nullif(trim(p_name), ''), split_part(lower(trim(p_email)), '@', 1))),
    now(),
    now(),
    '',
    '',
    '',
    ''
  );

  insert into public.users (id, email, name, role, section, year)
  values (
    v_id,
    lower(trim(p_email)),
    coalesce(nullif(trim(p_name), ''), split_part(lower(trim(p_email)), '@', 1)),
    p_role,
    upper(coalesce(trim(p_section), '')),
    greatest(1, least(4, p_year))
  )
  on conflict (id) do update
    set role = excluded.role,
        section = excluded.section,
        year = excluded.year,
        updated_at = now();

  return v_id;
end;
$$;

create or replace function public.delete_user_account()
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then
    raise exception 'Authentication required';
  end if;

  delete from auth.users where id = v_uid;
end;
$$;

create or replace function public.schedule_account_deactivation()
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if auth.uid() is null then
    raise exception 'Authentication required';
  end if;

  update public.users
  set is_banned = true,
      updated_at = now()
  where id = auth.uid();
end;
$$;

-- ===== Triggers =====
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
after insert on auth.users
for each row execute function public.handle_new_auth_user();

drop trigger if exists trg_users_updated_at on public.users;
create trigger trg_users_updated_at before update on public.users
for each row execute function public.set_updated_at();

drop trigger if exists trg_teams_updated_at on public.teams;
create trigger trg_teams_updated_at before update on public.teams
for each row execute function public.set_updated_at();

drop trigger if exists trg_recruitment_posts_updated_at on public.recruitment_posts;
create trigger trg_recruitment_posts_updated_at before update on public.recruitment_posts
for each row execute function public.set_updated_at();

drop trigger if exists trg_events_updated_at on public.events;
create trigger trg_events_updated_at before update on public.events
for each row execute function public.set_updated_at();

drop trigger if exists trg_event_forms_updated_at on public.event_forms;
create trigger trg_event_forms_updated_at before update on public.event_forms
for each row execute function public.set_updated_at();

drop trigger if exists trg_event_polls_updated_at on public.event_polls;
create trigger trg_event_polls_updated_at before update on public.event_polls
for each row execute function public.set_updated_at();

drop trigger if exists trg_chatroom_roles_updated_at on public.chatroom_roles;
create trigger trg_chatroom_roles_updated_at before update on public.chatroom_roles
for each row execute function public.set_updated_at();

drop trigger if exists trg_system_settings_updated_at on public.system_settings;
create trigger trg_system_settings_updated_at before update on public.system_settings
for each row execute function public.set_updated_at();

drop trigger if exists trg_team_members_sync_after_insert on public.team_members;
create trigger trg_team_members_sync_after_insert
after insert on public.team_members
for each row execute function public.sync_team_member_count();

drop trigger if exists trg_team_members_sync_after_delete on public.team_members;
create trigger trg_team_members_sync_after_delete
after delete on public.team_members
for each row execute function public.sync_team_member_count();

-- ===== Realtime publication safety =====
do $$
begin
  begin
    alter publication supabase_realtime add table
      public.users,
      public.teams,
      public.team_members,
      public.team_join_requests,
      public.recruitment_posts,
      public.applications,
      public.chatrooms,
      public.chatroom_members,
      public.chatroom_roles,
      public.chatroom_mutes,
      public.messages,
      public.message_reactions,
      public.notifications,
      public.friend_requests,
      public.contacts,
      public.message_reports,
      public.events,
      public.event_forms,
      public.event_registrations,
      public.event_polls,
      public.event_poll_options,
      public.event_poll_votes,
      public.system_settings,
      public.verification_otps;
  exception when duplicate_object then
    null;
  end;
end $$;

-- ===== RLS =====
alter table public.users enable row level security;
alter table public.teams enable row level security;
alter table public.team_members enable row level security;
alter table public.team_join_requests enable row level security;
alter table public.recruitment_posts enable row level security;
alter table public.applications enable row level security;
alter table public.events enable row level security;
alter table public.event_forms enable row level security;
alter table public.event_registrations enable row level security;
alter table public.event_polls enable row level security;
alter table public.event_poll_options enable row level security;
alter table public.event_poll_votes enable row level security;
alter table public.chatrooms enable row level security;
alter table public.chatroom_members enable row level security;
alter table public.chatroom_roles enable row level security;
alter table public.chatroom_mutes enable row level security;
alter table public.messages enable row level security;
alter table public.message_reactions enable row level security;
alter table public.message_reports enable row level security;
alter table public.notifications enable row level security;
alter table public.verification_otps enable row level security;
alter table public.contacts enable row level security;
alter table public.friend_requests enable row level security;
alter table public.system_settings enable row level security;

-- users policies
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

-- teams policies
drop policy if exists teams_select on public.teams;
create policy teams_select on public.teams for select to authenticated using (true);

drop policy if exists teams_insert on public.teams;
create policy teams_insert on public.teams for insert to authenticated
with check (auth.uid() = leader_id or public.is_staff(auth.uid()));

drop policy if exists teams_update on public.teams;
create policy teams_update on public.teams for update to authenticated
using (auth.uid() = leader_id or public.is_staff(auth.uid()))
with check (auth.uid() = leader_id or public.is_staff(auth.uid()));

drop policy if exists teams_delete on public.teams;
create policy teams_delete on public.teams for delete to authenticated
using (auth.uid() = leader_id or public.is_staff(auth.uid()));

-- team_members policies
drop policy if exists team_members_select on public.team_members;
create policy team_members_select on public.team_members for select to authenticated using (true);

drop policy if exists team_members_insert on public.team_members;
create policy team_members_insert on public.team_members for insert to authenticated
with check (
  auth.uid() = user_id
  or public.is_team_leader(team_id, auth.uid())
  or public.is_staff(auth.uid())
);

drop policy if exists team_members_delete on public.team_members;
create policy team_members_delete on public.team_members for delete to authenticated
using (
  auth.uid() = user_id
  or public.is_team_leader(team_id, auth.uid())
  or public.is_staff(auth.uid())
);

-- team_join_requests policies
drop policy if exists join_requests_select on public.team_join_requests;
create policy join_requests_select on public.team_join_requests for select to authenticated
using (
  auth.uid() = requester_id
  or public.is_team_leader(team_id, auth.uid())
  or public.is_staff(auth.uid())
);

drop policy if exists join_requests_insert on public.team_join_requests;
create policy join_requests_insert on public.team_join_requests for insert to authenticated
with check (auth.uid() = requester_id);

drop policy if exists join_requests_update on public.team_join_requests;
create policy join_requests_update on public.team_join_requests for update to authenticated
using (
  auth.uid() = requester_id
  or public.is_team_leader(team_id, auth.uid())
  or public.is_staff(auth.uid())
)
with check (
  auth.uid() = requester_id
  or public.is_team_leader(team_id, auth.uid())
  or public.is_staff(auth.uid())
);

-- recruitment policies
drop policy if exists recruitment_select on public.recruitment_posts;
create policy recruitment_select on public.recruitment_posts for select to authenticated using (true);

drop policy if exists recruitment_insert on public.recruitment_posts;
create policy recruitment_insert on public.recruitment_posts for insert to authenticated
with check (
  auth.uid() = posted_by
  and (
    public.is_team_leader(team_id, auth.uid())
    or public.is_staff(auth.uid())
  )
);

drop policy if exists recruitment_update on public.recruitment_posts;
create policy recruitment_update on public.recruitment_posts for update to authenticated
using (
  auth.uid() = posted_by
  or public.is_team_leader(team_id, auth.uid())
  or public.is_staff(auth.uid())
)
with check (
  auth.uid() = posted_by
  or public.is_team_leader(team_id, auth.uid())
  or public.is_staff(auth.uid())
);

drop policy if exists recruitment_delete on public.recruitment_posts;
create policy recruitment_delete on public.recruitment_posts for delete to authenticated
using (
  auth.uid() = posted_by
  or public.is_team_leader(team_id, auth.uid())
  or public.is_staff(auth.uid())
);

-- applications policies
drop policy if exists applications_select on public.applications;
create policy applications_select on public.applications for select to authenticated
using (
  auth.uid() = applicant_id
  or exists (
    select 1
    from public.recruitment_posts rp
    where rp.id = recruitment_post_id
      and (rp.posted_by = auth.uid() or public.is_team_leader(rp.team_id, auth.uid()))
  )
  or public.is_staff(auth.uid())
);

drop policy if exists applications_insert on public.applications;
create policy applications_insert on public.applications for insert to authenticated
with check (auth.uid() = applicant_id);

drop policy if exists applications_update on public.applications;
create policy applications_update on public.applications for update to authenticated
using (
  exists (
    select 1
    from public.recruitment_posts rp
    where rp.id = recruitment_post_id
      and (rp.posted_by = auth.uid() or public.is_team_leader(rp.team_id, auth.uid()))
  )
  or public.is_staff(auth.uid())
)
with check (
  exists (
    select 1
    from public.recruitment_posts rp
    where rp.id = recruitment_post_id
      and (rp.posted_by = auth.uid() or public.is_team_leader(rp.team_id, auth.uid()))
  )
  or public.is_staff(auth.uid())
);

drop policy if exists applications_delete on public.applications;
create policy applications_delete on public.applications for delete to authenticated
using (
  auth.uid() = applicant_id
  or public.is_staff(auth.uid())
);

-- event policies
drop policy if exists events_select on public.events;
create policy events_select on public.events for select to authenticated using (true);

drop policy if exists events_write on public.events;
create policy events_write on public.events for all to authenticated
using (public.is_staff(auth.uid()))
with check (public.is_staff(auth.uid()));

drop policy if exists event_forms_select on public.event_forms;
create policy event_forms_select on public.event_forms for select to authenticated using (true);

drop policy if exists event_forms_write on public.event_forms;
create policy event_forms_write on public.event_forms for all to authenticated
using (public.is_staff(auth.uid()))
with check (public.is_staff(auth.uid()));

drop policy if exists event_registrations_select on public.event_registrations;
create policy event_registrations_select on public.event_registrations for select to authenticated
using (auth.uid() = user_id or public.is_staff(auth.uid()));

drop policy if exists event_registrations_insert on public.event_registrations;
create policy event_registrations_insert on public.event_registrations for insert to authenticated
with check (auth.uid() = user_id or public.is_staff(auth.uid()));

drop policy if exists event_registrations_update on public.event_registrations;
create policy event_registrations_update on public.event_registrations for update to authenticated
using (auth.uid() = user_id or public.is_staff(auth.uid()))
with check (auth.uid() = user_id or public.is_staff(auth.uid()));

drop policy if exists event_polls_select on public.event_polls;
create policy event_polls_select on public.event_polls for select to authenticated using (true);

drop policy if exists event_polls_write on public.event_polls;
create policy event_polls_write on public.event_polls for all to authenticated
using (public.is_staff(auth.uid()))
with check (public.is_staff(auth.uid()));

drop policy if exists event_poll_options_select on public.event_poll_options;
create policy event_poll_options_select on public.event_poll_options for select to authenticated using (true);

drop policy if exists event_poll_options_write on public.event_poll_options;
create policy event_poll_options_write on public.event_poll_options for all to authenticated
using (public.is_staff(auth.uid()))
with check (public.is_staff(auth.uid()));

drop policy if exists event_poll_votes_select on public.event_poll_votes;
create policy event_poll_votes_select on public.event_poll_votes for select to authenticated using (true);

drop policy if exists event_poll_votes_insert on public.event_poll_votes;
create policy event_poll_votes_insert on public.event_poll_votes for insert to authenticated
with check (auth.uid() = user_id or public.is_staff(auth.uid()));

drop policy if exists event_poll_votes_delete on public.event_poll_votes;
create policy event_poll_votes_delete on public.event_poll_votes for delete to authenticated
using (auth.uid() = user_id or public.is_staff(auth.uid()));

-- chat policies
drop policy if exists chatrooms_select on public.chatrooms;
create policy chatrooms_select on public.chatrooms for select to authenticated
using (
  public.is_chatroom_member(id, auth.uid())
  or public.is_staff(auth.uid())
);

drop policy if exists chatrooms_insert on public.chatrooms;
create policy chatrooms_insert on public.chatrooms for insert to authenticated
with check (true);

drop policy if exists chatrooms_update on public.chatrooms;
create policy chatrooms_update on public.chatrooms for update to authenticated
using (
  public.is_staff(auth.uid())
  or exists (
    select 1 from public.chatroom_roles cr
    where cr.chatroom_id = id and cr.user_id = auth.uid() and cr.can_manage_members = true
  )
)
with check (
  public.is_staff(auth.uid())
  or exists (
    select 1 from public.chatroom_roles cr
    where cr.chatroom_id = id and cr.user_id = auth.uid() and cr.can_manage_members = true
  )
);

drop policy if exists chatrooms_delete on public.chatrooms;
create policy chatrooms_delete on public.chatrooms for delete to authenticated
using (public.is_staff(auth.uid()));

drop policy if exists chatroom_members_select on public.chatroom_members;
create policy chatroom_members_select on public.chatroom_members for select to authenticated
using (
  user_id = auth.uid()
  or public.is_chatroom_member(chatroom_id, auth.uid())
  or public.is_staff(auth.uid())
);

drop policy if exists chatroom_members_insert on public.chatroom_members;
create policy chatroom_members_insert on public.chatroom_members for insert to authenticated
with check (true);

drop policy if exists chatroom_members_delete on public.chatroom_members;
create policy chatroom_members_delete on public.chatroom_members for delete to authenticated
using (
  user_id = auth.uid()
  or public.is_staff(auth.uid())
  or exists (
    select 1 from public.chatroom_roles cr
    where cr.chatroom_id = chatroom_id
      and cr.user_id = auth.uid()
      and cr.can_manage_members = true
  )
);

drop policy if exists chatroom_roles_select on public.chatroom_roles;
create policy chatroom_roles_select on public.chatroom_roles for select to authenticated
using (
  user_id = auth.uid()
  or public.is_chatroom_member(chatroom_id, auth.uid())
  or public.is_staff(auth.uid())
);

drop policy if exists chatroom_roles_write on public.chatroom_roles;
create policy chatroom_roles_write on public.chatroom_roles for all to authenticated
using (
  public.is_staff(auth.uid())
  or user_id = auth.uid()
  or exists (
    select 1 from public.chatroom_roles me
    where me.chatroom_id = chatroom_id and me.user_id = auth.uid() and me.can_manage_members = true
  )
)
with check (
  public.is_staff(auth.uid())
  or user_id = auth.uid()
  or exists (
    select 1 from public.chatroom_roles me
    where me.chatroom_id = chatroom_id and me.user_id = auth.uid() and me.can_manage_members = true
  )
);

drop policy if exists chatroom_mutes_select on public.chatroom_mutes;
create policy chatroom_mutes_select on public.chatroom_mutes for select to authenticated
using (
  user_id = auth.uid()
  or public.is_chatroom_member(chatroom_id, auth.uid())
  or public.is_staff(auth.uid())
);

drop policy if exists chatroom_mutes_write on public.chatroom_mutes;
create policy chatroom_mutes_write on public.chatroom_mutes for all to authenticated
using (
  public.is_staff(auth.uid())
  or exists (
    select 1 from public.chatroom_roles me
    where me.chatroom_id = chatroom_id and me.user_id = auth.uid() and me.can_manage_members = true
  )
)
with check (
  public.is_staff(auth.uid())
  or exists (
    select 1 from public.chatroom_roles me
    where me.chatroom_id = chatroom_id and me.user_id = auth.uid() and me.can_manage_members = true
  )
);

drop policy if exists messages_select on public.messages;
create policy messages_select on public.messages for select to authenticated
using (
  public.is_chatroom_member(messages.chatroom_id, auth.uid())
  or public.is_staff(auth.uid())
);

drop policy if exists messages_insert on public.messages;
create policy messages_insert on public.messages for insert to authenticated
with check (
  sender_id = auth.uid()
  and (
    public.is_chatroom_member(messages.chatroom_id, auth.uid())
    or public.is_staff(auth.uid())
  )
);

drop policy if exists messages_update on public.messages;
create policy messages_update on public.messages for update to authenticated
using (sender_id = auth.uid() or public.is_staff(auth.uid()))
with check (sender_id = auth.uid() or public.is_staff(auth.uid()));

drop policy if exists messages_delete on public.messages;
create policy messages_delete on public.messages for delete to authenticated
using (sender_id = auth.uid() or public.is_staff(auth.uid()));

drop policy if exists message_reactions_select on public.message_reactions;
create policy message_reactions_select on public.message_reactions for select to authenticated
using (true);

drop policy if exists message_reactions_insert on public.message_reactions;
create policy message_reactions_insert on public.message_reactions for insert to authenticated
with check (user_id = auth.uid());

drop policy if exists message_reactions_delete on public.message_reactions;
create policy message_reactions_delete on public.message_reactions for delete to authenticated
using (user_id = auth.uid() or public.is_staff(auth.uid()));

drop policy if exists message_reports_select on public.message_reports;
create policy message_reports_select on public.message_reports for select to authenticated
using (reporter_id = auth.uid() or public.is_staff(auth.uid()));

drop policy if exists message_reports_insert on public.message_reports;
create policy message_reports_insert on public.message_reports for insert to authenticated
with check (reporter_id = auth.uid());

drop policy if exists message_reports_update on public.message_reports;
create policy message_reports_update on public.message_reports for update to authenticated
using (public.is_staff(auth.uid()))
with check (public.is_staff(auth.uid()));

-- notifications policies
drop policy if exists notifications_select on public.notifications;
create policy notifications_select on public.notifications for select to authenticated
using (user_id = auth.uid() or public.is_staff(auth.uid()));

drop policy if exists notifications_insert on public.notifications;
create policy notifications_insert on public.notifications for insert to authenticated
with check (user_id = auth.uid() or public.is_staff(auth.uid()));

drop policy if exists notifications_update on public.notifications;
create policy notifications_update on public.notifications for update to authenticated
using (user_id = auth.uid() or public.is_staff(auth.uid()))
with check (user_id = auth.uid() or public.is_staff(auth.uid()));

-- verification_otps policies
drop policy if exists verification_otps_select on public.verification_otps;
create policy verification_otps_select on public.verification_otps for select to authenticated
using (user_id = auth.uid() or public.is_staff(auth.uid()));

drop policy if exists verification_otps_insert on public.verification_otps;
create policy verification_otps_insert on public.verification_otps for insert to authenticated
with check (user_id = auth.uid() or public.is_staff(auth.uid()));

drop policy if exists verification_otps_update on public.verification_otps;
create policy verification_otps_update on public.verification_otps for update to authenticated
using (user_id = auth.uid() or public.is_staff(auth.uid()))
with check (user_id = auth.uid() or public.is_staff(auth.uid()));

-- contacts policies
drop policy if exists contacts_select on public.contacts;
create policy contacts_select on public.contacts for select to authenticated
using (owner_id = auth.uid() or contact_id = auth.uid() or public.is_staff(auth.uid()));

drop policy if exists contacts_insert on public.contacts;
create policy contacts_insert on public.contacts for insert to authenticated
with check (owner_id = auth.uid() or public.is_staff(auth.uid()));

drop policy if exists contacts_delete on public.contacts;
create policy contacts_delete on public.contacts for delete to authenticated
using (owner_id = auth.uid() or public.is_staff(auth.uid()));

-- friend_requests policies
drop policy if exists friend_requests_select on public.friend_requests;
create policy friend_requests_select on public.friend_requests for select to authenticated
using (sender_id = auth.uid() or receiver_id = auth.uid() or public.is_staff(auth.uid()));

drop policy if exists friend_requests_insert on public.friend_requests;
create policy friend_requests_insert on public.friend_requests for insert to authenticated
with check (sender_id = auth.uid());

drop policy if exists friend_requests_update on public.friend_requests;
create policy friend_requests_update on public.friend_requests for update to authenticated
using (sender_id = auth.uid() or receiver_id = auth.uid() or public.is_staff(auth.uid()))
with check (sender_id = auth.uid() or receiver_id = auth.uid() or public.is_staff(auth.uid()));

drop policy if exists friend_requests_delete on public.friend_requests;
create policy friend_requests_delete on public.friend_requests for delete to authenticated
using (sender_id = auth.uid() or receiver_id = auth.uid() or public.is_staff(auth.uid()));

-- system_settings policies
drop policy if exists system_settings_select on public.system_settings;
create policy system_settings_select on public.system_settings for select to authenticated using (true);

drop policy if exists system_settings_write on public.system_settings;
create policy system_settings_write on public.system_settings for all to authenticated
using (public.is_staff(auth.uid()))
with check (public.is_staff(auth.uid()));

-- ===== Storage bucket (profile pictures) =====
insert into storage.buckets (id, name, public)
values ('profile-pictures', 'profile-pictures', true)
on conflict (id) do nothing;

drop policy if exists profile_pictures_select on storage.objects;
create policy profile_pictures_select on storage.objects
for select to public
using (bucket_id = 'profile-pictures');

drop policy if exists profile_pictures_insert on storage.objects;
create policy profile_pictures_insert on storage.objects
for insert to authenticated
with check (
  bucket_id = 'profile-pictures'
  and (storage.foldername(name))[1] = auth.uid()::text
);

drop policy if exists profile_pictures_update on storage.objects;
create policy profile_pictures_update on storage.objects
for update to authenticated
using (
  bucket_id = 'profile-pictures'
  and (storage.foldername(name))[1] = auth.uid()::text
)
with check (
  bucket_id = 'profile-pictures'
  and (storage.foldername(name))[1] = auth.uid()::text
);

drop policy if exists profile_pictures_delete on storage.objects;
create policy profile_pictures_delete on storage.objects
for delete to authenticated
using (
  bucket_id = 'profile-pictures'
  and (storage.foldername(name))[1] = auth.uid()::text
);

commit;
