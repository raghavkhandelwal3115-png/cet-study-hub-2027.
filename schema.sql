-- CET Study Hub 2027: shared group database
-- Run the entire script in Supabase Dashboard -> SQL Editor.

create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  nickname text not null unique check (nickname ~ '^[A-Za-z0-9_]{3,24}$'),
  created_at timestamptz not null default now()
);

create unique index if not exists profiles_nickname_casefold_idx on public.profiles (lower(nickname));

create table if not exists public.daily_targets (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  subject text not null check (subject in ('Quantitative Aptitude','Logical Reasoning','Abstract Reasoning','VARC','Mock Test','Revision')),
  title text not null check (char_length(title) between 1 and 140),
  questions integer check (questions is null or questions between 0 and 9999),
  target_date date not null default current_date,
  is_done boolean not null default false,
  created_at timestamptz not null default now()
);

create table if not exists public.daily_checkins (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  checkin_date date not null default current_date,
  hours numeric(4,2) not null default 0 check (hours between 0 and 24),
  completed text not null default '',
  pending text not null default '',
  improve text not null default '',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(user_id, checkin_date)
);

create table if not exists public.doubts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  body text not null check (char_length(body) between 1 and 1200),
  created_at timestamptz not null default now()
);

create index if not exists daily_targets_date_idx on public.daily_targets(target_date);
create index if not exists daily_targets_user_idx on public.daily_targets(user_id);
create index if not exists daily_checkins_date_idx on public.daily_checkins(checkin_date desc);
create index if not exists doubts_created_idx on public.doubts(created_at desc);

-- Create the profile automatically after a new Auth user is created.
create or replace function public.handle_new_cet_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, nickname)
  values (new.id, coalesce(new.raw_user_meta_data ->> 'nickname', split_part(new.email, '@', 1)))
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_cet_auth_user_created on auth.users;
create trigger on_cet_auth_user_created
after insert on auth.users
for each row execute procedure public.handle_new_cet_user();

alter table public.profiles enable row level security;
alter table public.daily_targets enable row level security;
alter table public.daily_checkins enable row level security;
alter table public.doubts enable row level security;

drop policy if exists "Authenticated users can view group profiles" on public.profiles;
create policy "Authenticated users can view group profiles" on public.profiles
for select to authenticated using (true);
drop policy if exists "Users can create their own profile" on public.profiles;
create policy "Users can create their own profile" on public.profiles
for insert to authenticated with check (auth.uid() = id);
drop policy if exists "Users can update their own profile" on public.profiles;
create policy "Users can update their own profile" on public.profiles
for update to authenticated using (auth.uid() = id) with check (auth.uid() = id);

drop policy if exists "Group members can view targets" on public.daily_targets;
create policy "Group members can view targets" on public.daily_targets
for select to authenticated using (true);
drop policy if exists "Users can add their own targets" on public.daily_targets;
create policy "Users can add their own targets" on public.daily_targets
for insert to authenticated with check (auth.uid() = user_id);
drop policy if exists "Users can update their own targets" on public.daily_targets;
create policy "Users can update their own targets" on public.daily_targets
for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);
drop policy if exists "Users can delete their own targets" on public.daily_targets;
create policy "Users can delete their own targets" on public.daily_targets
for delete to authenticated using (auth.uid() = user_id);

drop policy if exists "Group members can view checkins" on public.daily_checkins;
create policy "Group members can view checkins" on public.daily_checkins
for select to authenticated using (true);
drop policy if exists "Users can create their own checkins" on public.daily_checkins;
create policy "Users can create their own checkins" on public.daily_checkins
for insert to authenticated with check (auth.uid() = user_id);
drop policy if exists "Users can update their own checkins" on public.daily_checkins;
create policy "Users can update their own checkins" on public.daily_checkins
for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);
drop policy if exists "Users can delete their own checkins" on public.daily_checkins;
create policy "Users can delete their own checkins" on public.daily_checkins
for delete to authenticated using (auth.uid() = user_id);

drop policy if exists "Group members can view doubts" on public.doubts;
create policy "Group members can view doubts" on public.doubts
for select to authenticated using (true);
drop policy if exists "Users can post their own doubts" on public.doubts;
create policy "Users can post their own doubts" on public.doubts
for insert to authenticated with check (auth.uid() = user_id);
drop policy if exists "Users can delete their own doubts" on public.doubts;
create policy "Users can delete their own doubts" on public.doubts
for delete to authenticated using (auth.uid() = user_id);

-- Enable Supabase Realtime for the shared tables (safe to re-run).
do $$
declare t text;
begin
  foreach t in array array['profiles','daily_targets','daily_checkins','doubts'] loop
    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = t
    ) then
      execute format('alter publication supabase_realtime add table public.%I', t);
    end if;
  end loop;
end $$;
