create or replace function public.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

drop trigger if exists player_saves_set_updated_at on public.player_saves;
create trigger player_saves_set_updated_at
before update on public.player_saves
for each row execute function public.set_updated_at();

drop trigger if exists player_settings_set_updated_at on public.player_settings;
create trigger player_settings_set_updated_at
before update on public.player_settings
for each row execute function public.set_updated_at();

revoke all on function public.set_updated_at() from public, anon, authenticated;
grant execute on function public.set_updated_at() to postgres;
