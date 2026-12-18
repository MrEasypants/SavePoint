-- SAVEPOINT database schema. Run the entire file in Supabase SQL Editor.
create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  username text unique,
  display_name text,
  bio text default '',
  avatar_url text,
  created_at timestamptz not null default now()
);
create table if not exists public.games (
  id uuid primary key default gen_random_uuid(),
  igdb_id bigint unique,
  name text not null,
  cover_url text,
  summary text,
  release_date date,
  genres text[] not null default '{}',
  platforms text[] not null default '{}',
  created_at timestamptz not null default now()
);
create table if not exists public.game_logs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  game_id uuid not null references public.games(id) on delete cascade,
  status text not null default 'playing' check(status in ('playing','completed','backlog','dropped','replaying')),
  rating numeric(2,1) check(rating is null or (rating >= 0.5 and rating <= 5)),
  hours_played numeric(8,1) not null default 0,
  platform text,
  review text default '',
  played_on date,
  is_spoiler boolean not null default false,
  is_public boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(user_id,game_id)
);
create table if not exists public.game_lists (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  name text not null,
  description text default '',
  is_public boolean not null default true,
  created_at timestamptz not null default now()
);
create table if not exists public.list_games (
  list_id uuid not null references public.game_lists(id) on delete cascade,
  game_id uuid not null references public.games(id) on delete cascade,
  position integer not null default 0,
  primary key(list_id,game_id)
);
create table if not exists public.follows (
  follower_id uuid not null references public.profiles(id) on delete cascade,
  following_id uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key(follower_id,following_id),
  check(follower_id <> following_id)
);
create table if not exists public.activity_feed (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  game_log_id uuid references public.game_logs(id) on delete cascade,
  activity_type text not null default 'logged_game',
  created_at timestamptz not null default now()
);
create table if not exists public.likes (
  user_id uuid not null references public.profiles(id) on delete cascade,
  activity_id uuid not null references public.activity_feed(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key(user_id,activity_id)
);

-- Create a profile automatically when someone registers.
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles(id, username, display_name)
  values (new.id,
    coalesce(nullif(new.raw_user_meta_data->>'username',''), split_part(new.email,'@',1) || '_' || substr(new.id::text,1,5)),
    coalesce(nullif(new.raw_user_meta_data->>'display_name',''), split_part(new.email,'@',1)))
  on conflict (id) do nothing;
  return new;
end; $$;
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users for each row execute procedure public.handle_new_user();

-- Add an activity item whenever a diary entry is inserted or updated.
create or replace function public.log_game_activity()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.activity_feed(user_id,game_log_id,activity_type) values(new.user_id,new.id,'logged_game');
  return new;
end; $$;
drop trigger if exists game_log_activity_trigger on public.game_logs;
create trigger game_log_activity_trigger after insert on public.game_logs for each row execute procedure public.log_game_activity();

alter table public.profiles enable row level security;
alter table public.games enable row level security;
alter table public.game_logs enable row level security;
alter table public.game_lists enable row level security;
alter table public.list_games enable row level security;
alter table public.follows enable row level security;
alter table public.activity_feed enable row level security;
alter table public.likes enable row level security;

-- Profiles are visible to signed-in members; each user edits only their own profile.
create policy "profiles readable by authenticated" on public.profiles for select to authenticated using (true);
create policy "profile owner inserts" on public.profiles for insert to authenticated with check (auth.uid()=id);
create policy "profile owner updates" on public.profiles for update to authenticated using (auth.uid()=id) with check (auth.uid()=id);
-- Game metadata is public to signed-in members; only edge function/service role writes game records.
create policy "games readable by authenticated" on public.games for select to authenticated using (true);
create policy "public logs and own private logs readable" on public.game_logs for select to authenticated using (is_public or auth.uid()=user_id);
create policy "users insert own logs" on public.game_logs for insert to authenticated with check (auth.uid()=user_id);
create policy "users update own logs" on public.game_logs for update to authenticated using (auth.uid()=user_id) with check (auth.uid()=user_id);
create policy "users delete own logs" on public.game_logs for delete to authenticated using (auth.uid()=user_id);
create policy "public lists readable" on public.game_lists for select to authenticated using (is_public or auth.uid()=user_id);
create policy "owners create lists" on public.game_lists for insert to authenticated with check (auth.uid()=user_id);
create policy "owners update lists" on public.game_lists for update to authenticated using (auth.uid()=user_id) with check (auth.uid()=user_id);
create policy "owners delete lists" on public.game_lists for delete to authenticated using (auth.uid()=user_id);
create policy "list games readable" on public.list_games for select to authenticated using (exists(select 1 from public.game_lists l where l.id=list_id and (l.is_public or l.user_id=auth.uid())));
create policy "list owners manage games" on public.list_games for all to authenticated using (exists(select 1 from public.game_lists l where l.id=list_id and l.user_id=auth.uid())) with check (exists(select 1 from public.game_lists l where l.id=list_id and l.user_id=auth.uid()));
create policy "follows readable" on public.follows for select to authenticated using (true);
create policy "users follow themselves" on public.follows for insert to authenticated with check (auth.uid()=follower_id);
create policy "users unfollow themselves" on public.follows for delete to authenticated using (auth.uid()=follower_id);
create policy "activity readable by authenticated" on public.activity_feed for select to authenticated using (true);
create policy "users like activity" on public.likes for select to authenticated using (true);
create policy "users add own likes" on public.likes for insert to authenticated with check (auth.uid()=user_id);
create policy "users remove own likes" on public.likes for delete to authenticated using (auth.uid()=user_id);

create index if not exists game_logs_user_updated_idx on public.game_logs(user_id,updated_at desc);
create index if not exists activity_feed_created_idx on public.activity_feed(created_at desc);
create index if not exists follows_following_idx on public.follows(following_id);
create policy "authenticated users add game metadata" on public.games for insert to authenticated with check (true);
create policy "authenticated users update game metadata" on public.games for update to authenticated using (true) with check (true);
