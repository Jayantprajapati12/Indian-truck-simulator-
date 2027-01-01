INSERT INTO public.routes (id, name, origin, destination, distance_km, road_type, difficulty, route_data)
VALUES
('mp_bhopal_indore','Bhopal to Indore','Bhopal','Indore',195,'highway',2,'{"region":"Madhya Pradesh","route_type":"intercity"}'::jsonb),
('mp_bhopal_jabalpur','Bhopal to Jabalpur','Bhopal','Jabalpur',320,'mixed',3,'{"region":"Madhya Pradesh","route_type":"intercity"}'::jsonb),
('mp_bhopal_ujjain','Bhopal to Ujjain','Bhopal','Ujjain',188,'highway',2,'{"region":"Madhya Pradesh","route_type":"intercity"}'::jsonb),
('mp_indore_nagpur','Indore to Nagpur','Indore','Nagpur',460,'highway',3,'{"region":"MP-Maharashtra","route_type":"interstate"}'::jsonb),
('mp_bhopal_gwalior','Bhopal to Gwalior','Bhopal','Gwalior',430,'highway',3,'{"region":"Madhya Pradesh","route_type":"intercity"}'::jsonb),
('mh_indore_pune','Indore to Pune','Indore','Pune',560,'mixed',4,'{"region":"MP-Maharashtra","route_type":"interstate"}'::jsonb),
('cg_jabalpur_raipur','Jabalpur to Raipur','Jabalpur','Raipur',360,'mixed',3,'{"region":"MP-Chhattisgarh","route_type":"interstate"}'::jsonb),
('rj_ujjain_jaipur','Ujjain to Jaipur','Ujjain','Jaipur',510,'highway',4,'{"region":"MP-Rajasthan","route_type":"interstate"}'::jsonb),
('mp_bhopal_sagar','Bhopal to Sagar','Bhopal','Sagar',175,'mixed',2,'{"region":"Madhya Pradesh","route_type":"intercity"}'::jsonb),
('gj_indore_ahmedabad','Indore to Ahmedabad','Indore','Ahmedabad',390,'highway',3,'{"region":"MP-Gujarat","route_type":"interstate"}'::jsonb),
('mp_chhindwara_bhopal','Chhindwara to Bhopal','Chhindwara','Bhopal',290,'mixed',3,'{"region":"Madhya Pradesh","route_type":"intercity"}'::jsonb),
('mp_chhindwara_jabalpur','Chhindwara to Jabalpur','Chhindwara','Jabalpur',215,'mixed',2,'{"region":"Madhya Pradesh","route_type":"intercity"}'::jsonb),
('mp_chhindwara_seoni','Chhindwara to Seoni','Chhindwara','Seoni',85,'rural',2,'{"region":"Madhya Pradesh","route_type":"regional"}'::jsonb),
('mp_chhindwara_betul','Chhindwara to Betul','Chhindwara','Betul',125,'mixed',2,'{"region":"Madhya Pradesh","route_type":"regional"}'::jsonb),
('mh_chhindwara_nagpur','Chhindwara to Nagpur','Chhindwara','Nagpur',125,'mixed',2,'{"region":"MP-Maharashtra","route_type":"interstate"}'::jsonb),
('mp_indore_ujjain','Indore to Ujjain','Indore','Ujjain',55,'highway',1,'{"region":"Madhya Pradesh","route_type":"regional"}'::jsonb),
('mp_bhopal_sanchi','Bhopal to Sanchi','Bhopal','Sanchi',50,'rural',1,'{"region":"Madhya Pradesh","route_type":"regional"}'::jsonb),
('mp_bhopal_narmadapuram','Bhopal to Narmadapuram','Bhopal','Narmadapuram',75,'mixed',1,'{"region":"Madhya Pradesh","route_type":"regional"}'::jsonb),
('mp_jabalpur_mandla','Jabalpur to Mandla','Jabalpur','Mandla',95,'rural',2,'{"region":"Madhya Pradesh","route_type":"regional"}'::jsonb),
('mp_bhopal_vidisha','Bhopal to Vidisha','Bhopal','Vidisha',60,'rural',1,'{"region":"Madhya Pradesh","route_type":"regional"}'::jsonb),
('mp_indore_dewas','Indore to Dewas','Indore','Dewas',40,'highway',1,'{"region":"Madhya Pradesh","route_type":"regional"}'::jsonb),
('mp_bhopal_pachmarhi','Bhopal to Pachmarhi','Bhopal','Pachmarhi',200,'ghat',4,'{"region":"Madhya Pradesh","route_type":"hill"}'::jsonb),
('mp_sagar_khajuraho','Sagar to Khajuraho','Sagar','Khajuraho',180,'mixed',2,'{"region":"Madhya Pradesh","route_type":"intercity"}'::jsonb)
ON CONFLICT (id) DO UPDATE SET name=EXCLUDED.name,origin=EXCLUDED.origin,destination=EXCLUDED.destination,distance_km=EXCLUDED.distance_km,road_type=EXCLUDED.road_type,difficulty=EXCLUDED.difficulty,route_data=EXCLUDED.route_data;

INSERT INTO public.missions (id,title,cargo_id,route_id,min_truck_class,reward,active)
SELECT 'mission_'||r.id, c.name||' delivery: '||r.origin||' to '||r.destination, c.id, r.id,
 CASE WHEN c.mass_kg>=18000 THEN 'A' WHEN c.mass_kg>=12000 THEN 'B' WHEN c.mass_kg>=8000 THEN 'C' ELSE 'D' END,
 GREATEST(2500,round(r.distance_km*72+c.base_reward)::integer),true
FROM public.routes r
JOIN LATERAL (SELECT id,name,mass_kg,base_reward FROM public.cargo_catalog ORDER BY
 CASE WHEN r.id IN ('mp_bhopal_indore','mp_indore_dewas','mp_indore_ujjain') AND id IN ('fruit_crates','vegetable_crates') THEN 0
 WHEN r.road_type='ghat' AND id IN ('machinery','cement_bags') THEN 0
 WHEN r.distance_km>300 AND id IN ('container_20ft','steel_coils') THEN 0 ELSE 1 END,id LIMIT 1) c ON true
ON CONFLICT (id) DO UPDATE SET title=EXCLUDED.title,cargo_id=EXCLUDED.cargo_id,route_id=EXCLUDED.route_id,min_truck_class=EXCLUDED.min_truck_class,reward=EXCLUDED.reward,active=EXCLUDED.active;
