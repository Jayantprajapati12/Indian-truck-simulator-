REVOKE SELECT ON TABLE public.leaderboard FROM anon, authenticated;
GRANT SELECT (score, created_at) ON TABLE public.leaderboard TO anon, authenticated;
