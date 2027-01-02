create table if not exists public.player_trucks (
 id uuid primary key default gen_random_uuid(),
 player_id uuid not null references public.players(id) on delete cascade,
 truck_catalog_id text not null references public.truck_catalog(id),
 nickname text,
 condition_pct numeric(5,2) not null default 100 check(condition_pct between 0 and 100),
 fuel_l numeric(8,2) not null default 0 check(fuel_l >= 0),
 odometer_km numeric(12,2) not null default 0 check(odometer_km >= 0),
 upgrades jsonb not null default '{}'::jsonb,
 purchased_at timestamptz not null default now(),
 unique(player_id,id)
);
create table if not exists public.cargo_catalog (
 id text primary key,
 name text not null,
 category text not null,
 mass_kg integer not null check(mass_kg > 0),
 base_reward integer not null default 0 check(base_reward >= 0),
 description text not null default ''
);
create table if not exists public.trailer_catalog (
 id text primary key,
 name text not null,
 trailer_type text not null,
 tare_mass_kg integer not null check(tare_mass_kg >= 0),
 max_payload_kg integer not null check(max_payload_kg > 0),
 axle_count smallint not null default 2 check(axle_count > 0),
 purchase_price integer not null default 0 check(purchase_price >= 0)
);
create table if not exists public.routes (
 id text primary key,
 name text not null,
 origin text not null,
 destination text not null,
 distance_km numeric(8,2) not null check(distance_km > 0),
 road_type text not null,
 difficulty smallint not null default 1 check(difficulty between 1 and 5),
 route_data jsonb not null default '{}'::jsonb
);
create table if not exists public.missions (
 id text primary key,
 title text not null,
 cargo_id text references public.cargo_catalog(id),
 route_id text references public.routes(id),
 min_truck_class char(1) check(min_truck_class in ('A','B','C','D')),
 reward integer not null default 0 check(reward >= 0),
 active boolean not null default true
);
create table if not exists public.delivery_history (
 id uuid primary key default gen_random_uuid(),
 player_id uuid not null references public.players(id) on delete cascade,
 mission_id text references public.missions(id),
 truck_id uuid references public.player_trucks(id),
 started_at timestamptz not null default now(),
 completed_at timestamptz,
 reward_earned integer not null default 0 check(reward_earned >= 0),
 cargo_condition_pct numeric(5,2) check(cargo_condition_pct between 0 and 100),
 status text not null default 'in_progress' check(status in ('in_progress','completed','failed','cancelled'))
);
create table if not exists public.drivers (
 id uuid primary key default gen_random_uuid(),
 player_id uuid not null references public.players(id) on delete cascade,
 display_name text not null,
 skill_level smallint not null default 1 check(skill_level between 1 and 10),
 daily_salary integer not null default 0 check(daily_salary >= 0),
 assigned_truck_id uuid references public.player_trucks(id) on delete set null,
 hired_at timestamptz not null default now()
);
create table if not exists public.purchases (
 id uuid primary key default gen_random_uuid(),
 player_id uuid not null references public.players(id) on delete cascade,
 item_type text not null check(item_type in ('truck','horn','accessory','trailer','upgrade')),
 item_id text not null,
 amount integer not null check(amount >= 0),
 currency text not null default 'soft_currency',
 purchased_at timestamptz not null default now(),
 status text not null default 'completed' check(status in ('pending','completed','refunded','failed'))
);
create table if not exists public.player_progress (
 player_id uuid primary key references public.players(id) on delete cascade,
 level integer not null default 1 check(level > 0),
 xp bigint not null default 0 check(xp >= 0),
 soft_currency bigint not null default 0 check(soft_currency >= 0),
 completed_missions integer not null default 0 check(completed_missions >= 0),
 updated_at timestamptz not null default now()
);

alter table public.player_trucks enable row level security;
alter table public.cargo_catalog enable row level security;
alter table public.trailer_catalog enable row level security;
alter table public.missions enable row level security;
alter table public.routes enable row level security;
alter table public.delivery_history enable row level security;
alter table public.drivers enable row level security;
alter table public.purchases enable row level security;
alter table public.player_progress enable row level security;

do $$
declare t text;
begin
 foreach t in array array['player_trucks','delivery_history','drivers','purchases','player_progress'] loop
  execute format('drop policy if exists %I on public.%I', t||'_owner_all', t);
  execute format('create policy %I on public.%I for all to authenticated using (player_id = auth.uid()) with check (player_id = auth.uid())', t||'_owner_all', t);
 end loop;
end $$;

drop policy if exists player_trucks_owner_all on public.player_trucks;
create policy player_trucks_owner_all on public.player_trucks for all to authenticated
 using (player_id = auth.uid()) with check (player_id = auth.uid());

do $$
declare t text;
begin
 foreach t in array array['cargo_catalog','trailer_catalog','missions','routes'] loop
  execute format('drop policy if exists %I on public.%I', t||'_read', t);
  execute format('create policy %I on public.%I for select to anon, authenticated using (true)', t||'_read', t);
 end loop;
end $$;

revoke execute on function public.rls_auto_enable() from anon, authenticated;
