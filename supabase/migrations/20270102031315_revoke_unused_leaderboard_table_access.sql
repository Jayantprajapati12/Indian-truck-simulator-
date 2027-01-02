-- The game does not use a leaderboard. Remove all Data API table privileges
-- from client roles; RLS remains enabled as a second access-control layer.
REVOKE ALL PRIVILEGES ON TABLE public.leaderboard FROM anon, authenticated;
