-- Remove leaderboard-only secondary indexes now that the feature is disabled.
-- Keep the table and its primary key intact; no player data is deleted.
DROP INDEX IF EXISTS public.leaderboard_score_idx;
DROP INDEX IF EXISTS public.leaderboard_user_id_idx;
