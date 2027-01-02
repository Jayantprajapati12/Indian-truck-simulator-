-- Keep anon/authenticated limited to the SELECT and owner-scoped DML
-- grants actually required by the game's Data API. These privileges bypass
-- row-level filtering or enable non-client DDL workflows and are not needed.
REVOKE TRUNCATE, REFERENCES, TRIGGER, MAINTAIN ON ALL TABLES IN SCHEMA public FROM anon, authenticated;

-- Tables created by the postgres migration role must not inherit those extras.
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public
  REVOKE TRUNCATE, REFERENCES, TRIGGER, MAINTAIN ON TABLES FROM anon, authenticated;
