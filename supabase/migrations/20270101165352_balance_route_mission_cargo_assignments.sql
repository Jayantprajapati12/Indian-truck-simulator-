WITH ordered_routes AS (
 SELECT id, name, origin, destination, distance_km, row_number() OVER (ORDER BY id) AS route_no
 FROM public.routes
), ordered_cargo AS (
 SELECT id, name, mass_kg, base_reward, row_number() OVER (ORDER BY id) AS cargo_no,
        count(*) OVER () AS cargo_count
 FROM public.cargo_catalog
), assignments AS (
 SELECT r.*, c.id AS cargo_id, c.name AS cargo_name, c.mass_kg, c.base_reward
 FROM ordered_routes r
 JOIN ordered_cargo c ON c.cargo_no = ((r.route_no - 1) % c.cargo_count) + 1
)
UPDATE public.missions m
SET title=a.cargo_name || ' delivery: ' || a.origin || ' to ' || a.destination,
    cargo_id=a.cargo_id,
    route_id=a.id,
    min_truck_class=CASE WHEN a.mass_kg>=18000 THEN 'A' WHEN a.mass_kg>=12000 THEN 'B' WHEN a.mass_kg>=8000 THEN 'C' ELSE 'D' END,
    reward=GREATEST(2500, round(a.distance_km*72+a.base_reward)::integer),
    active=true
FROM assignments a
WHERE m.id='mission_' || a.id;
