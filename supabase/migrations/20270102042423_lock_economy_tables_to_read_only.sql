do $$
declare t text;
begin
  foreach t in array array['player_progress','purchases','delivery_history','player_trucks','drivers'] loop
    execute format('drop policy if exists %I on public.%I', t || '_owner_all', t);
    execute format('drop policy if exists "own read" on public.%I', t);
    execute format('create policy "own read" on public.%I for select to authenticated using (player_id = (select auth.uid()))', t);
  end loop;
end $$;
