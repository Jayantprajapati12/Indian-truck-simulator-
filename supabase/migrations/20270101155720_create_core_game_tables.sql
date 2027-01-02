create table public.players (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null default 'Driver' check (char_length(display_name) <= 40),
  created_at timestamptz not null default now()
);

create table public.player_saves (
  user_id uuid primary key references public.players(id) on delete cascade,
  save_data jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);

create table public.player_settings (
  user_id uuid primary key references public.players(id) on delete cascade,
  settings jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);

create table public.leaderboard (
  id bigint generated always as identity primary key,
  user_id uuid not null references public.players(id) on delete cascade,
  score integer not null check (score >= 0),
  created_at timestamptz not null default now()
);

create table public.truck_catalog (
  id text primary key,
  name text not null,
  freight_class char(1) not null check (freight_class in ('A','B','C','D')),
  origin text not null check (origin in ('indian','european')),
  purchase_price integer not null check (purchase_price >= 0),
  payload_kg integer not null check (payload_kg >= 0)
);

create table public.horn_catalog (
  id text primary key,
  name text not null,
  horn_type text not null,
  price integer not null check (price >= 0)
);

create table public.accessory_catalog (
  id text primary key,
  name text not null,
  category text not null,
  price integer not null check (price >= 0)
);

alter table public.players enable row level security;
alter table public.player_saves enable row level security;
alter table public.player_settings enable row level security;
alter table public.leaderboard enable row level security;
alter table public.truck_catalog enable row level security;
alter table public.horn_catalog enable row level security;
alter table public.accessory_catalog enable row level security;

create policy "own profile select" on public.players for select to authenticated using (id = auth.uid());
create policy "own profile insert" on public.players for insert to authenticated with check (id = auth.uid());
create policy "own profile update" on public.players for update to authenticated using (id = auth.uid()) with check (id = auth.uid());

create policy "own save select" on public.player_saves for select to authenticated using (user_id = auth.uid());
create policy "own save insert" on public.player_saves for insert to authenticated with check (user_id = auth.uid());
create policy "own save update" on public.player_saves for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

create policy "own settings select" on public.player_settings for select to authenticated using (user_id = auth.uid());
create policy "own settings insert" on public.player_settings for insert to authenticated with check (user_id = auth.uid());
create policy "own settings update" on public.player_settings for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

create policy "leaderboard read" on public.leaderboard for select to anon, authenticated using (true);
create policy "own score insert" on public.leaderboard for insert to authenticated with check (user_id = auth.uid());

create policy "truck catalog read" on public.truck_catalog for select to anon, authenticated using (true);
create policy "horn catalog read" on public.horn_catalog for select to anon, authenticated using (true);
create policy "accessory catalog read" on public.accessory_catalog for select to anon, authenticated using (true);

create index leaderboard_score_idx on public.leaderboard (score desc);
