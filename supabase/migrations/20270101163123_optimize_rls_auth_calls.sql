do $$
declare p record; q text;
begin
  for p in select tablename, policyname, qual, with_check from pg_policies
    where schemaname = 'public'
      and (coalesce(qual,'') || coalesce(with_check,'')) like '%auth.uid()%'
      and (coalesce(qual,'') || coalesce(with_check,'')) not ilike '%select auth.uid()%'
  loop
    q := format('alter policy %I on public.%I', p.policyname, p.tablename);
    if p.qual is not null then q := q || ' using (' || replace(p.qual, 'auth.uid()', '(select auth.uid())') || ')'; end if;
    if p.with_check is not null then q := q || ' with check (' || replace(p.with_check, 'auth.uid()', '(select auth.uid())') || ')'; end if;
    execute q;
  end loop;
end $$;
