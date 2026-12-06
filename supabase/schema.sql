-- ============================================================
-- Peach Jhanaya's 7th Birthday — RSVP & Fairy Wish schema
-- Project: gondvotkmnmepwwumnlz
-- Run this in Supabase Dashboard -> SQL Editor -> New query
-- ============================================================

create extension if not exists pgcrypto;

-- ------------------------------------------------------------
-- RSVP table (one row per RSVP submission)
-- Stores the guest name, attendance, number of guests and wish.
-- ------------------------------------------------------------
create table if not exists public.rsvps (
  id                uuid primary key default gen_random_uuid(),
  guest_name        text not null
                    check (char_length(btrim(guest_name)) between 1 and 120),
  attendance_status text not null default 'Joyfully Attending'
                    check (attendance_status in ('Joyfully Attending', 'Sending Fairy Wishes')),
  guest_count       integer not null default 1
                    check (guest_count between 1 and 20),
  birthday_wish     text
                    check (birthday_wish is null or char_length(birthday_wish) <= 1000),
  created_at        timestamptz not null default now()
);

create index if not exists rsvps_created_at_idx on public.rsvps (created_at desc);

-- ------------------------------------------------------------
-- Row Level Security: public site can insert + read, nothing else
-- ------------------------------------------------------------
alter table public.rsvps enable row level security;

drop policy if exists "Public can submit an RSVP" on public.rsvps;
create policy "Public can submit an RSVP"
  on public.rsvps
  for insert
  to anon, authenticated
  with check (true);

drop policy if exists "Public can view RSVPs" on public.rsvps;
create policy "Public can view RSVPs"
  on public.rsvps
  for select
  to anon, authenticated
  using (true);

grant select, insert on public.rsvps to anon, authenticated;

-- ------------------------------------------------------------
-- Fairy Wishing Wall view (only rows that contain a wish)
-- ------------------------------------------------------------
create or replace view public.fairy_wishes
with (security_invoker = true) as
select
  id,
  guest_name,
  birthday_wish,
  created_at
from public.rsvps
where birthday_wish is not null
  and char_length(btrim(birthday_wish)) > 0
order by created_at desc;

grant select on public.fairy_wishes to anon, authenticated;

-- ------------------------------------------------------------
-- Guest count summary (use for your headcount)
-- ------------------------------------------------------------
create or replace view public.rsvp_summary
with (security_invoker = true) as
select
  count(*)                                                              as total_rsvps,
  count(*) filter (where attendance_status = 'Joyfully Attending')      as attending_rsvps,
  count(*) filter (where attendance_status = 'Sending Fairy Wishes')    as remote_rsvps,
  coalesce(sum(guest_count) filter (where attendance_status = 'Joyfully Attending'), 0)
                                                                        as total_guests_attending,
  coalesce(sum(guest_count) filter (where attendance_status = 'Sending Fairy Wishes'), 0)
                                                                        as total_guests_remote
from public.rsvps;

grant select on public.rsvp_summary to anon, authenticated;
