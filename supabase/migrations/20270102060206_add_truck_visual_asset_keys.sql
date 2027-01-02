alter table public.truck_catalog add column if not exists visual_asset_key text;

alter table public.truck_catalog drop constraint if exists truck_catalog_visual_asset_key_format;
alter table public.truck_catalog add constraint truck_catalog_visual_asset_key_format
  check (visual_asset_key is null or visual_asset_key ~ '^[a-z0-9_]+\\.glb$');

update public.truck_catalog
set visual_asset_key = case id
  when 'starter_truck' then 'indian_haulage_truck.glb'
  when 'ashok_8x4' then 'indian_heavy_8x4.glb'
  when 'ashok_leyland_3520' then 'indian_rigid_4x2.glb'
  when 'bharat_6x2' then 'indian_longhaul_6x4.glb'
  else visual_asset_key
end
where id in ('starter_truck','ashok_8x4','ashok_leyland_3520','bharat_6x2');
