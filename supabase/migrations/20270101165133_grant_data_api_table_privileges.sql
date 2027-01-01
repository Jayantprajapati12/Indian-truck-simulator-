-- Expose only the operations already permitted by the table RLS policies.
GRANT SELECT ON TABLE
  public.truck_catalog,
  public.horn_catalog,
  public.accessory_catalog,
  public.cargo_catalog,
  public.trailer_catalog,
  public.routes,
  public.missions,
  public.leaderboard
TO anon, authenticated;

GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE
  public.players,
  public.player_saves,
  public.player_settings,
  public.player_trucks,
  public.purchases,
  public.drivers,
  public.delivery_history,
  public.player_progress
TO authenticated;

GRANT INSERT ON TABLE public.leaderboard TO authenticated;
