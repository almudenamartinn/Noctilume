-- Noctilume database schema for Supabase.
-- Run it once in the Supabase SQL editor (or with `supabase db push`).

-- Incidents reported on the map
create table if not exists public.incidents (
  id               uuid primary key default gen_random_uuid(),
  title            text not null,
  description      text not null,
  category         text,
  latitude         double precision not null check (latitude between -90 and 90),
  longitude        double precision not null check (longitude between -180 and 180),
  status           text not null default 'unreported'
                   check (status in ('unreported', 'reported', 'resolved')),
  color            text,
  created_by       uuid references auth.users (id) on delete set null default auth.uid(),
  created_by_name  text,
  created_by_email text,
  updated_by       uuid references auth.users (id) on delete set null,
  updated_by_name  text,
  updated_by_email text,
  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now()
);

create index if not exists incidents_created_at_idx on public.incidents (created_at desc);

-- Public profile used to show who reported or updated an incident
create table if not exists public.profiles (
  id        uuid primary key references auth.users (id) on delete cascade,
  full_name text,
  name      text,
  email     text
);

-- Map marker colour for each status, editable from the account page
create table if not exists public.status_colors (
  status text primary key check (status in ('unreported', 'reported', 'resolved')),
  color  text not null check (color ~ '^#[0-9A-Fa-f]{6}$')
);

insert into public.status_colors (status, color) values
  ('unreported', '#EF4444'),
  ('reported',   '#F59E0B'),
  ('resolved',   '#10B981')
on conflict (status) do nothing;

-- Keep updated_at current
create or replace function public.touch_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

drop trigger if exists incidents_touch_updated_at on public.incidents;
create trigger incidents_touch_updated_at
  before update on public.incidents
  for each row execute function public.touch_updated_at();

-- Create or refresh a profile whenever a user signs up or edits their name
create or replace function public.sync_profile()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, full_name, name, email)
  values (
    new.id,
    new.raw_user_meta_data ->> 'full_name',
    new.raw_user_meta_data ->> 'name',
    new.email
  )
  on conflict (id) do update
    set full_name = excluded.full_name,
        name      = excluded.name,
        email     = excluded.email;
  return new;
end;
$$;

drop trigger if exists on_auth_user_changed on auth.users;
create trigger on_auth_user_changed
  after insert or update of raw_user_meta_data, email on auth.users
  for each row execute function public.sync_profile();

-- Row Level Security
alter table public.incidents     enable row level security;
alter table public.profiles      enable row level security;
alter table public.status_colors enable row level security;

-- Anyone can see the map; only signed-in users can report or change a status
drop policy if exists "Incidents are public" on public.incidents;
create policy "Incidents are public"
  on public.incidents for select
  using (true);

drop policy if exists "Signed-in users report incidents as themselves" on public.incidents;
create policy "Signed-in users report incidents as themselves"
  on public.incidents for insert
  to authenticated
  with check (created_by = auth.uid());

drop policy if exists "Signed-in users update incidents" on public.incidents;
create policy "Signed-in users update incidents"
  on public.incidents for update
  to authenticated
  using (true)
  with check (updated_by is null or updated_by = auth.uid());

-- Names (and emails) are only visible to signed-in users
drop policy if exists "Signed-in users read profiles" on public.profiles;
create policy "Signed-in users read profiles"
  on public.profiles for select
  to authenticated
  using (true);

drop policy if exists "Status colours are public" on public.status_colors;
create policy "Status colours are public"
  on public.status_colors for select
  using (true);

drop policy if exists "Signed-in users change status colours" on public.status_colors;
create policy "Signed-in users change status colours"
  on public.status_colors for all
  to authenticated
  using (true)
  with check (true);
