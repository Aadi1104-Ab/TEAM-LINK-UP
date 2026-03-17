-- Fix: infinite recursion in RLS policy for public.chatroom_members
-- Run this in Supabase SQL Editor

begin;

-- Helper function evaluated without recursive RLS on chatroom_members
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

-- Recreate problematic policies on chatroom_members without self-recursive subquery
alter table public.chatrooms enable row level security;
drop policy if exists chatrooms_select on public.chatrooms;
create policy chatrooms_select on public.chatrooms
for select to authenticated
using (
  public.is_chatroom_member(id, auth.uid())
  or public.is_staff(auth.uid())
);

alter table public.chatroom_members enable row level security;

drop policy if exists chatroom_members_select on public.chatroom_members;
create policy chatroom_members_select on public.chatroom_members
for select to authenticated
using (
  user_id = auth.uid()
  or public.is_chatroom_member(chatroom_id, auth.uid())
  or public.is_staff(auth.uid())
);

drop policy if exists chatroom_members_insert on public.chatroom_members;
create policy chatroom_members_insert on public.chatroom_members
for insert to authenticated
with check (
  user_id = auth.uid()
  or public.is_staff(auth.uid())
  or exists (
    select 1
    from public.chatroom_roles cr
    where cr.chatroom_id = chatroom_id
      and cr.user_id = auth.uid()
      and cr.can_manage_members = true
  )
);

drop policy if exists chatroom_members_delete on public.chatroom_members;
create policy chatroom_members_delete on public.chatroom_members
for delete to authenticated
using (
  user_id = auth.uid()
  or public.is_staff(auth.uid())
  or exists (
    select 1
    from public.chatroom_roles cr
    where cr.chatroom_id = chatroom_id
      and cr.user_id = auth.uid()
      and cr.can_manage_members = true
  )
);

-- Optional hardening: avoid similar recursion via chatroom_members in related table policies
alter table public.chatroom_roles enable row level security;
drop policy if exists chatroom_roles_select on public.chatroom_roles;
create policy chatroom_roles_select on public.chatroom_roles
for select to authenticated
using (
  user_id = auth.uid()
  or public.is_chatroom_member(chatroom_id, auth.uid())
  or public.is_staff(auth.uid())
);

alter table public.chatroom_mutes enable row level security;
drop policy if exists chatroom_mutes_select on public.chatroom_mutes;
create policy chatroom_mutes_select on public.chatroom_mutes
for select to authenticated
using (
  user_id = auth.uid()
  or public.is_chatroom_member(chatroom_id, auth.uid())
  or public.is_staff(auth.uid())
);

alter table public.messages enable row level security;
drop policy if exists messages_select on public.messages;
create policy messages_select on public.messages
for select to authenticated
using (
  public.is_chatroom_member(messages.chatroom_id, auth.uid())
  or public.is_staff(auth.uid())
);

drop policy if exists messages_insert on public.messages;
create policy messages_insert on public.messages
for insert to authenticated
with check (
  sender_id = auth.uid()
  and (
    public.is_chatroom_member(messages.chatroom_id, auth.uid())
    or public.is_staff(auth.uid())
  )
);

commit;
