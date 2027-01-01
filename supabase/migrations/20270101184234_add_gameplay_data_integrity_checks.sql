-- Applied to the linked Supabase project as add_gameplay_data_integrity_checks.
-- Keep invalid economy, vehicle, cargo, route and delivery values out of stored data.
ALTER TABLE public.truck_catalog
  ADD CONSTRAINT truck_catalog_nonnegative_price CHECK (purchase_price >= 0),
  ADD CONSTRAINT truck_catalog_positive_payload CHECK (payload_kg > 0);

ALTER TABLE public.accessory_catalog
  ADD CONSTRAINT accessory_catalog_nonnegative_price CHECK (price >= 0);

ALTER TABLE public.horn_catalog
  ADD CONSTRAINT horn_catalog_nonnegative_price CHECK (price >= 0);

ALTER TABLE public.cargo_catalog
  ADD CONSTRAINT cargo_catalog_positive_mass CHECK (mass_kg > 0),
  ADD CONSTRAINT cargo_catalog_nonnegative_reward CHECK (base_reward >= 0);

ALTER TABLE public.trailer_catalog
  ADD CONSTRAINT trailer_catalog_valid_physics CHECK (tare_mass_kg >= 0 AND max_payload_kg > 0 AND axle_count > 0),
  ADD CONSTRAINT trailer_catalog_nonnegative_price CHECK (purchase_price >= 0);

ALTER TABLE public.routes
  ADD CONSTRAINT routes_positive_distance CHECK (distance_km > 0),
  ADD CONSTRAINT routes_positive_difficulty CHECK (difficulty > 0);

ALTER TABLE public.missions
  ADD CONSTRAINT missions_nonnegative_reward CHECK (reward >= 0);

ALTER TABLE public.player_trucks
  ADD CONSTRAINT player_trucks_valid_condition CHECK (condition_pct BETWEEN 0 AND 100),
  ADD CONSTRAINT player_trucks_nonnegative_fuel_odometer CHECK (fuel_l >= 0 AND odometer_km >= 0);

ALTER TABLE public.drivers
  ADD CONSTRAINT drivers_valid_skill_salary CHECK (skill_level > 0 AND daily_salary >= 0);

ALTER TABLE public.player_progress
  ADD CONSTRAINT player_progress_nonnegative_stats CHECK (level > 0 AND xp >= 0 AND soft_currency >= 0 AND completed_missions >= 0);

ALTER TABLE public.delivery_history
  ADD CONSTRAINT delivery_history_valid_rewards_condition CHECK (
    reward_earned >= 0 AND
    (cargo_condition_pct IS NULL OR cargo_condition_pct BETWEEN 0 AND 100)
  );
