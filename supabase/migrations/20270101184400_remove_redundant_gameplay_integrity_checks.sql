-- Correct the preceding integrity migration: the base schema already supplies
-- equivalent column/table CHECK constraints. Remove only the redundant duplicate
-- constraints added by 20270101184234_add_gameplay_data_integrity_checks.
ALTER TABLE public.truck_catalog
  DROP CONSTRAINT IF EXISTS truck_catalog_nonnegative_price,
  DROP CONSTRAINT IF EXISTS truck_catalog_positive_payload;
ALTER TABLE public.accessory_catalog
  DROP CONSTRAINT IF EXISTS accessory_catalog_nonnegative_price;
ALTER TABLE public.horn_catalog
  DROP CONSTRAINT IF EXISTS horn_catalog_nonnegative_price;
ALTER TABLE public.cargo_catalog
  DROP CONSTRAINT IF EXISTS cargo_catalog_positive_mass,
  DROP CONSTRAINT IF EXISTS cargo_catalog_nonnegative_reward;
ALTER TABLE public.trailer_catalog
  DROP CONSTRAINT IF EXISTS trailer_catalog_valid_physics,
  DROP CONSTRAINT IF EXISTS trailer_catalog_nonnegative_price;
ALTER TABLE public.routes
  DROP CONSTRAINT IF EXISTS routes_positive_distance,
  DROP CONSTRAINT IF EXISTS routes_positive_difficulty;
ALTER TABLE public.missions
  DROP CONSTRAINT IF EXISTS missions_nonnegative_reward;
ALTER TABLE public.player_trucks
  DROP CONSTRAINT IF EXISTS player_trucks_valid_condition,
  DROP CONSTRAINT IF EXISTS player_trucks_nonnegative_fuel_odometer;
ALTER TABLE public.drivers
  DROP CONSTRAINT IF EXISTS drivers_valid_skill_salary;
ALTER TABLE public.player_progress
  DROP CONSTRAINT IF EXISTS player_progress_nonnegative_stats;
ALTER TABLE public.delivery_history
  DROP CONSTRAINT IF EXISTS delivery_history_valid_rewards_condition;
