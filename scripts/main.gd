extends Node3D

const TRUCK_SCENE := preload("res://scenes/truck.tscn")
const TRAILER_SCENE := preload("res://scenes/trailer.tscn")
const ROAD_LENGTH := 900.0
const WORLD_STREAMER_SCRIPT := preload("res://scripts/world_streamer.gd")
const UI_THEME := preload("res://scripts/ui_theme.gd")
const MINI_MAP_SCRIPT := preload("res://scripts/truck_minimap.gd")

var truck: TruckController
var speed_label: Label
var status_label: Label
var world_environment: WorldEnvironment
var sky_material: ProceduralSkyMaterial
var sun: DirectionalLight3D
var night_mode := false
var camera: Camera3D
var cabin_camera := false
var camera_mode := 0 # Seven selectable driving and inspection views.
var camera_orbit_yaw := 0.0
var camera_orbit_pitch := -0.24
var camera_orbit_distance := 9.0
var camera_drag_active := false
var camera_last_pointer := Vector2.ZERO
var camera_touch_id := -1
var cabin_look_yaw := 0.0
var cabin_look_target_yaw := 0.0
var cabin_look_hold_timer := 0.0
var cabin_look_returning := false
var rpm_label: Label
var fuel_label: Label
var trip_label: Label
var navigation_label: Label
var last_position := Vector3.ZERO
var distance_since_save := 0.0
var career_label: Label
var job_label: Label
var job_button: Button
var job_board_panel: PanelContainer
var job_board_list: VBoxContainer
var trailer: CargoTrailer
var trailer_hitch: PinJoint3D
var trailer_attached := false
var delivery_parking_bay: Node3D
var delivery_parking_area: Area3D
var delivery_parking_pending := false
var delivery_parking_truck_inside := false
var delivery_parking_trailer_inside := false
var truck_audio: TruckAudio
var last_audio_gear := 1
var world_streamer: IndianWorldStreamer
var rain_particles: GPUParticles3D
var snow_particles: GPUParticles3D
var fog_mist_particles: GPUParticles3D
var moon: DirectionalLight3D
var moon_visual: MeshInstance3D
var sun_visual: MeshInstance3D
var star_field: MultiMeshInstance3D
var cloud_layer: Node3D
var cloud_material: StandardMaterial3D
var cloud_puffs: Array[MeshInstance3D] = []
var leaf_wind_particles: GPUParticles3D
var windshield_film: MeshInstance3D
var windshield_film_material: StandardMaterial3D
var washer_particles: GPUParticles3D
var windshield_water_amount := 0.0
var windshield_mud_amount := 0.0
var washer_cleaning_timer := 0.0
var wiper_speed_mode := 1
var wind_strength := 0.0
var tyre_spray_particles: Array[GPUParticles3D] = []
var exhaust_particles: GPUParticles3D
var dust_particles: GPUParticles3D
var water_splash_particles: GPUParticles3D
var mud_splash_particles: GPUParticles3D
var mud_body_overlay_materials: Array[StandardMaterial3D] = []
var mud_tyre_overlay_materials: Array[StandardMaterial3D] = []
var mud_accumulation := 0.0
var terrain_track_marks: Array[MeshInstance3D] = []
var terrain_track_last_position := Vector3.ZERO
var traffic_rng := RandomNumberGenerator.new()
var indicator_lamps: Array[MeshInstance3D] = []
var indicator_materials: Array[StandardMaterial3D] = []
var indicator_elapsed := 0.0
var indicator_lit := false
var rollover_elapsed := 0.0
var recovery_button: Button
var recovery_in_progress := false
var performance_label: Label
var performance_sample_elapsed := 0.0
var headlight_nodes: Array[SpotLight3D] = []
var accessory_light_nodes: Dictionary = {}
var headlight_lenses: Array[MeshInstance3D] = []
var brake_lamp_materials: Array[StandardMaterial3D] = []
var reverse_lamp_materials: Array[StandardMaterial3D] = []
var rear_marker_materials: Array[StandardMaterial3D] = []
var rear_brake_glows: Array[OmniLight3D] = []
var rear_reverse_glows: Array[OmniLight3D] = []
var wiper_pivots: Array[Node3D] = []
var wiper_elapsed := 0.0
var collision_cooldown := 0.0
var headlights_on := false
var weather_state := "CLEAR"
var weather_auto_elapsed := 0.0
var weather_auto_interval := 300.0
var configured_trip_id := ""
var target_weather_wetness := 0.0
var current_weather_wetness := 0.0
var target_weather_snow := 0.0
var current_weather_snow := 0.0
var target_weather_fog := 0.0018
var current_weather_fog := 0.0018
var target_weather_friction := 0.0
var current_weather_friction := 0.0
var target_weather_ambient := Color(0.62, 0.68, 0.78)
var current_weather_ambient := Color(0.62, 0.68, 0.78)
var on_foot := false
var foot_player: CharacterBody3D
var foot_camera: Camera3D
var local_guide: Node3D
var dialogue_label: Label
var guide_position := Vector3.ZERO
var autosave_elapsed := 0.0
var driver_update_elapsed := 0.0
var driver_energy := 100.0
var meal_elapsed := 0.0
var dhaba_hint_elapsed := 0.0
var garage_panel: PanelContainer
var garage_info: Label
var garage_appearance_info: Label
var save_panel: PanelContainer
var save_info: Label
var settings_panel: PanelContainer
var settings_quality: OptionButton
var settings_fps: OptionButton
var settings_volume: HSlider
var settings_volume_label: Label
var settings_ui_scale: HSlider
var settings_ui_scale_label: Label
var steering_pad: PanelContainer
var steering_touch_id := -1
var steering_touch_last_angle := 0.0
var steering_touch_axis := 0.0
var steering_wheel_label: TextureRect
var mini_map: TruckMiniMap
var pause_panel: PanelContainer
var pause_button: Button
var resume_corner_button: Button
var game_paused := false
const AUTOSAVE_INTERVAL := 5.0

func _ready() -> void:
	get_tree().root.theme = UI_THEME.create_theme()
	_setup_input()
	_build_environment()
	_spawn_truck()
	_build_sky_objects()
	truck_audio = TruckAudio.new()
	truck_audio.name = "TruckAudio"
	add_child(truck_audio)
	truck.apply_truck_profile(Career.get_selected_truck_profile())
	_restore_driving_state()
	last_audio_gear = truck.current_gear
	_build_vehicle_lights()
	_build_wipers()
	_build_windshield_effects()
	_build_exhaust_effect()
	_build_indicator_lamps()
	_apply_owned_accessories()
	_build_weather_effects()
	_build_dust_effects()
	_build_water_splash_effect()
	_build_mud_effects()
	_spawn_trailer()
	_build_world_streamer()
	_apply_weather()
	if GameSave.saved_night_mode:
		_toggle_day_night()
	_update_mud_accumulation(0.0)
	_build_hud()
	if not Career.active_trip.is_empty():
		trailer.load_cargo(float(Career.active_trip.get("weight_kg", 0.0)), str(Career.active_trip.get("cargo", "General cargo")))
		job_label.text = Career.get_board_text()
		job_button.text = "DELIVERY IN PROGRESS"
		job_button.disabled = true
	last_position = truck.global_position
	terrain_track_last_position = truck.global_position
	_build_mobile_controls()
	_build_pause_and_minimap_ui()
	traffic_rng.randomize()
	_spawn_traffic()
	# Apply the saved graphics preset on first entry, not only after opening Settings.
	_apply_runtime_graphics_settings()

func _setup_input() -> void:
	_add_key("accelerate", KEY_W)
	_add_key("accelerate", KEY_UP)
	_add_key("brake", KEY_S)
	_add_key("brake", KEY_DOWN)
	_add_key("steer_left", KEY_A)
	_add_key("steer_left", KEY_LEFT)
	_add_key("steer_right", KEY_D)
	_add_key("steer_right", KEY_RIGHT)
	_add_key("handbrake", KEY_SPACE)
	_add_key("toggle_camera", KEY_C)
	_add_key("toggle_day_night", KEY_N)
	_add_key("toggle_headlights", KEY_L)
	_add_key("cycle_weather", KEY_R)
	_add_key("cycle_wiper_speed", KEY_U)
	_add_key("windshield_washer", KEY_O)
	_add_key("exit_vehicle", KEY_F)
	_add_key("interact", KEY_E)
	_add_key("refuel", KEY_G)
	_add_key("engine_toggle", KEY_I)
	_add_key("cycle_horn", KEY_H)
	_add_key("toggle_cruise_control", KEY_V)
	_add_key("toggle_hazards", KEY_J)

func _add_key(action: String, key: Key) -> void:
	# Saved user bindings are restored by GameSettings before the scene enters.
	# Do not append project defaults afterwards, or a remapped key would still
	# leave the old WASD/arrow controls active.
	if GameSettings.has_saved_input_binding(action):
		return
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var event := InputEventKey.new()
	event.physical_keycode = key
	InputMap.action_add_event(action, event)

func _restore_driving_state() -> void:
	weather_state = GameSave.saved_weather_state
	mud_accumulation = GameSave.mud_accumulation
	truck.fuel_litres = GameSave.fuel_litres
	truck.engine_running = GameSave.engine_running and truck.fuel_litres > 0.0
	truck.engine_wear = GameSave.engine_wear
	truck.brake_wear = GameSave.brake_wear
	truck.tyre_wear = GameSave.tyre_wear
	truck.tyre_quality_multiplier = GameSave.tyre_quality_multiplier
	truck.oil_condition = GameSave.oil_condition
	truck.transmission_condition = GameSave.transmission_condition
	truck.suspension_condition = GameSave.suspension_condition
	truck.collision_damage = GameSave.collision_damage
	truck.odometer_km = GameSave.odometer_km
	truck.current_gear = clampi(GameSave.saved_gear, 1, truck.gear_ratios.size())
	truck.reverse_selected = GameSave.reverse_selected
	truck.manual_transmission = GameSave.manual_transmission
	if not GameSave.resume_valid:
		return
	truck.global_position = GameSave.resume_position
	truck.global_rotation = GameSave.resume_rotation
	truck.fuel_litres = GameSave.fuel_litres
	truck.engine_running = GameSave.engine_running and truck.fuel_litres > 0.0
	truck.engine_wear = GameSave.engine_wear
	truck.brake_wear = GameSave.brake_wear
	truck.tyre_wear = GameSave.tyre_wear
	truck.tyre_quality_multiplier = GameSave.tyre_quality_multiplier
	truck.oil_condition = GameSave.oil_condition
	truck.odometer_km = GameSave.odometer_km
	truck.linear_velocity = Vector3.ZERO
	truck.angular_velocity = Vector3.ZERO
	truck.current_speed_kmh = 0.0
	truck.sleeping = false
	if GameSave.resume_was_moving:
		truck.global_position += truck.global_transform.basis.x * 4.6
	truck.linear_velocity = Vector3.ZERO
	truck.angular_velocity = Vector3.ZERO
	GameSave.resume_was_moving = false
	GameSave.resume_position = truck.global_position
	GameSave.resume_rotation = truck.global_rotation
	GameSave.save_game()

func _save_driving_state() -> void:
	if not is_instance_valid(truck):
		return
	var speed := absf(truck.current_speed_kmh)
	GameSave.resume_was_moving = speed > 5.0
	GameSave.resume_position = truck.global_position
	GameSave.resume_rotation = truck.global_rotation
	GameSave.fuel_litres = truck.fuel_litres
	GameSave.engine_running = truck.engine_running
	GameSave.engine_wear = truck.engine_wear
	GameSave.brake_wear = truck.brake_wear
	GameSave.tyre_wear = truck.tyre_wear
	GameSave.tyre_quality_multiplier = truck.tyre_quality_multiplier
	GameSave.oil_condition = truck.oil_condition
	GameSave.transmission_condition = truck.transmission_condition
	GameSave.suspension_condition = truck.suspension_condition
	GameSave.collision_damage = truck.collision_damage
	GameSave.odometer_km = truck.odometer_km
	GameSave.saved_gear = truck.current_gear
	GameSave.reverse_selected = truck.reverse_selected
	GameSave.manual_transmission = truck.manual_transmission
	GameSave.saved_weather_state = weather_state
	GameSave.saved_night_mode = night_mode
	GameSave.mud_accumulation = mud_accumulation
	GameSave.resume_valid = true
	GameSave.save_game()
	Career.save_career()

func _build_environment() -> void:
	world_environment = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky_material = ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.12, 0.32, 0.62)
	sky_material.sky_horizon_color = Color(0.62, 0.75, 0.88)
	sky.sky_material = sky_material
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.68, 0.78)
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.07
	env.adjustment_saturation = 1.08
	env.glow_enabled = true
	env.glow_intensity = 0.32
	env.glow_strength = 0.55
	# Mobile-safe distance fog; true volumetric fog is not supported by this renderer.
	env.fog_enabled = true
	env.fog_light_color = Color(0.66, 0.75, 0.82)
	env.fog_sun_scatter = 0.18
	env.fog_density = 0.0018
	env.fog_aerial_perspective = 0.42
	env.reflected_light_source = Environment.REFLECTION_SOURCE_BG
	env.ambient_light_sky_contribution = 0.72
	world_environment.environment = env
	add_child(world_environment)

	# One local cubemap reflection probe improves nearby vehicle and wet-road reflections.
	# It is deliberately not described as planar reflection: Godot's mobile renderer
	# does not provide a real-time planar reflection pass here.
	var road_reflection := ReflectionProbe.new()
	road_reflection.name = "LocalRoadReflectionProbe"
	road_reflection.position = Vector3(0.0, 3.0, -10.0)
	road_reflection.size = Vector3(34.0, 14.0, 48.0)
	road_reflection.intensity = 0.72
	road_reflection.max_distance = 65.0
	road_reflection.update_mode = ReflectionProbe.UPDATE_ONCE
	add_child(road_reflection)

	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -25, 0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	sun.shadow_blur = 1.4
	sun.directional_shadow_max_distance = 100.0
	add_child(sun)

	moon = DirectionalLight3D.new()
	moon.name = "Moonlight"
	moon.rotation_degrees = Vector3(-28.0, 145.0, 0.0)
	moon.light_color = Color(0.52, 0.63, 0.88)
	moon.light_energy = 0.22
	moon.shadow_enabled = true
	moon.shadow_blur = 2.0
	moon.directional_shadow_max_distance = 85.0
	moon.visible = false
	add_child(moon)

func _build_world_streamer() -> void:
	world_streamer = WORLD_STREAMER_SCRIPT.new() as IndianWorldStreamer
	world_streamer.name = "ContinuousIndianWorld"
	add_child(world_streamer)
	world_streamer.follow(truck)
	world_streamer.toll_gate_reached.connect(_on_toll_gate_reached)
	world_streamer.weighbridge_reached.connect(_on_weighbridge_reached)

func _build_road() -> void:
	var road_body := StaticBody3D.new()
	road_body.name = "HighwayCollision"
	add_child(road_body)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(12.0, 0.35, ROAD_LENGTH)
	collision.shape = shape
	collision.position = Vector3(0, -0.22, -ROAD_LENGTH * 0.42)
	road_body.add_child(collision)

	var road := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(12.0, 0.25, ROAD_LENGTH)
	road.mesh = mesh
	road.position = collision.position
	road.material_override = _mat(Color(0.105, 0.115, 0.13))
	add_child(road)

	for side in [-1.0, 1.0]:
		var verge := MeshInstance3D.new()
		var verge_mesh := BoxMesh.new()
		verge_mesh.size = Vector3(28.0, 0.18, ROAD_LENGTH)
		verge.mesh = verge_mesh
		verge.position = Vector3(side * 20.0, -0.34, -ROAD_LENGTH * 0.42)
		verge.material_override = _mat(Color(0.19, 0.34, 0.16))
		add_child(verge)
		var edge := MeshInstance3D.new()
		var edge_mesh := BoxMesh.new()
		edge_mesh.size = Vector3(0.16, 0.03, ROAD_LENGTH)
		edge.mesh = edge_mesh
		edge.position = Vector3(side * 5.65, -0.075, -ROAD_LENGTH * 0.42)
		edge.material_override = _mat(Color(0.88, 0.82, 0.62))
		add_child(edge)

	for z in range(-10, -int(ROAD_LENGTH), -14):
		var line := MeshInstance3D.new()
		var line_mesh := BoxMesh.new()
		line_mesh.size = Vector3(0.14, 0.035, 5.5)
		line.mesh = line_mesh
		line.position = Vector3(0, -0.075, float(z))
		line.material_override = _mat(Color(0.92, 0.91, 0.82))
		add_child(line)

	for i in range(34):
		var z_pos := -18.0 - float(i) * 25.0
		for side in [-1.0, 1.0]:
			var trunk := MeshInstance3D.new()
			var trunk_mesh := CylinderMesh.new()
			trunk_mesh.top_radius = 0.22
			trunk_mesh.bottom_radius = 0.3
			trunk_mesh.height = 2.6
			trunk.mesh = trunk_mesh
			trunk.position = Vector3(side * (13.0 + float(i % 3) * 2.0), 1.0, z_pos)
			trunk.material_override = _mat(Color(0.28, 0.17, 0.09))
			add_child(trunk)
			var crown := MeshInstance3D.new()
			var crown_mesh := SphereMesh.new()
			crown_mesh.radius = 1.8
			crown_mesh.height = 3.6
			crown.mesh = crown_mesh
			crown.position = trunk.position + Vector3(0, 2.5, 0)
			crown.material_override = _mat(Color(0.13, 0.29, 0.12))
			add_child(crown)

func _spawn_truck() -> void:
	truck = TRUCK_SCENE.instantiate() as TruckController
	truck.position = Vector3(0, 0.1, 4.0)
	add_child(truck)
	truck.body_entered.connect(_on_truck_body_entered)
	camera = Camera3D.new()
	camera.name = "ChaseCamera"
	camera.position = Vector3(0, 5.2, 10.5)
	camera.rotation_degrees = Vector3(-19, 0, 0)
	camera.current = true
	truck.add_child(camera)
	moon_visual = MeshInstance3D.new()
	moon_visual.name = "VisibleMoonDisc"
	var moon_mesh := SphereMesh.new()
	moon_mesh.radius = 4.2
	moon_mesh.height = 8.4
	moon_visual.mesh = moon_mesh
	moon_visual.position = Vector3(72.0, 66.0, -185.0)
	var moon_material := StandardMaterial3D.new()
	moon_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	moon_material.albedo_color = Color(0.62, 0.72, 0.95)
	moon_material.emission_enabled = true
	moon_material.emission = Color(0.45, 0.58, 0.92)
	moon_material.emission_energy_multiplier = 0.85
	moon_visual.material_override = moon_material
	moon_visual.visible = false
	camera.add_child(moon_visual)


func _build_sky_objects() -> void:
	# Lightweight procedural sky details for mobile rendering.
	sun_visual = MeshInstance3D.new()
	sun_visual.name = "VisibleSunDisc"
	var sun_mesh := SphereMesh.new()
	sun_mesh.radius = 5.0
	sun_mesh.height = 10.0
	sun_visual.mesh = sun_mesh
	sun_visual.position = Vector3(-78.0, 78.0, -190.0)
	var sun_material := StandardMaterial3D.new()
	sun_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sun_material.albedo_color = Color(1.0, 0.78, 0.38)
	sun_material.emission_enabled = true
	sun_material.emission = Color(1.0, 0.62, 0.24)
	sun_material.emission_energy_multiplier = 1.4
	sun_visual.material_override = sun_material
	camera.add_child(sun_visual)

	star_field = MultiMeshInstance3D.new()
	star_field.name = "NightSkyStars"
	var star_mesh := SphereMesh.new()
	star_mesh.radius = 0.32
	star_mesh.height = 0.64
	var star_material := StandardMaterial3D.new()
	star_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	star_material.albedo_color = Color(0.88, 0.93, 1.0)
	star_material.emission_enabled = true
	star_material.emission = Color(0.65, 0.78, 1.0)
	star_material.emission_energy_multiplier = 1.3
	star_mesh.material = star_material
	var stars := MultiMesh.new()
	stars.transform_format = MultiMesh.TRANSFORM_3D
	stars.mesh = star_mesh
	stars.instance_count = 96
	var rng := RandomNumberGenerator.new()
	rng.seed = 180127
	for index in range(stars.instance_count):
		var x := rng.randf_range(-150.0, 150.0)
		var y := rng.randf_range(34.0, 125.0)
		var z := rng.randf_range(-210.0, -170.0)
		var scale := rng.randf_range(0.45, 1.35)
		stars.set_instance_transform(index, Transform3D(Basis().scaled(Vector3.ONE * scale), Vector3(x, y, z)))
	star_field.multimesh = stars
	star_field.visible = false
	camera.add_child(star_field)

	cloud_layer = Node3D.new()
	cloud_layer.name = "ProceduralCloudBank"
	camera.add_child(cloud_layer)
	cloud_material = StandardMaterial3D.new()
	cloud_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cloud_material.albedo_color = Color(0.82, 0.86, 0.90, 0.56)
	cloud_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var cloud_rng := RandomNumberGenerator.new()
	cloud_rng.seed = 420127
	for index in range(22):
		var puff := MeshInstance3D.new()
		puff.name = "CloudPuff_%02d" % index
		var puff_mesh := SphereMesh.new()
		puff_mesh.radius = cloud_rng.randf_range(5.0, 10.0)
		puff_mesh.height = cloud_rng.randf_range(3.0, 6.0)
		puff.mesh = puff_mesh
		puff.position = Vector3(cloud_rng.randf_range(-125.0, 125.0), cloud_rng.randf_range(28.0, 58.0), cloud_rng.randf_range(-185.0, -145.0))
		puff.scale = Vector3(1.6, 0.55, 1.0)
		puff.material_override = cloud_material
		cloud_layer.add_child(puff)
		cloud_puffs.append(puff)

func _build_vehicle_lights() -> void:
	for side in [-1.0, 1.0]:
		var lamp := SpotLight3D.new()
		lamp.name = "HeadlightLeft" if side < 0.0 else "HeadlightRight"
		lamp.position = Vector3(side * 0.68, 1.48, -2.0)
		lamp.rotation_degrees = Vector3(-4.0, 0.0, 0.0)
		lamp.light_energy = 5.0 if "led_headlights" in Career.owned_accessories else 3.2
		lamp.spot_range = 42.0
		lamp.spot_angle = 30.0
		lamp.shadow_enabled = false
		lamp.visible = false
		truck.add_child(lamp)
		headlight_nodes.append(lamp)
		var headlight_housing := MeshInstance3D.new()
		headlight_housing.name = "HeadlightHousing_%s" % str(side)
		var housing_mesh := BoxMesh.new()
		housing_mesh.size = Vector3(0.38, 0.23, 0.10)
		headlight_housing.mesh = housing_mesh
		headlight_housing.position = Vector3(side * 0.68, 1.48, -2.015)
		headlight_housing.material_override = _mat(Color(0.025, 0.03, 0.035))
		truck.add_child(headlight_housing)
		var lens := MeshInstance3D.new()
		lens.name = "FrontHeadlightLens"
		var lens_mesh := BoxMesh.new()
		lens_mesh.size = Vector3(0.32, 0.18, 0.055)
		lens.mesh = lens_mesh
		lens.position = Vector3(side * 0.68, 1.48, -2.06)
		var lens_material := StandardMaterial3D.new()
		lens_material.albedo_color = Color(0.82, 0.88, 0.92)
		lens_material.emission_enabled = true
		lens_material.emission = Color(0.82, 0.90, 1.0)
		lens_material.emission_energy_multiplier = 0.75
		lens.material_override = lens_material
		lens.visible = false
		truck.add_child(lens)
		headlight_lenses.append(lens)

	for side in [-1.0, 1.0]:
		var brake_lamp := MeshInstance3D.new()
		brake_lamp.name = "RearBrakeLamp"
		var brake_mesh := BoxMesh.new()
		brake_mesh.size = Vector3(0.24, 0.15, 0.055)
		brake_lamp.mesh = brake_mesh
		brake_lamp.position = Vector3(side * 0.78, 1.08, 2.18)
		var brake_material := StandardMaterial3D.new()
		brake_material.albedo_color = Color(0.16, 0.015, 0.008)
		brake_material.emission_enabled = true
		brake_material.emission = Color(1.0, 0.025, 0.008)
		brake_material.emission_energy_multiplier = 0.18
		brake_lamp.material_override = brake_material
		truck.add_child(brake_lamp)
		brake_lamp_materials.append(brake_material)

		var reverse_lamp := MeshInstance3D.new()
		reverse_lamp.name = "ReverseLamp"
		var reverse_mesh := BoxMesh.new()
		reverse_mesh.size = Vector3(0.18, 0.10, 0.055)
		reverse_lamp.mesh = reverse_mesh
		reverse_lamp.position = Vector3(side * 0.48, 0.88, 2.18)
		var reverse_material := StandardMaterial3D.new()
		reverse_material.albedo_color = Color(0.08, 0.08, 0.08)
		reverse_material.emission_enabled = true
		reverse_material.emission = Color(0.85, 0.92, 1.0)
		reverse_material.emission_energy_multiplier = 0.0
		reverse_lamp.material_override = reverse_material
		truck.add_child(reverse_lamp)
		reverse_lamp_materials.append(reverse_material)

		var brake_glow := OmniLight3D.new()
		brake_glow.name = "RearBrakeGlow_%s" % str(side)
		brake_glow.position = Vector3(side * 0.78, 1.08, 2.30)
		brake_glow.light_color = Color(1.0, 0.035, 0.012)
		brake_glow.light_energy = 0.0
		brake_glow.omni_range = 3.5
		brake_glow.shadow_enabled = false
		truck.add_child(brake_glow)
		rear_brake_glows.append(brake_glow)
		var reverse_glow := OmniLight3D.new()
		reverse_glow.name = "RearReverseGlow_%s" % str(side)
		reverse_glow.position = Vector3(side * 0.48, 0.88, 2.29)
		reverse_glow.light_color = Color(0.78, 0.88, 1.0)
		reverse_glow.light_energy = 0.0
		reverse_glow.omni_range = 2.8
		reverse_glow.shadow_enabled = false
		truck.add_child(reverse_glow)
		rear_reverse_glows.append(reverse_glow)

	# Lamp housings and side markers add layered front/rear lighting details.
	for side in [-1.0, 1.0]:
		var rear_housing := MeshInstance3D.new()
		rear_housing.name = "RearLampHousing_%s" % str(side)
		var rear_housing_mesh := BoxMesh.new()
		rear_housing_mesh.size = Vector3(0.31, 0.22, 0.075)
		rear_housing.mesh = rear_housing_mesh
		rear_housing.position = Vector3(side * 0.78, 1.08, 2.225)
		rear_housing.material_override = _mat(Color(0.025, 0.028, 0.03))
		truck.add_child(rear_housing)
		var rear_marker := MeshInstance3D.new()
		rear_marker.name = "RearRunningMarker_%s" % str(side)
		var rear_marker_mesh := BoxMesh.new()
		rear_marker_mesh.size = Vector3(0.10, 0.055, 0.025)
		rear_marker.mesh = rear_marker_mesh
		rear_marker.position = Vector3(side * 0.91, 1.08, 2.17)
		var rear_marker_material := StandardMaterial3D.new()
		rear_marker_material.albedo_color = Color(0.22, 0.018, 0.01)
		rear_marker_material.emission_enabled = true
		rear_marker_material.emission = Color(0.95, 0.035, 0.012)
		rear_marker_material.emission_energy_multiplier = 0.25
		rear_marker.material_override = rear_marker_material
		truck.add_child(rear_marker)
		rear_marker_materials.append(rear_marker_material)
		var front_marker := MeshInstance3D.new()
		front_marker.name = "FrontSideMarker_%s" % str(side)
		var front_marker_mesh := BoxMesh.new()
		front_marker_mesh.size = Vector3(0.12, 0.07, 0.035)
		front_marker.mesh = front_marker_mesh
		front_marker.position = Vector3(side * 0.98, 1.02, -1.92)
		var front_marker_material := StandardMaterial3D.new()
		front_marker_material.albedo_color = Color(0.18, 0.07, 0.01)
		front_marker_material.emission_enabled = true
		front_marker_material.emission = Color(1.0, 0.30, 0.025)
		front_marker_material.emission_energy_multiplier = 0.35
		front_marker.material_override = front_marker_material
		truck.add_child(front_marker)
	var fog_lamps := SpotLight3D.new()
	fog_lamps.name = "AccessoryFogLamps"
	fog_lamps.position = Vector3(0.0, 0.78, -2.18)
	fog_lamps.rotation_degrees = Vector3(-2.0, 0.0, 0.0)
	fog_lamps.light_color = Color(0.78, 0.86, 1.0)
	fog_lamps.light_energy = 2.8
	fog_lamps.spot_range = 30.0
	fog_lamps.spot_angle = 48.0
	fog_lamps.visible = false
	truck.add_child(fog_lamps)
	accessory_light_nodes["fog_lamps"] = fog_lamps

	var roof_bar := SpotLight3D.new()
	roof_bar.name = "AccessoryRoofLEDBar"
	roof_bar.position = Vector3(0.0, 2.55, -0.45)
	roof_bar.rotation_degrees = Vector3(-5.0, 0.0, 0.0)
	roof_bar.light_energy = 7.5
	roof_bar.spot_range = 65.0
	roof_bar.spot_angle = 54.0
	roof_bar.visible = false
	truck.add_child(roof_bar)
	accessory_light_nodes["roof_led_bar"] = roof_bar

	var cab_spots := SpotLight3D.new()
	cab_spots.name = "AccessoryCabSpotlights"
	cab_spots.position = Vector3(0.0, 2.48, -0.32)
	cab_spots.rotation_degrees = Vector3(-8.0, 0.0, 0.0)
	cab_spots.light_energy = 4.8
	cab_spots.spot_range = 52.0
	cab_spots.spot_angle = 34.0
	cab_spots.visible = false
	truck.add_child(cab_spots)
	accessory_light_nodes["cab_spotlights"] = cab_spots

	var rear_work := SpotLight3D.new()
	rear_work.name = "AccessoryRearWorkLamps"
	rear_work.position = Vector3(0.0, 1.95, 2.3)
	rear_work.rotation_degrees = Vector3(-4.0, 180.0, 0.0)
	rear_work.light_energy = 4.0
	rear_work.spot_range = 32.0
	rear_work.spot_angle = 52.0
	rear_work.visible = false
	truck.add_child(rear_work)
	accessory_light_nodes["rear_work_lamps"] = rear_work

func _build_wipers() -> void:
	for side in [-1.0, 1.0]:
		var pivot := Node3D.new()
		pivot.name = "WiperPivotLeft" if side < 0.0 else "WiperPivotRight"
		pivot.position = Vector3(side * 0.52, 1.88, -2.045)
		truck.add_child(pivot)
		var arm := MeshInstance3D.new()
		arm.name = "WiperArm"
		var arm_mesh := BoxMesh.new()
		arm_mesh.size = Vector3(0.78, 0.035, 0.035)
		arm.mesh = arm_mesh
		arm.position = Vector3(-side * 0.36, 0.015, 0.0)
		arm.material_override = _mat(Color(0.12, 0.14, 0.16), 0.55, 0.72)
		pivot.add_child(arm)
		var blade := MeshInstance3D.new()
		blade.name = "WiperBlade"
		var blade_mesh := BoxMesh.new()
		blade_mesh.size = Vector3(0.84, 0.045, 0.055)
		blade.mesh = blade_mesh
		blade.position = Vector3(-side * 0.38, 0.045, -0.012)
		blade.material_override = _mat(Color(0.025, 0.03, 0.035))
		pivot.add_child(blade)
		wiper_pivots.append(pivot)

func _update_wipers(delta: float) -> void:
	if wiper_speed_mode == 0:
		for pivot in wiper_pivots:
			pivot.rotation.z = lerpf(pivot.rotation.z, 0.0, clampf(delta * 3.5, 0.0, 1.0))
		return
	var speed_rates := [0.0, 1.25, 2.55, 4.1]
	var sweep_rate: float = speed_rates[clampi(wiper_speed_mode, 0, 3)]
	if current_weather_wetness > 0.08:
		sweep_rate *= lerpf(0.85, 1.25, current_weather_wetness)
	wiper_elapsed = fposmod(wiper_elapsed + delta * sweep_rate, TAU)
	var sweep := sin(wiper_elapsed) * 0.62
	for i in range(wiper_pivots.size()):
		var direction := 1.0 if i == 0 else -1.0
		wiper_pivots[i].rotation.z = sweep * direction
	windshield_water_amount = maxf(0.0, windshield_water_amount - delta * (0.06 + sweep_rate * 0.035))
	if washer_cleaning_timer > 0.0:
		windshield_mud_amount = maxf(0.0, windshield_mud_amount - delta * sweep_rate * 0.16)
	_update_windshield_film()

func _build_windshield_effects() -> void:
	windshield_film = MeshInstance3D.new()
	windshield_film.name = "WindshieldWaterAndMudFilm"
	var film_mesh := BoxMesh.new()
	film_mesh.size = Vector3(1.60, 0.68, 0.012)
	windshield_film.mesh = film_mesh
	windshield_film.position = Vector3(0.0, 2.22, -2.012)
	windshield_film.rotation.x = -0.16
	windshield_film_material = StandardMaterial3D.new()
	windshield_film_material.albedo_color = Color(0.34, 0.29, 0.20, 0.0)
	windshield_film_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	windshield_film_material.roughness = 0.12
	windshield_film.material_override = windshield_film_material
	windshield_film.visible = false
	truck.add_child(windshield_film)

	washer_particles = GPUParticles3D.new()
	washer_particles.name = "WindshieldWasherSpray"
	washer_particles.position = Vector3(0.0, 2.08, -1.92)
	washer_particles.amount = 42
	washer_particles.lifetime = 0.48
	washer_particles.one_shot = true
	washer_particles.emitting = false
	washer_particles.local_coords = true
	var spray_process := ParticleProcessMaterial.new()
	spray_process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	spray_process.emission_box_extents = Vector3(0.72, 0.025, 0.02)
	spray_process.direction = Vector3(0.0, 0.25, -1.0)
	spray_process.spread = 18.0
	spray_process.gravity = Vector3(0.0, -0.35, 0.0)
	spray_process.initial_velocity_min = 1.2
	spray_process.initial_velocity_max = 2.4
	spray_process.scale_min = 0.018
	spray_process.scale_max = 0.04
	spray_process.color = Color(0.68, 0.82, 0.94, 0.7)
	washer_particles.process_material = spray_process
	var spray_mesh := SphereMesh.new()
	spray_mesh.radius = 0.035
	spray_mesh.height = 0.07
	var spray_material := StandardMaterial3D.new()
	spray_material.albedo_color = Color(0.68, 0.82, 0.94, 0.7)
	spray_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	spray_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spray_mesh.material = spray_material
	washer_particles.draw_pass_1 = spray_mesh
	truck.add_child(washer_particles)

func _cycle_wiper_speed() -> void:
	wiper_speed_mode = (wiper_speed_mode + 1) % 4
	if is_instance_valid(dialogue_label):
		dialogue_label.text = "WIPER: " + get_wiper_speed_name(wiper_speed_mode)

func _activate_windshield_washer() -> void:
	if not is_instance_valid(washer_particles):
		return
	washer_particles.restart()
	washer_particles.emitting = true
	washer_cleaning_timer = 2.5
	windshield_mud_amount = maxf(0.0, windshield_mud_amount - 0.42)
	windshield_water_amount = minf(1.0, windshield_water_amount + 0.35)
	if wiper_speed_mode == 0:
		wiper_speed_mode = 1
	_update_windshield_film()

func _update_windshield_film() -> void:
	windshield_film_material.albedo_color = Color(0.34, 0.29, 0.20, calculate_windshield_film_alpha(windshield_water_amount, windshield_mud_amount))
	windshield_film.visible = windshield_water_amount > 0.02 or windshield_mud_amount > 0.02

func _update_headlights() -> void:
	for lamp in headlight_nodes:
		lamp.visible = headlights_on or night_mode
	for lens in headlight_lenses:
		lens.visible = headlights_on or night_mode
	for accessory_id in accessory_light_nodes:
		var lamp := accessory_light_nodes[accessory_id] as SpotLight3D
		if is_instance_valid(lamp):
			lamp.visible = (headlights_on or night_mode) and Career.owned_accessories.has(str(accessory_id))
	_update_world_lights()

func _update_world_lights() -> void:
	for light_node in get_tree().get_nodes_in_group("night_lights"):
		if is_instance_valid(light_node):
			light_node.visible = night_mode

func _build_weather_effects() -> void:
	leaf_wind_particles = GPUParticles3D.new()
	leaf_wind_particles.name = "WindblownRoadsideLeaves"
	leaf_wind_particles.amount = 36
	leaf_wind_particles.lifetime = 3.0
	leaf_wind_particles.emitting = false
	leaf_wind_particles.local_coords = false
	leaf_wind_particles.position = Vector3(0.0, 0.3, 7.0)
	var leaf_process := ParticleProcessMaterial.new()
	leaf_process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	leaf_process.emission_box_extents = Vector3(7.0, 0.12, 4.0)
	leaf_process.direction = Vector3(0.0, 0.28, 1.0)
	leaf_process.spread = 65.0
	leaf_process.gravity = Vector3(0.0, -0.7, 0.0)
	leaf_process.initial_velocity_min = 1.2
	leaf_process.initial_velocity_max = 4.0
	leaf_process.scale_min = 0.035
	leaf_process.scale_max = 0.09
	leaf_process.color = Color(0.35, 0.23, 0.08, 0.88)
	leaf_wind_particles.process_material = leaf_process
	var leaf_mesh := BoxMesh.new()
	leaf_mesh.size = Vector3(0.12, 0.025, 0.20)
	var leaf_material := StandardMaterial3D.new()
	leaf_material.albedo_color = Color(0.35, 0.23, 0.08)
	leaf_material.roughness = 0.95
	leaf_mesh.material = leaf_material
	leaf_wind_particles.draw_pass_1 = leaf_mesh
	truck.add_child(leaf_wind_particles)
	rain_particles = GPUParticles3D.new()
	rain_particles.name = "RainParticles"
	rain_particles.amount = 105
	rain_particles.lifetime = 1.25
	rain_particles.emitting = false
	rain_particles.local_coords = true
	rain_particles.position = Vector3(0.0, 7.0, 0.0)
	var rain_process := ParticleProcessMaterial.new()
	rain_process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	rain_process.emission_box_extents = Vector3(12.0, 3.0, 28.0)
	rain_process.direction = Vector3(0.0, -1.0, 0.0)
	rain_process.spread = 4.0
	rain_process.gravity = Vector3(0.0, -12.0, 0.0)
	rain_process.initial_velocity_min = 9.0
	rain_process.initial_velocity_max = 14.0
	rain_process.scale_min = 0.025
	rain_process.scale_max = 0.04
	rain_process.color = Color(0.72, 0.82, 0.9, 0.72)
	rain_particles.process_material = rain_process
	var rain_mesh := QuadMesh.new()
	rain_mesh.size = Vector2(0.018, 0.22)
	var rain_material := StandardMaterial3D.new()
	rain_material.albedo_color = Color(0.72, 0.82, 0.9, 0.72)
	rain_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rain_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rain_mesh.material = rain_material
	rain_particles.draw_pass_1 = rain_mesh
	truck.add_child(rain_particles)

	snow_particles = GPUParticles3D.new()
	snow_particles.name = "SnowfallParticles"
	snow_particles.amount = 95
	snow_particles.lifetime = 5.0
	snow_particles.emitting = false
	snow_particles.local_coords = true
	snow_particles.position = Vector3(0.0, 9.0, -2.0)
	var snow_process := ParticleProcessMaterial.new()
	snow_process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	snow_process.emission_box_extents = Vector3(16.0, 3.0, 30.0)
	snow_process.direction = Vector3(0.0, -1.0, 0.0)
	snow_process.spread = 18.0
	snow_process.gravity = Vector3(0.0, -1.8, 0.0)
	snow_process.initial_velocity_min = 0.35
	snow_process.initial_velocity_max = 1.1
	snow_process.scale_min = 0.035
	snow_process.scale_max = 0.085
	snow_process.color = Color(0.92, 0.96, 1.0, 0.85)
	snow_particles.process_material = snow_process
	var snow_mesh := SphereMesh.new()
	snow_mesh.radius = 0.045
	snow_mesh.height = 0.09
	var snow_material := StandardMaterial3D.new()
	snow_material.albedo_color = Color(0.92, 0.96, 1.0, 0.85)
	snow_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	snow_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	snow_mesh.material = snow_material
	snow_particles.draw_pass_1 = snow_mesh
	truck.add_child(snow_particles)
	_build_tyre_spray_effects()

	# Low-cost layered mist puffs add near-field depth on the Mobile renderer.
	# This supplements distance fog; it is not physically volumetric fog.
	fog_mist_particles = GPUParticles3D.new()
	fog_mist_particles.name = "NearFieldFogMist"
	fog_mist_particles.amount = 28
	fog_mist_particles.lifetime = 9.0
	fog_mist_particles.position = Vector3(0.0, 1.1, -12.0)
	fog_mist_particles.local_coords = true
	fog_mist_particles.emitting = false
	var mist_process := ParticleProcessMaterial.new()
	mist_process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mist_process.emission_box_extents = Vector3(22.0, 2.2, 34.0)
	mist_process.direction = Vector3(0.0, 0.0, 1.0)
	mist_process.spread = 180.0
	mist_process.gravity = Vector3.ZERO
	mist_process.initial_velocity_min = 0.08
	mist_process.initial_velocity_max = 0.28
	mist_process.scale_min = 1.8
	mist_process.scale_max = 4.2
	mist_process.color = Color(0.68, 0.75, 0.82, 0.055)
	fog_mist_particles.process_material = mist_process
	var mist_mesh := SphereMesh.new()
	mist_mesh.radius = 0.5
	mist_mesh.height = 1.0
	var mist_material := StandardMaterial3D.new()
	mist_material.albedo_color = Color(0.68, 0.75, 0.82, 0.055)
	mist_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mist_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mist_material.no_depth_test = false
	mist_mesh.material = mist_material
	fog_mist_particles.draw_pass_1 = mist_mesh
	truck.add_child(fog_mist_particles)

func _build_tyre_spray_effects() -> void:
	var wheel_positions := [
		Vector3(-1.02, 0.42, -1.35),
		Vector3(1.02, 0.42, -1.35),
		Vector3(-1.02, 0.42, 1.45),
		Vector3(1.02, 0.42, 1.45)
	]
	for index in range(wheel_positions.size()):
		var spray := GPUParticles3D.new()
		spray.name = "TyreWaterSpray_%d" % index
		spray.position = wheel_positions[index]
		spray.amount = 18
		spray.lifetime = 0.48
		spray.emitting = false
		spray.local_coords = true
		var process := ParticleProcessMaterial.new()
		process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		process.emission_box_extents = Vector3(0.12, 0.06, 0.12)
		process.direction = Vector3(0.0, 0.18, 1.0)
		process.spread = 38.0
		process.gravity = Vector3(0.0, -3.5, 0.0)
		process.initial_velocity_min = 1.0
		process.initial_velocity_max = 2.8
		process.scale_min = 0.025
		process.scale_max = 0.075
		process.color = Color(0.62, 0.76, 0.84, 0.42)
		spray.process_material = process
		var droplet := SphereMesh.new()
		droplet.radius = 0.045
		droplet.height = 0.09
		var droplet_material := StandardMaterial3D.new()
		droplet_material.albedo_color = Color(0.62, 0.76, 0.84, 0.42)
		droplet_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		droplet_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		droplet.material = droplet_material
		spray.draw_pass_1 = droplet
		truck.add_child(spray)
		tyre_spray_particles.append(spray)

func _cycle_weather() -> void:
	weather_state = get_next_weather_state(weather_state)
	weather_auto_elapsed = 0.0
	weather_auto_interval = traffic_rng.randf_range(180.0, 300.0)
	_apply_weather()

func _configure_active_trip_world() -> void:
	if Career.active_trip.is_empty():
		configured_trip_id = ""
		return
	configured_trip_id = str(Career.active_trip.get("job_id", ""))
	var route_seed := int(Career.active_trip.get("road_profile_seed", abs(hash(configured_trip_id))))
	if is_instance_valid(world_streamer):
		world_streamer.set_route_profile(route_seed)
	var weather_options := ["CLEAR", "HOT", "WINDY", "CLOUDY", "MONSOON", "RAIN", "FOG", "COLD", "SNOW"]
	weather_state = weather_options[posmod(route_seed, weather_options.size())]
	weather_auto_elapsed = 0.0
	weather_auto_interval = traffic_rng.randf_range(180.0, 260.0)
	_apply_weather()

static func get_next_weather_state(current_state: String) -> String:
	var states := ["CLEAR", "HOT", "WINDY", "CLOUDY", "MONSOON", "RAIN", "FOG", "COLD", "SNOW"]
	var current_index := states.find(current_state)
	return states[(current_index + 1) % states.size()]

static func get_wiper_speed_name(mode: int) -> String:
	var names := ["OFF", "SLOW", "NORMAL", "FAST"]
	return names[clampi(mode, 0, names.size() - 1)]

static func calculate_windshield_film_alpha(water_amount: float, mud_amount: float) -> float:
	var safe_water := clampf(water_amount if is_finite(water_amount) else 0.0, 0.0, 1.0)
	var safe_mud := clampf(mud_amount if is_finite(mud_amount) else 0.0, 0.0, 1.0)
	return clampf(safe_water * 0.22 + safe_mud * 0.48, 0.0, 0.62)

static func is_dust_emission_surface(surface_name: String) -> bool:
	return surface_name in ["Kachha dirt", "Loose gravel", "Kachha gravel", "Pothole", "Temporary farm dirt"]

static func is_mud_splash_surface(surface_name: String) -> bool:
	return surface_name == "Wet mud"

static func get_dust_surface_factor(surface_name: String) -> float:
	match surface_name:
		"Kachha dirt", "Temporary farm dirt":
			return 1.0
		"Kachha gravel", "Loose gravel":
			return 0.72
		"Pothole":
			return 0.45
		_:
			return 0.0

static func calculate_dust_strength(speed_kmh: float, wetness: float, surface_factor: float) -> float:
	var safe_speed := clampf(absf(speed_kmh) if is_finite(speed_kmh) else 0.0, 0.0, 160.0)
	var safe_wetness := clampf(wetness if is_finite(wetness) else 0.0, 0.0, 1.0)
	var safe_surface := clampf(surface_factor if is_finite(surface_factor) else 0.0, 0.0, 1.0)
	var speed_factor := clampf((safe_speed - 3.0) / 32.0, 0.0, 1.0)
	return clampf(speed_factor * (1.0 - safe_wetness * 0.92) * safe_surface, 0.0, 1.0)


static func get_water_spray_surface_factor(surface_name: String) -> float:
	match surface_name:
		"Flooded road":
			return 1.0
		"River ford water":
			return 1.0
		"Puddle water":
			return 0.55
		"Wet mud":
			return 0.65
		_:
			return 0.0

static func calculate_water_spray_strength(speed_kmh: float, wetness: float, surface_factor: float) -> float:
	var safe_speed := maxf(speed_kmh, 0.0) if is_finite(speed_kmh) else 0.0
	var speed_factor := clampf((safe_speed - 4.0) / 42.0, 0.0, 1.0)
	var safe_wetness := clampf(wetness, 0.0, 1.0) if is_finite(wetness) else 0.0
	var safe_surface := clampf(surface_factor, 0.0, 1.0) if is_finite(surface_factor) else 0.0
	return clampf(speed_factor * safe_wetness * safe_surface, 0.0, 1.0)

static func weather_transition_step(current: float, target: float, delta: float, duration: float) -> float:
	var safe_duration := maxf(duration, 0.001)
	return move_toward(current, target, maxf(delta, 0.0) / safe_duration)

func _apply_weather() -> void:
	var is_rain := weather_state == "RAIN" or weather_state == "MONSOON"
	var is_fog := weather_state == "FOG" or weather_state == "COLD"
	var is_snow := weather_state == "SNOW"
	var is_hot := weather_state == "HOT"
	var is_windy := weather_state == "WINDY"
	var is_cloudy := weather_state in ["CLOUDY", "MONSOON", "RAIN", "FOG"]
	target_weather_wetness = 0.92 if weather_state == "MONSOON" else 1.0 if weather_state == "RAIN" else 0.35 if is_snow else 0.0
	target_weather_snow = 0.55 if is_snow else 0.0
	target_weather_fog = 0.004 if is_rain else 0.010 if weather_state == "FOG" else 0.007 if weather_state == "COLD" else 0.0018
	target_weather_friction = 0.82 if is_rain else 0.25 if is_fog else 0.35 if is_snow else 0.0
	target_weather_ambient = Color(0.22, 0.25, 0.34) if night_mode else Color(0.78, 0.67, 0.48) if is_hot else Color(0.50, 0.59, 0.68) if is_cloudy else Color(0.62, 0.68, 0.78)
	wind_strength = 1.0 if is_windy else 0.72 if is_rain else 0.25 if is_cloudy else 0.12
	if is_instance_valid(cloud_layer):
		cloud_layer.visible = is_cloudy or is_windy or is_hot
	if is_instance_valid(cloud_material):
		cloud_material.albedo_color = Color(0.36, 0.41, 0.48, 0.82) if is_rain or is_fog else Color(0.72, 0.77, 0.82, 0.66) if is_cloudy else Color(0.88, 0.82, 0.69, 0.48)
	if is_instance_valid(star_field):
		star_field.visible = night_mode and not is_cloudy and not is_rain
	if is_instance_valid(sun_visual):
		sun_visual.visible = not night_mode
	rain_particles.emitting = current_weather_wetness > 0.01 or target_weather_wetness > 0.01
	snow_particles.emitting = current_weather_snow > 0.01 or target_weather_snow > 0.01
	fog_mist_particles.emitting = current_weather_fog > 0.0025 or target_weather_fog > 0.0025
	world_environment.environment.fog_enabled = true
	world_environment.environment.fog_light_color = Color(0.58, 0.66, 0.72) if is_rain else Color(0.68, 0.75, 0.84)
	for puddle in get_tree().get_nodes_in_group("rain_puddles"):
		if is_instance_valid(puddle):
			puddle.visible = is_rain or current_weather_wetness > 0.12

func _update_cloud_and_wind_effects(delta: float) -> void:
	if is_instance_valid(cloud_layer) and cloud_layer.visible:
		cloud_layer.position.x = fposmod(cloud_layer.position.x + wind_strength * delta * 0.8, 40.0) - 20.0
		for index in range(cloud_puffs.size()):
			var puff := cloud_puffs[index]
			if is_instance_valid(puff):
				puff.position.x += wind_strength * delta * (0.35 + float(index % 4) * 0.12)
				if puff.position.x > 140.0:
					puff.position.x = -140.0
	if is_instance_valid(leaf_wind_particles):
		var moving_air := clampf(absf(truck.current_speed_kmh) / 100.0, 0.0, 1.0) if is_instance_valid(truck) else 0.0
		var rural_surface := is_instance_valid(truck) and (truck.road_surface_name.contains("dirt") or truck.road_surface_name.contains("gravel") or truck.road_surface_name.contains("mud"))
		var exhaust_air := 0.18 if is_instance_valid(truck) and truck.engine_running and truck.engine_rpm > 900.0 else 0.0
		var leaf_lift := clampf(maxf(wind_strength, moving_air + exhaust_air), 0.0, 1.0)
		leaf_wind_particles.amount_ratio = leaf_lift
		leaf_wind_particles.emitting = leaf_lift > 0.42 and rural_surface

func _update_windshield_surface(delta: float) -> void:
	if not is_instance_valid(truck):
		return
	washer_cleaning_timer = maxf(0.0, washer_cleaning_timer - delta)
	if current_weather_wetness > 0.08:
		windshield_water_amount = minf(1.0, windshield_water_amount + delta * current_weather_wetness * 0.10)
	var surface := truck.road_surface_name.to_lower()
	if surface.contains("mud") or surface.contains("dirt"):
		windshield_mud_amount = minf(1.0, windshield_mud_amount + delta * clampf(absf(truck.current_speed_kmh) / 180.0, 0.0, 0.12))
	_update_windshield_film()

func _update_weather_transition(delta: float) -> void:
	var wet_before := current_weather_wetness
	var snow_before := current_weather_snow
	current_weather_wetness = weather_transition_step(current_weather_wetness, target_weather_wetness, delta, 42.0)
	current_weather_snow = weather_transition_step(current_weather_snow, target_weather_snow, delta, 90.0)
	current_weather_fog = move_toward(current_weather_fog, target_weather_fog, delta * 0.00022)
	current_weather_friction = weather_transition_step(current_weather_friction, target_weather_friction, delta, 42.0)
	current_weather_ambient = current_weather_ambient.lerp(target_weather_ambient, clampf(delta / 35.0, 0.0, 1.0))
	var env := world_environment.environment
	env.fog_density = current_weather_fog
	for traffic_node in get_tree().get_nodes_in_group("traffic"):
		if is_instance_valid(traffic_node) and traffic_node.has_method("set_weather_conditions"):
			traffic_node.set_weather_conditions(current_weather_fog, current_weather_wetness)
	env.ambient_light_color = current_weather_ambient
	rain_particles.amount_ratio = current_weather_wetness
	snow_particles.amount_ratio = current_weather_snow
	fog_mist_particles.amount_ratio = clampf(current_weather_fog / 0.010, 0.0, 1.0)
	# Keep emitters alive during the fade-out, then stop them to avoid idle GPU work.
	rain_particles.emitting = current_weather_wetness > 0.01 or target_weather_wetness > 0.01
	snow_particles.emitting = current_weather_snow > 0.01 or target_weather_snow > 0.01
	fog_mist_particles.emitting = current_weather_fog > 0.0025 or target_weather_fog > 0.0025
	truck.set_weather_condition(current_weather_friction)
	if is_instance_valid(world_streamer) and (absf(wet_before - current_weather_wetness) > 0.002 or absf(snow_before - current_weather_snow) > 0.002):
		world_streamer.set_weather_wetness(current_weather_wetness)
		world_streamer.set_snow_cover(current_weather_snow)

func _spawn_trailer() -> void:
	trailer = TRAILER_SCENE.instantiate() as CargoTrailer
	add_child(trailer)
	# Delivery metadata may select a validated trailer GLB. Keep the current
	# box-trailer scene model as the safe default until other authored assets exist.
	var trailer_asset_key := str(Career.active_trip.get("trailer_visual_asset_key", "box_cargo_trailer.glb")) if not Career.active_trip.is_empty() else "box_cargo_trailer.glb"
	var trailer_visual_scale_value: Variant = Career.active_trip.get("trailer_visual_scale", Vector3(0.88, 0.88, 0.88)) if not Career.active_trip.is_empty() else Vector3(0.88, 0.88, 0.88)
	var trailer_visual_scale: Vector3 = trailer_visual_scale_value if trailer_visual_scale_value is Vector3 else Vector3(0.88, 0.88, 0.88)
	if not Career.active_trip.is_empty():
		var selected_trailer_type := str(Career.active_trip.get("trailer_type", "box"))
		if selected_trailer_type != "box":
			var trailer_visual_loader := trailer.get_node_or_null("GeneratedVisualLoader") as GeneratedVehicleVisualLoader
			if trailer_visual_loader != null:
				trailer_visual_loader.set_model_path("")
		trailer.apply_catalog_profile(Career.active_trip)
		if selected_trailer_type == "box":
			trailer.apply_visual_asset_key(trailer_asset_key, trailer_visual_scale)
	else:
		trailer.apply_visual_asset_key(trailer_asset_key, trailer_visual_scale)
	trailer.global_position = truck.global_position + truck.global_transform.basis * Vector3(0.0, 0.05, 4.65)
	trailer.global_rotation = truck.global_rotation
	var saved_load := float(Career.active_trip.get("weight_kg", 0.0)) if not Career.active_trip.is_empty() else 0.0
	trailer.load_cargo(saved_load)
	truck.set_towed_mass(0.0)
	# A new free-roam session starts with a physically separate empty trailer.
	# A saved active delivery restores its coupled trailer automatically.
	if not Career.active_trip.is_empty():
		_attach_trailer(true)

func _attach_trailer(automatic: bool = false) -> bool:
	if not is_instance_valid(truck) or not is_instance_valid(trailer) or trailer_attached:
		return false
	if absf(truck.current_speed_kmh) > 1.0:
		if not automatic:
			dialogue_label.text = "ट्रेलर जोड़ने से पहले ट्रक पूरी तरह रोकें।"
		return false
	var truck_hitch_anchor := truck.global_transform * Vector3(0.0, 0.95, 2.65)
	var trailer_hitch_anchor := trailer.global_transform * Vector3(0.0, 0.9, -2.0)
	var truck_forward := -truck.global_transform.basis.z
	var trailer_forward := -trailer.global_transform.basis.z
	if not CargoTrailer.is_hitch_alignment_valid(truck_hitch_anchor, trailer_hitch_anchor, 1.0) or not CargoTrailer.is_hitch_orientation_valid(truck_forward, trailer_forward, 20.0):
		if not automatic:
			dialogue_label.text = "ट्रक को ट्रेलर के आगे वाले कपलिंग पॉइंट से सीधा अलाइन करें।"
		return false
	trailer_hitch = PinJoint3D.new()
	trailer_hitch.name = "TrailerHitch"
	add_child(trailer_hitch)
	trailer_hitch.global_position = CargoTrailer.calculate_hitch_pivot(truck_hitch_anchor, trailer_hitch_anchor)
	trailer_hitch.node_a = truck.get_path()
	trailer_hitch.node_b = trailer.get_path()
	trailer_attached = true
	trailer.set_tractor_body(truck)
	truck.set_towed_mass(trailer.mass)
	if not automatic:
		dialogue_label.text = "ट्रेलर लॉक हो गया। कपलिंग जाँच पूरी।"
	return true

func _detach_trailer() -> bool:
	if not trailer_attached or not is_instance_valid(trailer_hitch) or absf(truck.current_speed_kmh) > 1.0:
		return false
	trailer_hitch.queue_free()
	trailer_hitch = null
	trailer_attached = false
	trailer.set_tractor_body(null)
	truck.set_towed_mass(0.0)
	dialogue_label.text = "ट्रेलर सुरक्षित रूप से अलग किया गया।"
	return true

func _try_trailer_coupling() -> bool:
	if not is_instance_valid(trailer):
		return false
	if not trailer_attached and truck.global_position.distance_to(trailer.global_position) > 9.0:
		return false
	if trailer_attached:
		if not Career.active_trip.is_empty():
			dialogue_label.text = "सक्रिय डिलीवरी के दौरान ट्रेलर अलग नहीं कर सकते।"
			return true
		if absf(truck.current_speed_kmh) > 1.0:
			dialogue_label.text = "ट्रेलर अलग करने से पहले ट्रक रोकें।"
			return true
		_detach_trailer()
		return true
	_attach_trailer(false)
	return true


func _build_exhaust_effect() -> void:
	exhaust_particles = GPUParticles3D.new()
	exhaust_particles.name = "DieselExhaustSmoke"
	exhaust_particles.position = Vector3(0.72, 1.35, 1.05)
	exhaust_particles.amount = 36
	exhaust_particles.lifetime = 1.8
	exhaust_particles.emitting = true
	exhaust_particles.local_coords = false
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = 0.045
	process.direction = Vector3(0.0, 1.0, 0.35)
	process.spread = 18.0
	process.gravity = Vector3(0.0, 1.1, 0.0)
	process.initial_velocity_min = 0.25
	process.initial_velocity_max = 0.75
	process.scale_min = 0.07
	process.scale_max = 0.22
	process.color = Color(0.28, 0.30, 0.31, 0.36)
	exhaust_particles.process_material = process
	var puff := SphereMesh.new()
	puff.radius = 0.12
	puff.height = 0.24
	var smoke_material := StandardMaterial3D.new()
	smoke_material.albedo_color = Color(0.32,0.34,0.36,0.32)
	smoke_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smoke_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	puff.material = smoke_material
	exhaust_particles.draw_pass_1 = puff
	truck.add_child(exhaust_particles)

func _update_terrain_tracks() -> void:
	if truck.road_surface_name not in ["Kachha dirt", "Wet mud", "Loose gravel", "Kachha gravel"]:
		terrain_track_last_position = truck.global_position
		return
	var track_spacing := 2.6 if GameSettings.graphics_quality == "LOW" else 1.8 if GameSettings.graphics_quality == "MEDIUM" else 1.35
	if truck.global_position.distance_to(terrain_track_last_position) < track_spacing:
		return
	terrain_track_last_position = truck.global_position
	var side_y := -0.34 if absf(truck.global_position.x) > 7.0 else -0.015
	var track_material := StandardMaterial3D.new()
	track_material.albedo_color = Color(0.12, 0.085, 0.052, 0.82) if truck.road_surface_name != "Loose gravel" else Color(0.25, 0.22, 0.17, 0.78)
	track_material.roughness = 1.0
	track_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for side in [-1.0, 1.0]:
		var mark := MeshInstance3D.new()
		mark.name = "DynamicDeformedTyreRut"
		mark.mesh = _make_deformed_rut_mesh(0.34, 1.65, 0.075)
		mark.material_override = track_material
		mark.global_position = truck.to_global(Vector3(side * 0.94, -0.46, 1.0))
		mark.global_position.y = side_y
		mark.global_rotation.y = truck.global_rotation.y
		add_child(mark)
		terrain_track_marks.append(mark)
	var track_limit := GameSettings.quality_int(24, 56, 96, 128)
	while terrain_track_marks.size() > track_limit:
		var oldest: MeshInstance3D = terrain_track_marks.pop_front()
		if is_instance_valid(oldest):
			oldest.queue_free()

func _make_deformed_rut_mesh(width: float, length: float, depth: float) -> ArrayMesh:
	# A shallow cross-section trough gives each wheel pass a visible rut profile.
	# This is persistent visual deformation, not a deforming physics collision mesh.
	var half_width := maxf(width, 0.08) * 0.5
	var half_length := maxf(length, 0.2) * 0.5
	var rut_depth := clampf(depth, 0.01, 0.18)
	var x_positions := [-half_width, -half_width * 0.5, 0.0, half_width * 0.5, half_width]
	var y_positions := [0.0, -rut_depth * 0.58, -rut_depth, -rut_depth * 0.58, 0.0]
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in range(2):
		var z := -half_length if row == 0 else half_length
		for column in range(5):
			surface.set_uv(Vector2(float(column) / 4.0, float(row)))
			surface.add_vertex(Vector3(x_positions[column], y_positions[column], z))
	for column in range(4):
		var a := column
		var b := column + 1
		var c := column + 6
		var d := column + 5
		surface.add_index(a)
		surface.add_index(b)
		surface.add_index(c)
		surface.add_index(a)
		surface.add_index(c)
		surface.add_index(d)
	surface.generate_normals()
	return surface.commit()

func _build_dust_effects() -> void:
	dust_particles = GPUParticles3D.new()
	dust_particles.name = "OffroadDustTrail"
	dust_particles.position = Vector3(0.0, 0.45, 2.65)
	dust_particles.amount = 34
	dust_particles.lifetime = 1.6
	dust_particles.emitting = false
	dust_particles.local_coords = false
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(1.05, 0.16, 0.55)
	process.direction = Vector3(0.0, 0.35, 1.0)
	process.spread = 48.0
	process.gravity = Vector3(0.0, 0.42, 0.0)
	process.initial_velocity_min = 0.45
	process.initial_velocity_max = 2.2
	process.scale_min = 0.12
	process.scale_max = 0.42
	process.color = Color(0.48, 0.36, 0.23, 0.38)
	dust_particles.process_material = process
	var dust_mesh := SphereMesh.new()
	dust_mesh.radius = 0.18
	dust_mesh.height = 0.36
	var dust_material := StandardMaterial3D.new()
	dust_material.albedo_color = Color(0.48, 0.36, 0.23, 0.38)
	dust_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dust_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dust_mesh.material = dust_material
	dust_particles.draw_pass_1 = dust_mesh
	truck.add_child(dust_particles)

func _build_water_splash_effect() -> void:
	water_splash_particles = GPUParticles3D.new()
	water_splash_particles.name = "RoadWaterSplash"
	water_splash_particles.position = Vector3(0.0, 0.18, 0.0)
	water_splash_particles.amount = 24
	water_splash_particles.lifetime = 0.7
	water_splash_particles.emitting = false
	water_splash_particles.local_coords = false
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(1.5, 0.08, 1.8)
	process.direction = Vector3(0.0, 0.65, 0.0)
	process.spread = 62.0
	process.gravity = Vector3(0.0, -3.4, 0.0)
	process.initial_velocity_min = 0.8
	process.initial_velocity_max = 3.2
	process.scale_min = 0.035
	process.scale_max = 0.11
	process.color = Color(0.62, 0.78, 0.86, 0.55)
	water_splash_particles.process_material = process
	var droplet := SphereMesh.new()
	droplet.radius = 0.055
	droplet.height = 0.11
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.62, 0.78, 0.86, 0.55)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	droplet.material = material
	water_splash_particles.draw_pass_1 = droplet
	truck.add_child(water_splash_particles)

func _build_mud_effects() -> void:
	mud_splash_particles = GPUParticles3D.new()
	mud_splash_particles.name = "MudSplashParticles"
	mud_splash_particles.position = Vector3(0.0, 0.28, 1.25)
	mud_splash_particles.amount = 20
	mud_splash_particles.lifetime = 0.85
	mud_splash_particles.emitting = false
	mud_splash_particles.local_coords = false
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(1.35, 0.12, 1.65)
	process.direction = Vector3(0.0, 0.45, 0.6)
	process.spread = 58.0
	process.gravity = Vector3(0.0, -5.2, 0.0)
	process.initial_velocity_min = 0.8
	process.initial_velocity_max = 3.0
	process.scale_min = 0.05
	process.scale_max = 0.19
	process.color = Color(0.20, 0.12, 0.065, 0.78)
	mud_splash_particles.process_material = process
	var clump := SphereMesh.new()
	clump.radius = 0.09
	clump.height = 0.18
	var mud_material := StandardMaterial3D.new()
	mud_material.albedo_color = Color(0.20, 0.12, 0.065, 0.78)
	mud_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mud_material.roughness = 1.0
	clump.material = mud_material
	mud_splash_particles.draw_pass_1 = clump
	truck.add_child(mud_splash_particles)
	for side in [-1.0, 1.0]:
		var overlay := MeshInstance3D.new()
		overlay.name = "AccumulatedMudSide"
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.035, 0.52, 3.0)
		overlay.mesh = mesh
		overlay.position = Vector3(side * 1.09, 0.46, 0.45)
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.18, 0.105, 0.045, 0.0)
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.roughness = 1.0
		overlay.material_override = material
		truck.add_child(overlay)
		mud_body_overlay_materials.append(material)
	# Mud coats the rotating tyre surfaces as well as the lower body panels.
	for wheel in truck.find_children("*", "VehicleWheel3D", true, false):
		for patch_index in range(8):
			var patch := MeshInstance3D.new()
			patch.name = "TyreMudPatch_%d" % patch_index
			var patch_mesh := SphereMesh.new()
			patch_mesh.radius = 0.075
			patch_mesh.height = 0.055
			patch.mesh = patch_mesh
			var angle := TAU * float(patch_index) / 8.0
			patch.position = Vector3(0.0, cos(angle) * 0.455, sin(angle) * 0.455)
			var patch_material := StandardMaterial3D.new()
			patch_material.albedo_color = Color(0.16, 0.095, 0.045, 0.0)
			patch_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			patch_material.roughness = 1.0
			patch.material_override = patch_material
			wheel.add_child(patch)
			mud_tyre_overlay_materials.append(patch_material)

static func calculate_mud_accumulation(current: float, delta: float, speed_kmh: float, surface_name: String, raining: bool) -> float:
	var safe_current := clampf(current if is_finite(current) else 0.0, 0.0, 1.0)
	var safe_delta := clampf(delta if is_finite(delta) else 0.0, 0.0, 0.25)
	var safe_speed := clampf(absf(speed_kmh) if is_finite(speed_kmh) else 0.0, 0.0, 160.0)
	var pickup_rate := 0.0
	match surface_name:
		"Wet mud":
			pickup_rate = 0.034
		"Kachha dirt", "Temporary farm dirt":
			pickup_rate = 0.021
		"Kachha gravel", "Loose gravel":
			pickup_rate = 0.009
		"River ford water", "Flooded road":
			pickup_rate = 0.014
	if pickup_rate > 0.0 and safe_speed > 4.0:
		var speed_factor := clampf(safe_speed / 35.0, 0.0, 2.0)
		return clampf(safe_current + safe_delta * pickup_rate * speed_factor, 0.0, 1.0)
	if raining:
		return maxf(0.0, safe_current - safe_delta * 0.035)
	return safe_current

static func calculate_mud_visual_alpha(accumulation: float, coverage: float) -> float:
	var safe_accumulation := clampf(accumulation if is_finite(accumulation) else 0.0, 0.0, 1.0)
	var safe_coverage := clampf(coverage if is_finite(coverage) else 0.0, 0.0, 1.0)
	return safe_accumulation * safe_coverage

func _update_mud_accumulation(delta: float) -> void:
	mud_accumulation = calculate_mud_accumulation(mud_accumulation, delta, truck.current_speed_kmh, truck.road_surface_name, weather_state == "RAIN")
	var body_mud_alpha := calculate_mud_visual_alpha(mud_accumulation, 0.46)
	for material in mud_body_overlay_materials:
		material.albedo_color = Color(0.18, 0.105, 0.045, body_mud_alpha)
	var tyre_mud_alpha := calculate_mud_visual_alpha(mud_accumulation, 0.78)
	for material in mud_tyre_overlay_materials:
		material.albedo_color = Color(0.16, 0.095, 0.045, tyre_mud_alpha)
	truck.set_mud_contamination(mud_accumulation)

func _build_indicator_lamps() -> void:
	for side in [-1.0, 1.0]:
		for end_z in [-1.0, 1.0]:
			var lamp := MeshInstance3D.new()
			lamp.name = "Indicator_%s_%s" % ["Left" if side < 0.0 else "Right", "Front" if end_z < 0.0 else "Rear"]
			var mesh := BoxMesh.new()
			mesh.size = Vector3(0.19, 0.12, 0.055)
			lamp.mesh = mesh
			lamp.position = Vector3(side * 0.98, 0.99, end_z * 2.04)
			var material := StandardMaterial3D.new()
			material.albedo_color = Color(0.12, 0.07, 0.02)
			material.roughness = 0.3
			material.emission_enabled = true
			material.emission = Color(1.0, 0.28, 0.025)
			material.emission_energy_multiplier = 0.0
			lamp.material_override = material
			truck.add_child(lamp)
			indicator_lamps.append(lamp)
			indicator_materials.append(material)

func _update_vehicle_effects(delta: float) -> void:
	indicator_elapsed += delta
	if indicator_elapsed >= 0.45:
		indicator_elapsed = 0.0
		indicator_lit = not indicator_lit
	var steering_wheel := truck.get_node_or_null("CabinInterior/SteeringWheel") as MeshInstance3D
	if steering_wheel != null:
		steering_wheel.rotation.z = lerpf(steering_wheel.rotation.z, -truck.steering * 1.35, clampf(delta * 8.0, 0.0, 1.0))
	var instrument_readout := truck.get_node_or_null("CabinInterior/InstrumentReadout") as Label3D
	if instrument_readout != null:
		instrument_readout.text = "%03d km/h  |  %04d RPM\nG%d  |  %03d L" % [int(absf(truck.current_speed_kmh)), int(truck.engine_rpm), truck.current_gear, int(truck.fuel_litres)]
		instrument_readout.modulate = Color(1.0, 0.32, 0.16) if not truck.engine_running else Color(0.35, 0.95, 0.82)
	var brake_active := truck.brake > 1.0 or (Input.is_action_pressed("brake") and absf(truck.current_speed_kmh) > 1.0)
	for material in brake_lamp_materials:
		material.emission_energy_multiplier = 2.2 if brake_active else 0.18
	for material in reverse_lamp_materials:
		material.emission_energy_multiplier = 1.8 if truck.reverse_selected and truck.engine_running else 0.0
	for glow in rear_brake_glows:
		glow.light_energy = 0.75 if brake_active else 0.0
	for glow in rear_reverse_glows:
		glow.light_energy = 0.45 if truck.reverse_selected and truck.engine_running else 0.0
	for material in rear_marker_materials:
		material.emission_energy_multiplier = 0.45 if night_mode else 0.18
	var left_active := truck.indicator_left or truck.hazards_enabled
	var right_active := truck.indicator_right or truck.hazards_enabled
	for i in range(indicator_materials.size()):
		var active := left_active if i < 2 else right_active
		indicator_materials[i].emission_energy_multiplier = 2.2 if active and indicator_lit else 0.0
	if is_instance_valid(exhaust_particles):
		var load_ratio := clampf(truck.cargo_mass_kg / 40000.0, 0.0, 1.0)
		var throttle := Input.get_action_strength("accelerate") if truck.controls_enabled else 0.0
		exhaust_particles.amount = 14 + int(throttle * 28.0 + load_ratio * 12.0)
		exhaust_particles.emitting = truck.engine_running
	var dust_strength := calculate_dust_strength(absf(truck.current_speed_kmh), current_weather_wetness, get_dust_surface_factor(truck.road_surface_name))
	if is_instance_valid(dust_particles):
		dust_particles.emitting = dust_strength > 0.04
		var dust_min := GameSettings.quality_int(8, 14, 20, 28)
		var dust_max := GameSettings.quality_int(16, 30, 46, 64)
		dust_particles.amount = clampi(int(round(lerpf(float(dust_min), float(dust_max), dust_strength))), dust_min, dust_max)
	_update_mud_accumulation(delta)
	var surface_spray_factor := get_water_spray_surface_factor(truck.road_surface_name)
	var rain_factor := current_weather_wetness if weather_state in ["RAIN", "MONSOON"] else 0.0
	var spray_strength := calculate_water_spray_strength(absf(truck.current_speed_kmh), rain_factor, surface_spray_factor)
	var spray_active := spray_strength > 0.04
	if is_instance_valid(water_splash_particles):
		water_splash_particles.emitting = spray_active
		water_splash_particles.amount = int(round(lerpf(float(GameSettings.quality_int(8, 16, 24, 36)) * 0.35, float(GameSettings.quality_int(8, 16, 24, 36)), spray_strength)))
		var splash_process := water_splash_particles.process_material as ParticleProcessMaterial
		if splash_process != null:
			splash_process.initial_velocity_min = lerpf(0.5, 2.0, spray_strength)
			splash_process.initial_velocity_max = lerpf(1.4, 5.2, spray_strength)
	if is_instance_valid(mud_splash_particles):
		var mud_wetness := maxf(current_weather_wetness, mud_accumulation * 0.75)
		var mud_strength := calculate_water_spray_strength(absf(truck.current_speed_kmh), mud_wetness, get_water_spray_surface_factor(truck.road_surface_name))
		mud_splash_particles.emitting = mud_strength > 0.04 and mud_accumulation > 0.015
		mud_splash_particles.amount = int(round(lerpf(3.0, float(GameSettings.quality_int(6, 12, 20, 30)), mud_strength)))
		var mud_process := mud_splash_particles.process_material as ParticleProcessMaterial
		if mud_process != null:
			mud_process.initial_velocity_min = lerpf(0.35, 1.15, mud_strength)
			mud_process.initial_velocity_max = lerpf(1.1, 3.8, mud_strength)
			mud_process.spread = lerpf(42.0, 68.0, mud_strength)
	var spray_limit := GameSettings.quality_int(16, 28, 40, 52)
	for spray in tyre_spray_particles:
		spray.emitting = spray_active
		spray.amount = clampi(int(round(lerpf(4.0, float(spray_limit), spray_strength))), 4, spray_limit)
		var spray_process := spray.process_material as ParticleProcessMaterial
		if spray_process != null:
			spray_process.initial_velocity_min = lerpf(0.45, 2.0, spray_strength)
			spray_process.initial_velocity_max = lerpf(1.0, 4.8, spray_strength)
			spray_process.spread = lerpf(24.0, 52.0, spray_strength)

func _check_rollover(delta: float) -> void:
	if recovery_in_progress or not is_instance_valid(truck):
		return
	var upright_dot := truck.global_transform.basis.y.dot(Vector3.UP)
	if upright_dot < 0.38:
		rollover_elapsed += delta
	else:
		rollover_elapsed = 0.0
	if is_instance_valid(recovery_button):
		recovery_button.visible = rollover_elapsed >= 1.0
	if rollover_elapsed >= 1.0:
		truck.controls_enabled = false

static func can_start_crane_recovery(balance: int, fee: int, trailer_is_attached: bool, rollover_ready: bool, already_recovering: bool) -> bool:
	return fee >= 0 and balance >= fee and not trailer_is_attached and rollover_ready and not already_recovering

static func is_safe_recovery_surface(ground_normal: Vector3, has_static_ground: bool) -> bool:
	return has_static_ground and ground_normal.is_finite() and ground_normal.length_squared() > 0.0001 and ground_normal.normalized().dot(Vector3.UP) >= 0.65

static func calculate_crane_recovery_pose(position: Vector3, yaw: float, lift_height: float = 0.65, ground_normal: Vector3 = Vector3.UP) -> Dictionary:
	if not position.is_finite() or not is_finite(yaw) or not is_safe_recovery_surface(ground_normal, true):
		return {"position": Vector3.ZERO, "rotation": Vector3.ZERO, "valid": false}
	var safe_lift := clampf(lift_height, 0.25, 2.0) if is_finite(lift_height) else 0.65
	return {
		"position": position + ground_normal.normalized() * safe_lift,
		"rotation": Vector3(0.0, yaw, 0.0),
		"valid": true
	}

func _find_safe_recovery_pose(origin: Vector3, yaw: float) -> Dictionary:
	if not origin.is_finite() or not is_instance_valid(truck) or not is_inside_tree():
		return {"position": Vector3.ZERO, "rotation": Vector3.ZERO, "valid": false}
	var query := PhysicsRayQueryParameters3D.create(origin + Vector3.UP * 12.0, origin - Vector3.UP * 24.0)
	var excluded: Array[RID] = [truck.get_rid()]
	if is_instance_valid(trailer):
		excluded.append(trailer.get_rid())
	query.exclude = excluded
	query.collide_with_areas = false
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return {"position": Vector3.ZERO, "rotation": Vector3.ZERO, "valid": false}
	var ground := hit.get("collider") as Node
	var ground_normal: Vector3 = hit.get("normal", Vector3.ZERO)
	if not is_instance_valid(ground) or not ground is StaticBody3D:
		return {"position": Vector3.ZERO, "rotation": Vector3.ZERO, "valid": false}
	if not is_safe_recovery_surface(ground_normal, true):
		return {"position": Vector3.ZERO, "rotation": Vector3.ZERO, "valid": false}
	var ground_position: Vector3 = hit.get("position", Vector3.ZERO)
	return calculate_crane_recovery_pose(ground_position, yaw, 1.15, ground_normal)

func _recover_truck_with_crane() -> void:
	const RECOVERY_FEE := 5000
	if not can_start_crane_recovery(Career.balance, RECOVERY_FEE, trailer_attached, rollover_elapsed >= 1.0, recovery_in_progress):
		if trailer_attached:
			dialogue_label.text = "क्रेन रिकवरी से पहले ट्रेलर को सुरक्षित रूप से अलग करें।"
		elif Career.balance < RECOVERY_FEE:
			dialogue_label.text = "क्रेन रिकवरी के लिए ₹5,000 चाहिए। पहले कमाई करें या सर्विस शुल्क जुटाएँ।"
		return
	var original_position := truck.global_position
	var recovery_pose := _find_safe_recovery_pose(original_position, truck.global_rotation.y)
	if not bool(recovery_pose.get("valid", false)):
		dialogue_label.text = "इस जगह क्रेन रिकवरी सुरक्षित नहीं है। ट्रक को समतल स्थिर जमीन पर लाएँ।"
		return
	recovery_in_progress = true
	truck.controls_enabled = false
	truck.freeze = true
	if is_instance_valid(recovery_button):
		recovery_button.disabled = true
		recovery_button.text = "CRANE IS RECOVERING..."
	var crane := Node3D.new()
	crane.name = "RecoveryCraneTruck"
	crane.global_position = truck.global_position + Vector3(6.0, 0.0, 0.0)
	add_child(crane)
	_add_traffic_box(crane, "CraneCarrier", Vector3(0,0.85,0), Vector3(2.25,1.35,5.8), _mat(Color(0.82,0.62,0.08)))
	_add_traffic_box(crane, "CraneCab", Vector3(0,1.65,-1.75), Vector3(1.85,1.55,1.8), _mat(Color(0.86,0.68,0.10)))
	var boom := MeshInstance3D.new()
	var boom_mesh := BoxMesh.new()
	boom_mesh.size = Vector3(0.38,0.38,5.5)
	boom.mesh = boom_mesh
	boom.position = Vector3(0,3.0,-0.8)
	boom.rotation.x = -0.45
	boom.material_override = _mat(Color(0.22,0.24,0.25))
	crane.add_child(boom)
	var cable := MeshInstance3D.new()
	var cable_mesh := CylinderMesh.new()
	cable_mesh.top_radius = 0.025
	cable_mesh.bottom_radius = 0.025
	cable_mesh.height = 3.2
	cable.mesh = cable_mesh
	cable.position = Vector3(0,1.55,-2.4)
	cable.material_override = _mat(Color(0.07,0.07,0.07))
	crane.add_child(cable)
	var hook := MeshInstance3D.new()
	var hook_mesh := TorusMesh.new()
	hook_mesh.inner_radius = 0.10
	hook_mesh.outer_radius = 0.16
	hook_mesh.rings = 8
	hook_mesh.ring_segments = 10
	hook.mesh = hook_mesh
	hook.position = Vector3(0,0.0,-2.4)
	hook.rotation_degrees.x = 90.0
	hook.material_override = _mat(Color(0.18,0.18,0.18))
	crane.add_child(hook)
	if not bool(recovery_pose.get("valid", false)):
		truck.freeze = false
		truck.controls_enabled = true
		recovery_in_progress = false
		if is_instance_valid(crane):
			crane.queue_free()
		if is_instance_valid(recovery_button):
			recovery_button.disabled = false
			recovery_button.text = "🚧 CRANE RECOVERY  |  ₹5,000"
		dialogue_label.text = "रिकवरी स्थान अमान्य है। सुरक्षित जगह पर दोबारा प्रयास करें।"
		return
	var safe_recovery_position: Vector3 = recovery_pose.position
	var upright_rotation: Vector3 = recovery_pose.rotation
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(hook, "position:y", -0.9, 1.2)
	tween.parallel().tween_property(cable, "scale:y", 1.45, 1.2)
	tween.tween_interval(0.45)
	tween.tween_property(truck, "global_position", original_position + Vector3(0.0, 1.35, 0.0), 1.3)
	tween.parallel().tween_property(truck, "global_rotation", upright_rotation, 1.3)
	tween.tween_property(hook, "position:y", 0.0, 1.2)
	tween.parallel().tween_property(cable, "scale:y", 1.0, 1.2)
	await tween.finished
	truck.global_position = safe_recovery_position
	truck.global_rotation = upright_rotation
	truck.linear_velocity = Vector3.ZERO
	truck.angular_velocity = Vector3.ZERO
	truck.current_speed_kmh = 0.0
	truck.freeze = false
	truck.controls_enabled = true
	truck.sleeping = false
	Career.balance -= RECOVERY_FEE
	Career.save_career()
	_save_driving_state()
	rollover_elapsed = 0.0
	if is_instance_valid(recovery_button):
		recovery_button.visible = false
		recovery_button.disabled = false
		recovery_button.text = "🚧 CRANE RECOVERY  |  ₹5,000"
	dialogue_label.text = "क्रेन रिकवरी पूरी। सर्विस शुल्क ₹5,000।"
	await get_tree().create_timer(2.0).timeout
	if is_instance_valid(crane):
		crane.queue_free()
	recovery_in_progress = false

func _notify_traffic_horn() -> void:
	if not is_instance_valid(truck):
		return
	for item in get_tree().get_nodes_in_group("traffic"):
		var vehicle := item as TrafficVehicle
		if vehicle != null and is_instance_valid(vehicle):
			vehicle.request_yield_to_player_horn(truck.global_position)

func _update_traffic_stream() -> void:
	if not is_instance_valid(truck):
		return
	for item in get_tree().get_nodes_in_group("traffic"):
		var vehicle := item as TrafficVehicle
		if vehicle == null or not is_instance_valid(vehicle):
			continue
		var player_forward := -truck.global_basis.z
		player_forward.y = 0.0
		player_forward = TrafficVehicle.sanitize_travel_direction(player_forward)
		var relative_position := vehicle.global_position - truck.global_position
		var relative_forward_distance := relative_position.dot(player_forward)
		# Recycle against the player's driving corridor, preserving the
		# near-rear and far-forward boundaries for both traffic directions.
		if TrafficVehicle.should_recycle_traffic(relative_forward_distance):
			var lane_offset := -2.4 if traffic_rng.randf() < 0.5 else 2.4
			var lateral := TrafficVehicle.get_lateral_axis(player_forward)
			var spawn_position := truck.global_position + player_forward * traffic_rng.randf_range(260.0, 720.0) + lateral * lane_offset
			vehicle.reset_traffic_lane(spawn_position.dot(TrafficVehicle.get_lateral_axis(vehicle.travel_direction)))
			vehicle.global_position = spawn_position
			vehicle.current_speed_mps = traffic_rng.randf_range(24.0, 62.0) / 3.6
			vehicle.speed_kmh = vehicle.current_speed_mps * 3.6
			vehicle.braking_for_traffic = false
			vehicle.set_meta("traffic_recycled", int(vehicle.get_meta("traffic_recycled", 0)) + 1)

func _spawn_traffic() -> void:
	# Indian traffic mix: buses, goods carriers, cars, motorcycles and tractors.
	for i in range(16):
		var lane_x := -2.4 if i % 2 == 0 else 2.4
		var direction := Vector3(0, 0, -1) if i % 2 == 0 else Vector3(0, 0, 1)
		var vehicle := CharacterBody3D.new()
		vehicle.set_script(load("res://scripts/traffic_vehicle.gd"))
		var traffic := vehicle as TrafficVehicle
		traffic.speed_kmh = 28.0 + float(i % 6) * 7.0
		traffic.travel_direction = direction
		traffic.lane_center_x = TrafficVehicle.get_lane_coordinate(Vector3(lane_x, 0.0, 0.0), direction)
		vehicle.name = "TrafficVehicle_%02d" % i
		vehicle.position = Vector3(lane_x, 0.0, -45.0 - float(i) * 68.0)
		vehicle.rotation.y = PI if direction.z > 0.0 else 0.0
		var is_motorcycle := i % 7 == 5
		var is_tractor := i % 7 == 6
		var is_bus := not is_motorcycle and not is_tractor and i % 4 == 0
		var is_goods := not is_motorcycle and not is_tractor and i % 4 == 3
		var body_size := Vector3(0.82, 1.25, 2.0) if is_motorcycle else Vector3(2.05, 2.55, 7.0) if is_bus else Vector3(2.0, 1.85, 4.8) if is_tractor else Vector3(1.85, 1.45, 4.25) if is_goods else Vector3(1.82, 1.25, 3.65)
		var body_y := 1.28 if is_bus else 0.78 if not is_motorcycle else 0.95
		# Add a physical body so obstacle rays and collision monitoring can
		# detect AI traffic rather than relying on visual-only meshes.
		vehicle.add_child(TrafficVehicle.create_collision_shape(body_size, body_y))
		var paint := _mat([Color(0.72,0.18,0.08),Color(0.12,0.34,0.72),Color(0.78,0.68,0.18),Color(0.16,0.42,0.28)][i % 4])
		_add_traffic_box(vehicle, "Body", Vector3(0, body_y, 0), body_size, paint)
		if is_bus:
			_add_traffic_box(vehicle, "BusWindowBand", Vector3(0, 2.03, -0.05), Vector3(1.91, 0.78, 6.45), _mat(Color(0.07,0.16,0.20)))
			_add_traffic_box(vehicle, "BusFrontGlass", Vector3(0, 2.0, -3.56), Vector3(1.72, 0.75, 0.06), _mat(Color(0.08,0.17,0.21)))
			for row in range(5):
				for side in [-1.0,1.0]:
					_add_traffic_box(vehicle, "BusWindow", Vector3(side*1.035,2.02,-2.45+float(row)*1.18), Vector3(0.035,0.56,0.82), _mat(Color(0.12,0.25,0.29)))
		elif is_tractor:
			_add_traffic_box(vehicle, "TractorBonnet", Vector3(0, 1.05, -1.25), Vector3(1.35, 0.75, 2.1), _mat(Color(0.12, 0.38, 0.16)))
			_add_traffic_box(vehicle, "TractorCab", Vector3(0, 1.95, 0.35), Vector3(1.45, 1.35, 1.55), _mat(Color(0.08, 0.15, 0.10)))
			_add_traffic_box(vehicle, "TractorTrailer", Vector3(0, 1.15, 3.0), Vector3(2.0, 1.35, 3.5), _mat(Color(0.54, 0.28, 0.10)))
		elif is_motorcycle:
			_add_traffic_box(vehicle, "MotorcycleTank", Vector3(0, 1.18, -0.12), Vector3(0.52, 0.38, 0.7), _mat(Color(0.08,0.12,0.16)))
			_add_traffic_box(vehicle, "MotorcycleRider", Vector3(0, 1.78, 0.0), Vector3(0.48, 0.8, 0.42), _mat(Color(0.18,0.20,0.22)))
		elif is_goods:
			_add_traffic_box(vehicle, "CargoBox", Vector3(0,1.72,0.55), Vector3(1.9,1.4,2.35), _mat(Color(0.70,0.70,0.66)))
		else:
			var car_glass := _mat(Color(0.055, 0.13, 0.17))
			var car_trim := _mat(Color(0.08, 0.09, 0.10))
			var car_chrome := _mat(Color(0.52, 0.57, 0.60))
			_add_traffic_box(vehicle, "Cabin", Vector3(0,1.45,0.35), Vector3(1.58,0.72,1.75), paint)
			_add_traffic_box(vehicle, "CarRoof", Vector3(0,1.82,0.38), Vector3(1.46,0.10,1.55), paint)
			_add_traffic_box(vehicle, "Windscreen", Vector3(0,1.48,-0.57), Vector3(1.48,0.52,0.045), car_glass)
			_add_traffic_box(vehicle, "RearWindscreen", Vector3(0,1.48,1.27), Vector3(1.42,0.44,0.045), car_glass)
			for car_side in [-1.0, 1.0]:
				_add_traffic_box(vehicle, "CarSideWindowFront", Vector3(car_side * 0.80,1.48,-0.12), Vector3(0.045,0.40,0.68), car_glass)
				_add_traffic_box(vehicle, "CarSideWindowRear", Vector3(car_side * 0.80,1.48,0.82), Vector3(0.045,0.40,0.62), car_glass)
				_add_traffic_box(vehicle, "CarWindowPillar", Vector3(car_side * 0.82,1.48,0.45), Vector3(0.06,0.52,0.07), car_trim)
				_add_traffic_box(vehicle, "CarMirror", Vector3(car_side * 0.98,1.48,-0.48), Vector3(0.18,0.16,0.22), car_trim)
				_add_traffic_box(vehicle, "CarDoorHandle", Vector3(car_side * 0.94,1.12,0.48), Vector3(0.05,0.06,0.20), car_chrome)
			_add_traffic_box(vehicle, "CarFrontGrille", Vector3(0,0.83,-1.87), Vector3(0.72,0.20,0.05), car_trim)
			_add_traffic_box(vehicle, "CarFrontBumper", Vector3(0,0.42,-1.91), Vector3(1.82,0.16,0.12), car_chrome)
			_add_traffic_box(vehicle, "CarRearBumper", Vector3(0,0.42,1.91), Vector3(1.82,0.16,0.12), car_chrome)
		var axle_positions: Array[float] = [-1.25, 1.25]
		if is_bus:
			axle_positions = [-2.5, 2.5]
		elif is_tractor:
			axle_positions = [-1.45, 0.9]
		elif is_motorcycle:
			axle_positions = [-0.72, 0.72]
		for side in [-1.0,1.0] if not is_motorcycle else [0.0]:
			for z in axle_positions:
				var wheel := MeshInstance3D.new()
				wheel.name = "TrafficWheel"
				var wheel_mesh := CylinderMesh.new()
				wheel_mesh.top_radius = 0.36 if not is_bus else 0.43
				if is_motorcycle:
					wheel_mesh.top_radius = 0.34
				wheel_mesh.bottom_radius = wheel_mesh.top_radius
				wheel_mesh.height = 0.20
				wheel.mesh = wheel_mesh
				wheel.rotation.z = PI*0.5
				wheel.position = Vector3(side*body_size.x*0.5,0.36,z)
				wheel.material_override = _mat(Color(0.025,0.028,0.03))
				vehicle.add_child(wheel)
		# Common low-poly details make traffic silhouettes easier to distinguish at road distance.
		for side in [-1.0, 1.0]:
			_add_traffic_box(vehicle, "TrafficMirrorArm", Vector3(side * body_size.x * 0.52, body_y + 0.48, -body_size.z * 0.30), Vector3(0.07, 0.10, 0.34), _mat(Color(0.12, 0.13, 0.14)))
			_add_traffic_box(vehicle, "TrafficMirror", Vector3(side * (body_size.x * 0.52 + 0.12), body_y + 0.50, -body_size.z * 0.30), Vector3(0.10, 0.22, 0.18), _mat(Color(0.055, 0.12, 0.15)))
		_add_traffic_box(vehicle, "TrafficFrontBumper", Vector3(0.0, 0.43, -body_size.z * 0.5 - 0.08), Vector3(body_size.x * 0.92, 0.18, 0.18), _mat(Color(0.16, 0.17, 0.18)))
		_add_traffic_box(vehicle, "TrafficRearBumper", Vector3(0.0, 0.43, body_size.z * 0.5 + 0.08), Vector3(body_size.x * 0.92, 0.18, 0.18), _mat(Color(0.16, 0.17, 0.18)))
		for side in [-1.0,1.0]:
			_add_traffic_box(vehicle,"Headlamp",Vector3(side*0.68,0.76,-body_size.z*0.5-0.025),Vector3(0.22,0.16,0.06),_mat(Color(0.92,0.88,0.68)))
			var brake_material := _mat(Color(0.16, 0.015, 0.01))
			brake_material.emission_enabled = true
			brake_material.emission = Color(0.12, 0.005, 0.002)
			_add_traffic_box(vehicle, "TrafficBrakeLamp", Vector3(side * 0.68, 0.76, body_size.z * 0.5 + 0.025), Vector3(0.22, 0.16, 0.06), brake_material)
		# Register visual children before TrafficVehicle._ready scans the vehicle.
		add_child(vehicle)

func _add_traffic_box(parent: Node3D, node_name: String, at: Vector3, dimensions: Vector3, material: Material) -> void:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = node_name
	var box := BoxMesh.new()
	box.size = dimensions
	mesh_instance.mesh = box
	mesh_instance.position = at
	mesh_instance.material_override = material
	parent.add_child(mesh_instance)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(14, 12)
	panel.add_theme_stylebox_override("panel", _panel_style())
	layer.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 3)
	panel.add_child(column)
	var title := Label.new()
	title.text = "INDIAN TRUCK SIMULATOR"
	title.theme_type_variation = "CaptionLabel"
	column.add_child(title)
	speed_label = Label.new()
	speed_label.theme_type_variation = "DisplayLabel"
	column.add_child(speed_label)
	status_label = Label.new()
	status_label.text = "GEAR: 1  |  DAY"
	column.add_child(status_label)
	rpm_label = Label.new()
	column.add_child(rpm_label)
	fuel_label = Label.new()
	column.add_child(fuel_label)
	trip_label = Label.new()
	column.add_child(trip_label)
	navigation_label = Label.new()
	navigation_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	navigation_label.custom_minimum_size = Vector2(210, 28)
	column.add_child(navigation_label)
	career_label = Label.new()
	column.add_child(career_label)
	job_label = Label.new()
	job_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	job_label.custom_minimum_size = Vector2(210, 42)
	column.add_child(job_label)
	job_button = Button.new()
	job_button.text = "ACCEPT DELIVERY"
	job_button.pressed.connect(_on_job_button_pressed)
	column.add_child(job_button)
	_build_job_board_panel(layer)
	recovery_button = Button.new()
	recovery_button.text = "🚧 CRANE RECOVERY  |  ₹5,000"
	recovery_button.custom_minimum_size = Vector2(190, 54)
	recovery_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	recovery_button.position = Vector2(-205, -82)
	recovery_button.visible = false
	recovery_button.pressed.connect(_recover_truck_with_crane)
	layer.add_child(recovery_button)
	var save_button := Button.new()
	save_button.text = "SAVE / RESUME"
	save_button.pressed.connect(_toggle_save_panel)
	column.add_child(save_button)
	var garage_button := Button.new()
	garage_button.text = "GARAGE"
	garage_button.pressed.connect(_toggle_garage)
	column.add_child(garage_button)
	var settings_button := Button.new()
	settings_button.text = "SETTINGS"
	settings_button.pressed.connect(_toggle_settings_panel)
	column.add_child(settings_button)
	var performance_button := Button.new()
	performance_button.text = "PERFORMANCE MONITOR"
	performance_button.pressed.connect(func() -> void:
		performance_label.visible = not performance_label.visible
	)
	column.add_child(performance_button)
	performance_label = Label.new()
	performance_label.name = "PerformanceMonitorReadout"
	performance_label.visible = false
	performance_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	performance_label.custom_minimum_size = Vector2(250, 52)
	column.add_child(performance_label)
	_build_save_panel(layer)
	_build_garage_panel(layer)
	_build_settings_panel(layer)
	dialogue_label = Label.new()
	dialogue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_label.custom_minimum_size = Vector2(250, 50)
	column.add_child(dialogue_label)

static func format_performance_readout(fps: float, process_ms: float, physics_ms: float, render_objects: float) -> String:
	var safe_fps := maxf(0.0, fps) if is_finite(fps) else 0.0
	var safe_process := maxf(0.0, process_ms) if is_finite(process_ms) else 0.0
	var safe_physics := maxf(0.0, physics_ms) if is_finite(physics_ms) else 0.0
	var safe_objects := maxf(0.0, render_objects) if is_finite(render_objects) else 0.0
	return "FPS: %d | FRAME: %.1f ms\nPHYSICS: %.1f ms | DRAW OBJECTS: %d\nPHONE TEMP: Android sensor unavailable" % [roundi(safe_fps), safe_process, safe_physics, roundi(safe_objects)]

func _update_performance_monitor(delta: float) -> void:
	if not is_instance_valid(performance_label) or not performance_label.visible:
		return
	performance_sample_elapsed += maxf(0.0, delta)
	if performance_sample_elapsed < 0.5:
		return
	performance_sample_elapsed = 0.0
	var fps := float(Engine.get_frames_per_second())
	var process_ms := float(Performance.get_monitor(Performance.TIME_PROCESS)) * 1000.0
	var physics_ms := float(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)) * 1000.0
	var render_objects := float(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
	performance_label.text = format_performance_readout(fps, process_ms, physics_ms, render_objects)

func _build_pause_and_minimap_ui() -> void:
	var layer := CanvasLayer.new()
	layer.name = "NavigationAndPauseUI"
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	mini_map = MINI_MAP_SCRIPT.new() as TruckMiniMap
	mini_map.name = "LiveMiniMap"
	mini_map.player = truck
	mini_map.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	mini_map.position = Vector2(-164.0, 14.0)
	mini_map.size = Vector2(148.0, 148.0)
	layer.add_child(mini_map)
	pause_button = Button.new()
	pause_button.text = "Ⅱ PAUSE"
	pause_button.custom_minimum_size = Vector2(104.0, 42.0)
	pause_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	pause_button.position = Vector2(-122.0, 170.0)
	pause_button.pressed.connect(_open_pause_menu)
	layer.add_child(pause_button)
	resume_corner_button = Button.new()
	resume_corner_button.text = "▶ RESUME"
	resume_corner_button.custom_minimum_size = Vector2(104.0, 42.0)
	resume_corner_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	resume_corner_button.position = Vector2(-122.0, 218.0)
	resume_corner_button.visible = false
	resume_corner_button.process_mode = Node.PROCESS_MODE_ALWAYS
	resume_corner_button.pressed.connect(_resume_game)
	layer.add_child(resume_corner_button)
	pause_panel = PanelContainer.new()
	pause_panel.name = "PauseMenu"
	pause_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	pause_panel.position = Vector2(-155.0, -145.0)
	pause_panel.custom_minimum_size = Vector2(310.0, 290.0)
	pause_panel.visible = false
	pause_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	pause_panel.add_theme_stylebox_override("panel", _panel_style())
	layer.add_child(pause_panel)
	var menu := VBoxContainer.new()
	menu.add_theme_constant_override("separation", 12)
	pause_panel.add_child(menu)
	var heading := Label.new()
	heading.text = "GAME PAUSED"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.theme_type_variation = "SectionLabel"
	menu.add_child(heading)
	var hint := Label.new()
	hint.text = "आपकी ड्राइविंग स्थिति सुरक्षित की गई है।"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu.add_child(hint)
	var resume := Button.new()
	resume.text = "▶ RESUME DRIVING"
	resume.custom_minimum_size.y = 48.0
	resume.pressed.connect(_resume_game)
	menu.add_child(resume)
	var save_exit := Button.new()
	save_exit.text = "SAVE & EXIT GAME"
	save_exit.custom_minimum_size.y = 44.0
	save_exit.pressed.connect(_save_and_exit_game)
	menu.add_child(save_exit)
	var return_menu := Button.new()
	return_menu.text = "SAVE & MAIN MENU"
	return_menu.custom_minimum_size.y = 44.0
	return_menu.pressed.connect(_save_and_return_to_main_menu)
	menu.add_child(return_menu)
	var cancel := Button.new()
	cancel.text = "CLOSE MENU"
	cancel.pressed.connect(_resume_game)
	menu.add_child(cancel)

func _open_pause_menu() -> void:
	if game_paused:
		return
	_save_driving_state()
	game_paused = true
	get_tree().paused = true
	pause_panel.visible = true
	resume_corner_button.visible = true

func _resume_game() -> void:
	game_paused = false
	pause_panel.visible = false
	resume_corner_button.visible = false
	get_tree().paused = false

func _save_and_return_to_main_menu() -> void:
	_save_driving_state()
	get_tree().paused = false
	game_paused = false
	get_tree().change_scene_to_file("res://scenes/menu.tscn")

func _save_and_exit_game() -> void:
	_save_driving_state()
	get_tree().paused = false
	game_paused = false
	get_tree().quit()

func _build_mobile_controls() -> void:
	var layer := CanvasLayer.new()
	layer.name = "DrivingControls"
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_PASS
	layer.add_child(root)

	# Keep only essential driving inputs visible at all times.
	_build_virtual_steering(root)
	steering_pad.position = Vector2(24.0, -190.0)
	steering_pad.custom_minimum_size = Vector2(154.0, 154.0)
	steering_pad.size = Vector2(154.0, 154.0)

	_make_hold(root, "▲", Vector2(-108.0, -116.0), Vector2(100.0, 100.0), "accelerate", true)
	_make_hold(root, "■", Vector2(-218.0, -116.0), Vector2(100.0, 100.0), "brake", true)
	_make_hold(root, "Ⓟ", Vector2(-202.0, -178.0), Vector2(82.0, 54.0), "handbrake", true)

	var horn := Button.new()
	horn.text = "≋"
	horn.tooltip_text = "हॉर्न दबाकर रखें"
	_apply_control_icon(horn, "≋")
	horn.custom_minimum_size = Vector2(82.0, 54.0)
	horn.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	horn.position = Vector2(-104.0, -178.0)
	horn.button_down.connect(func():
		if is_instance_valid(status_label):
			status_label.text = "HORN: " + truck_audio.get_horn_mode_name()
		truck_audio.play_horn()
		_notify_traffic_horn()
	)
	horn.button_up.connect(func():
		truck_audio.stop_horn()
		if is_instance_valid(status_label):
			status_label.text = "DRIVING"
	)
	root.add_child(horn)

	# Secondary vehicle functions stay in one clearly labelled panel.
	var more_panel := PanelContainer.new()
	more_panel.name = "MoreDrivingControls"
	more_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	more_panel.position = Vector2(-300.0, -520.0)
	more_panel.custom_minimum_size = Vector2(286.0, 320.0)
	more_panel.size = Vector2(286.0, 320.0)
	more_panel.add_theme_stylebox_override("panel", _panel_style())
	more_panel.visible = false
	root.add_child(more_panel)
	var more_column := VBoxContainer.new()
	more_column.add_theme_constant_override("separation", 5)
	more_panel.add_child(more_column)
	var more_title := Label.new()
	more_title.text = "VEHICLE CONTROLS"
	more_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	more_column.add_child(more_title)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 5)
	grid.add_theme_constant_override("v_separation", 5)
	more_column.add_child(grid)

	var add_more_button := func(caption: String, hint: String, callback: Callable) -> void:
		var button := Button.new()
		button.text = caption
		button.tooltip_text = hint
		button.custom_minimum_size = Vector2(84.0, 38.0)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(callback)
		grid.add_child(button)

	add_more_button.call("CAMERA", "केबिन और बाहरी कैमरा बदलें", _toggle_camera_view)
	add_more_button.call("D/R", "आगे या रिवर्स दिशा", _toggle_direction)
	add_more_button.call("AUTO/M", "ऑटो या मैनुअल गियर", _toggle_transmission_mode)
	add_more_button.call("GEAR +", "गियर बढ़ाएँ", func(): truck.shift_up())
	add_more_button.call("GEAR -", "गियर घटाएँ", func(): truck.shift_down())
	add_more_button.call("LEFT", "बायाँ इंडिकेटर", func(): truck.toggle_left_indicator())
	add_more_button.call("RIGHT", "दायाँ इंडिकेटर", func(): truck.toggle_right_indicator())
	add_more_button.call("HAZARD", "हैजार्ड लाइट", func(): truck.toggle_hazards())
	add_more_button.call("LIGHTS", "हेडलाइट", _toggle_headlights)
	add_more_button.call("WEATHER", "मौसम बदलें", _cycle_weather)
	add_more_button.call("WIPER", "वाइपर OFF / SLOW / NORMAL / FAST", _cycle_wiper_speed)
	add_more_button.call("WASHER", "विंडस्क्रीन वॉशर स्प्रे", _activate_windshield_washer)
	add_more_button.call("WALK", "पैदल मोड", _toggle_walk_mode)
	add_more_button.call("INTERACT", "बातचीत / इंटरैक्शन", _talk_to_guide)
	add_more_button.call("DHABA", "ढाबे पर खाना", _try_dhaba_meal)
	add_more_button.call("FUEL", "डीजल भरवाएँ", _try_refuel)
	add_more_button.call("ENGINE", "इंजन चालू / बंद", _toggle_engine)
	add_more_button.call("CRUISE", "क्रूज़ कंट्रोल", _toggle_cruise_control)
	add_more_button.call("HORN TYPE", "हॉर्न का प्रकार बदलें", _cycle_horn_type)

	var more_button := Button.new()
	more_button.text = "MORE  ☰"
	more_button.tooltip_text = "अन्य वाहन कंट्रोल"
	more_button.custom_minimum_size = Vector2(92.0, 48.0)
	more_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	more_button.position = Vector2(-300.0, -112.0)
	more_button.pressed.connect(func(): more_panel.visible = not more_panel.visible)
	root.add_child(more_button)

func _make_hold(root: Control, caption: String, offset: Vector2, button_size: Vector2, action: String, right_side: bool) -> void:
	var button := Button.new()
	button.text = caption
	button.tooltip_text = _control_hint(caption)
	_apply_control_icon(button, caption)
	button.custom_minimum_size = button_size
	button.size = button_size
	button.add_theme_font_size_override("font_size", UI_THEME.FONT_CAPTION)
	button.modulate = Color(1, 1, 1, 0.86)
	button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT if right_side else Control.PRESET_BOTTOM_LEFT)
	button.position = offset
	button.button_down.connect(func(): Input.action_press(action))
	button.button_up.connect(func(): Input.action_release(action))
	root.add_child(button)


func _cycle_horn_type() -> void:
	var mode := truck_audio.cycle_horn()
	status_label.text = "HORN TYPE: " + mode


func _toggle_cruise_control() -> void:
	if not is_instance_valid(truck):
		return
	var enabled := truck.toggle_cruise_control()
	if enabled:
		dialogue_label.text = "CRUISE CONTROL: %.0f km/h" % truck.cruise_target_speed_kmh
	else:
		dialogue_label.text = "CRUISE CONTROL OFF (20 km/h से ऊपर, आगे की दिशा में चालू करें)।"

func _toggle_engine() -> void:
	if not is_instance_valid(truck):
		return
	if absf(truck.current_speed_kmh) > 1.0:
		dialogue_label.text = "इंजन स्टार्ट/बंद करने के लिए ट्रक रोकें।"
		return
	if truck.engine_running:
		truck.engine_running = false
		dialogue_label.text = "इंजन बंद किया गया।"
		_save_driving_state()
		return
	if truck.fuel_litres <= 0.0:
		dialogue_label.text = "डीजल खत्म है। पहले ईंधन भरवाएँ।"
		return
	if truck.collision_damage >= 22.0 or truck.engine_wear >= 98.0:
		dialogue_label.text = "इंजन गंभीर रूप से क्षतिग्रस्त है। वर्कशॉप में सर्विस कराएँ।"
		return
	truck.engine_running = true
	dialogue_label.text = "इंजन स्टार्ट हो गया।"
	_save_driving_state()

func _toggle_direction() -> void:
	truck.toggle_direction()
	dialogue_label.text = "REVERSE SELECTED" if truck.reverse_selected else "FORWARD SELECTED"

func _toggle_transmission_mode() -> void:
	truck.toggle_transmission_mode()
	dialogue_label.text = "MANUAL TRANSMISSION" if truck.manual_transmission else "AUTOMATIC TRANSMISSION"

func _build_virtual_steering(root: Control) -> void:
	steering_pad = PanelContainer.new()
	steering_pad.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	steering_pad.position = Vector2(205, -170)
	steering_pad.custom_minimum_size = Vector2(105, 105)
	steering_pad.size = Vector2(105, 105)
	steering_pad.add_theme_stylebox_override("panel", _panel_style())
	steering_pad.mouse_filter = Control.MOUSE_FILTER_STOP
	steering_wheel_label = TextureRect.new()
	steering_wheel_label.name = "RotarySteeringWheelArtwork"
	steering_wheel_label.texture = load("res://assets/icons/steering_wheel.svg") as Texture2D
	steering_wheel_label.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	steering_wheel_label.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	steering_wheel_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	steering_wheel_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	steering_pad.add_child(steering_wheel_label)
	steering_pad.gui_input.connect(_on_steering_pad_input)
	root.add_child(steering_pad)

func _on_steering_pad_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			steering_touch_id = touch.index
			steering_touch_last_angle = _steering_pointer_angle(touch.position)
			steering_touch_axis = 0.0
			_set_virtual_steering_axis(steering_touch_axis)
		elif touch.index == steering_touch_id:
			steering_touch_id = -1
			steering_touch_axis = 0.0
			_set_virtual_steering_axis(0.0)
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == steering_touch_id:
			var angle := _steering_pointer_angle(drag.position)
			var angle_delta := wrapf(angle - steering_touch_last_angle, -PI, PI)
			steering_touch_axis = clampf(steering_touch_axis + angle_delta * 0.68, -1.0, 1.0)
			steering_touch_last_angle = angle
			_set_virtual_steering_axis(steering_touch_axis)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			steering_touch_last_angle = _steering_pointer_angle(event.position)
			steering_touch_axis = 0.0
			_set_virtual_steering_axis(0.0)
		else:
			steering_touch_axis = 0.0
			_set_virtual_steering_axis(0.0)
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		var angle := _steering_pointer_angle(event.position)
		var angle_delta := wrapf(angle - steering_touch_last_angle, -PI, PI)
		steering_touch_axis = clampf(steering_touch_axis + angle_delta * 0.68, -1.0, 1.0)
		steering_touch_last_angle = angle
		_set_virtual_steering_axis(steering_touch_axis)

func _steering_pointer_angle(point: Vector2) -> float:
	var centre := steering_pad.size * 0.5
	return atan2(point.y - centre.y, point.x - centre.x)

func _set_virtual_steering_axis(axis_value: float) -> void:
	var axis := clampf(axis_value, -1.0, 1.0)
	Input.action_release("steer_left")
	Input.action_release("steer_right")
	if axis < -0.12:
		Input.action_press("steer_left", absf(axis))
	elif axis > 0.12:
		Input.action_press("steer_right", axis)
	if is_instance_valid(steering_wheel_label):
		steering_wheel_label.rotation_degrees = -axis * 150.0


func _apply_control_icon(button: Button, caption: String) -> void:
	var icon_paths := {
		"◀": "steer_left", "▶": "steer_right",
		"■": "brake", "▲": "accelerator", "Ⓟ": "parking",
		"←": "left", "→": "right", "△": "hazard",
		"☼": "headlight", "☁": "weather", "⇄": "direction",
		"▢": "interact", "◉": "meal", "⛽": "fuel",
		"⏻": "engine", "◴": "cruise", "⚙": "gearbox",
		"＋": "gear_up", "－": "gear_down", "≋": "horn"
	}
	if not icon_paths.has(caption):
		return
	var icon_texture := load("res://assets/icons/%s.svg" % icon_paths[caption]) as Texture2D
	if icon_texture != null:
		button.icon = icon_texture
		button.text = ""
		button.expand_icon = true

func _control_hint(icon_caption: String) -> String:
	match icon_caption:
		"■": return "ब्रेक"
		"▲": return "एक्सीलरेटर"
		"＋": return "गियर बढ़ाएँ"
		"－": return "गियर घटाएँ"
		"▼": return "गियर घटाएँ"
		"Ⓟ": return "पार्किंग ब्रेक"
		"←": return "बायाँ इंडिकेटर"
		"→": return "दायाँ इंडिकेटर"
		"△": return "Hazard warning lights"
		"☼": return "हेडलाइट"
		"☁": return "मौसम बदलें"
		"⇄": return "दिशा / ड्राइव मोड बदलें"
		"▢": return "बातचीत"
		"◉": return "ढाबे पर खाना"
		"⛽": return "डीजल भरवाएँ"
		"⏻": return "इंजन चालू / बंद"
		"◴": return "Cruise control"
		"⚙": return "गियरबॉक्स मोड"
		"≋": return "हॉर्न प्रकार बदलें"
		_: return icon_caption

func _make_action_button_right(root: Control, caption: String, offset: Vector2, button_size: Vector2, callback: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.tooltip_text = _control_hint(caption)
	_apply_control_icon(button, caption)
	button.custom_minimum_size = button_size
	button.size = button_size
	button.add_theme_font_size_override("font_size", UI_THEME.FONT_MICRO)
	button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	button.position = offset
	button.pressed.connect(callback)
	root.add_child(button)

func _build_job_board_panel(layer: CanvasLayer) -> void:
	job_board_panel = PanelContainer.new()
	job_board_panel.name = "DeliveryBoard"
	job_board_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	job_board_panel.position = Vector2(-170.0, -220.0)
	job_board_panel.custom_minimum_size = Vector2(340.0, 440.0)
	job_board_panel.size = Vector2(340.0, 440.0)
	job_board_panel.add_theme_stylebox_override("panel", _panel_style())
	job_board_panel.visible = false
	layer.add_child(job_board_panel)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 6)
	job_board_panel.add_child(outer)
	var heading := Label.new()
	heading.text = "AVAILABLE DELIVERY CONTRACTS"
	heading.theme_type_variation = "SectionLabel"
	outer.add_child(heading)
	var note := Label.new()
	note.text = "Choose one of up to 8 loads within this truck's capacity. Earnings stay hidden until delivery."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	outer.add_child(note)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(scroll)
	job_board_list = VBoxContainer.new()
	job_board_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(job_board_list)
	var close_button := Button.new()
	close_button.text = "CLOSE"
	close_button.pressed.connect(func(): job_board_panel.visible = false)
	outer.add_child(close_button)

func _show_job_board() -> void:
	if not Career.active_trip.is_empty():
		return
	for child in job_board_list.get_children():
		child.queue_free()
	var offers := Career.get_available_jobs(8)
	for job in offers:
		var caption := "%s | %s | %s | %.0f km | %.1f t" % [
			str(job.get("job_id", "")), str(job.get("route", "")), str(job.get("cargo", "")),
			float(job.get("distance_km", 0.0)), float(job.get("weight_kg", 0.0)) / 1000.0
		]
		var offer_button := Button.new()
		offer_button.text = caption
		offer_button.custom_minimum_size.y = 48.0
		offer_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		offer_button.pressed.connect(_accept_selected_job.bind(str(job.get("job_id", ""))))
		job_board_list.add_child(offer_button)
	if offers.is_empty():
		var empty_label := Label.new()
		empty_label.text = "No contract fits this truck's cargo capacity."
		job_board_list.add_child(empty_label)
	job_board_panel.visible = true

func _accept_selected_job(job_id: String) -> void:
	if not trailer_attached:
		dialogue_label.text = "डिलीवरी लेने से पहले खाली ट्रेलर जोड़ें। ट्रक रोककर E दबाएँ।"
		return
	if not Career.accept_job(job_id):
		dialogue_label.text = "यह contract अब उपलब्ध नहीं है।"
		_show_job_board()
		return
	job_board_panel.visible = false
	trailer.load_cargo(float(Career.active_trip.get("weight_kg", 0.0)), str(Career.active_trip.get("cargo", "General cargo")))
	truck.set_towed_mass(trailer.mass)
	job_label.text = Career.get_board_text()
	job_button.text = "DELIVERY IN PROGRESS"
	job_button.disabled = true
	_save_driving_state()

func _on_job_button_pressed() -> void:
	if Career.active_trip.is_empty():
		_show_job_board()

func _make_action_button(root: Control, caption: String, offset: Vector2, button_size: Vector2, callback: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.tooltip_text = _control_hint(caption)
	_apply_control_icon(button, caption)
	button.custom_minimum_size = button_size
	button.size = button_size
	button.add_theme_font_size_override("font_size", UI_THEME.FONT_MICRO)
	button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	button.position = offset
	button.pressed.connect(callback)
	root.add_child(button)


func _build_save_panel(layer: CanvasLayer) -> void:
	save_panel = PanelContainer.new()
	save_panel.position = Vector2(14, 190)
	save_panel.custom_minimum_size = Vector2(300, 220)
	save_panel.add_theme_stylebox_override("panel", _panel_style())
	save_panel.visible = false
	layer.add_child(save_panel)
	var box := VBoxContainer.new()
	save_panel.add_child(box)
	var heading := Label.new()
	heading.text = "SAVE & RESUME"
	box.add_child(heading)
	save_info = Label.new()
	save_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(save_info)
	_add_garage_button(box, "SAVE GAME NOW", _manual_save)
	_add_garage_button(box, "CLOSE", _toggle_save_panel)

func _toggle_save_panel() -> void:
	save_panel.visible = not save_panel.visible
	garage_panel.visible = false
	_update_save_info()

func _manual_save() -> void:
	_save_driving_state()
	_update_save_info()
	dialogue_label.text = "Game and career saved locally."

func _update_save_info() -> void:
	if is_instance_valid(save_info):
		save_info.text = "Local offline save\nCareer cash: ₹%d\nCompleted trips: %d\nActive delivery: %s\nResume checkpoint: every 5 seconds + app pause" % [Career.balance, Career.completed_trips, "YES" if not Career.active_trip.is_empty() else "NO"]

func _build_garage_panel(layer: CanvasLayer) -> void:
	garage_panel = PanelContainer.new()
	garage_panel.position = Vector2(14, 190)
	garage_panel.custom_minimum_size = Vector2(320, 470)
	garage_panel.add_theme_stylebox_override("panel", _panel_style())
	garage_panel.visible = false
	layer.add_child(garage_panel)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 4)
	garage_panel.add_child(outer)
	var heading := Label.new()
	heading.text = "GARAGE • MAINTENANCE • FLEET"
	outer.add_child(heading)
	garage_info = Label.new()
	garage_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	outer.add_child(garage_info)
	var tabs := TabContainer.new()
	tabs.custom_minimum_size = Vector2(300, 360)
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(tabs)

	var service_page := VBoxContainer.new()
	service_page.name = "Service"
	tabs.add_child(service_page)
	_add_garage_button(service_page, "CHANGE ENGINE OIL • ₹5,000", _service_oil)
	_add_garage_button(service_page, "BRAKE SERVICE • ₹7,500", _service_brakes)
	_add_garage_button(service_page, "REPLACE TYRES • ₹18,000", _service_tires)
	_add_garage_button(service_page, "FULL ENGINE SERVICE • ₹25,000", _service_engine)
	_add_garage_button(service_page, "GEARBOX SERVICE • ₹12,000", _service_transmission)
	_add_garage_button(service_page, "SUSPENSION SERVICE • ₹14,000", _service_suspension)

	var accessory_page := VBoxContainer.new()
	accessory_page.name = "Accessories"
	tabs.add_child(accessory_page)
	_add_garage_button(accessory_page, "PREMIUM TYRES • ₹32,000", _install_premium_tires)
	_add_garage_button(accessory_page, "LED HEADLIGHTS • ₹12,000", _install_leds)
	_add_garage_button(accessory_page, "FRONT BULL BAR • ₹8,000", _install_bullbar)
	_add_garage_button(accessory_page, "ROOF ACCESSORY BAR • ₹6,000", _install_roof_bar)
	_add_garage_button(accessory_page, "MIRROR UPGRADE • ₹4,000", _install_mirrors)

	var appearance_page := VBoxContainer.new()
	appearance_page.name = "Paint & Design"
	tabs.add_child(appearance_page)
	garage_appearance_info = Label.new()
	garage_appearance_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	appearance_page.add_child(garage_appearance_info)
	var paint_controls := HBoxContainer.new()
	appearance_page.add_child(paint_controls)
	_add_garage_button(paint_controls, "PREVIOUS COLOUR", _change_truck_paint.bind(-1))
	_add_garage_button(paint_controls, "NEXT COLOUR", _change_truck_paint.bind(1))
	var design_controls := HBoxContainer.new()
	appearance_page.add_child(design_controls)
	_add_garage_button(design_controls, "PREVIOUS DESIGN", _change_truck_livery.bind(-1))
	_add_garage_button(design_controls, "NEXT DESIGN", _change_truck_livery.bind(1))
	var appearance_help := Label.new()
	appearance_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	appearance_help.text = "Indian trucks: rang-birangi desi themes aur Hindi slogans. European trucks: clean stripes, metallic shades aur touring liveries. Har truck ka look alag save hota hai."
	appearance_page.add_child(appearance_help)

	var fleet_page := VBoxContainer.new()
	fleet_page.name = "Fleet A-D"
	tabs.add_child(fleet_page)
	var fleet_scroll := ScrollContainer.new()
	fleet_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fleet_page.add_child(fleet_scroll)
	var fleet_list := VBoxContainer.new()
	fleet_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fleet_scroll.add_child(fleet_list)
	for category in ["A", "B", "C", "D"]:
		var category_label := Label.new()
		category_label.text = "CATEGORY %s • ₹%d / km" % [category, int(Career.CATEGORY_RATE_PER_KM.get(category, 0))]
		fleet_list.add_child(category_label)
		for truck_id in Career.TRUCK_PROFILES.keys():
			var profile: Dictionary = Career.TRUCK_PROFILES[truck_id]
			if str(profile.get("category", "D")) == category:
				_add_fleet_truck_button(fleet_list, str(truck_id))

	var driver_page := VBoxContainer.new()
	driver_page.name = "Drivers"
	tabs.add_child(driver_page)
	_add_garage_button(driver_page, "HIRE COMPANY DRIVER • ₹15,000", _hire_company_driver)
	_add_garage_button(driver_page, "RENT DRIVER FOR NEXT TRIP", _rent_category_driver)
	_add_garage_button(driver_page, "ASSIGN FIRST HIRED DRIVER", _assign_first_driver)
	_add_garage_button(driver_page, "RELEASE DRIVER", _release_driver)
	_add_garage_button(driver_page, "DISPATCH DRIVER ON ANOTHER TRUCK", _dispatch_company_driver)
	_add_garage_button(driver_page, "RENT DRIVER FOR ANOTHER TRUCK", _dispatch_rental_driver)
	var driver_note := Label.new()
	driver_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	driver_note.text = "Owned driver: ₹1,800 per completed trip. Rental fees: A ₹6,500 • B ₹5,200 • C ₹4,000 • D ₹3,000. Remote trips use real elapsed time, including while the game is closed.\n" + Career.get_driver_dispatch_text()
	driver_page.add_child(driver_note)

	_add_garage_button(outer, "REPAIR PUNCTURED TYRES • ₹2,500 EACH", _repair_punctures)
	_add_garage_button(outer, "CLOSE GARAGE", _toggle_garage)

func _add_fleet_truck_button(parent: VBoxContainer, truck_id: String) -> void:
	var profile: Dictionary = Career.TRUCK_PROFILES.get(truck_id, {})
	var truck_name := str(profile.get("name", truck_id))
	var category := str(profile.get("category", "D"))
	var speed := int(profile.get("max_speed_kmh", 140))
	var power := int(profile.get("power_kw", 0))
	var price := int(profile.get("price", 0))
	var rate := int(Career.CATEGORY_RATE_PER_KM.get(category, 0))
	var ownership := "OWNED • SELECT" if truck_id in Career.owned_trucks else "BUY"
	var caption := "%s [%s] • %d kW • %d km/h • ₹%d • ₹%d/km • %s" % [truck_name, category, power, speed, price, rate, ownership]
	_add_garage_button(parent, caption, _select_or_buy.bind(truck_id))

func _select_or_buy(truck_id: String) -> void:
	_buy_truck(truck_id)

func _buy_truck(truck_id: String) -> void:
	if not Career.active_trip.is_empty():
		dialogue_label.text = "Active delivery पूरी होने के बाद ही ट्रक बदल सकते हैं।"
		return
	var profile: Dictionary = Career.TRUCK_PROFILES.get(truck_id, {})
	if profile.is_empty():
		dialogue_label.text = "यह ट्रक उपलब्ध नहीं है।"
		return
	var already_owned := truck_id in Career.owned_trucks
	var success := false
	if already_owned:
		success = Career.select_truck(truck_id)
	else:
		var price := int(profile.get("price", -1))
		success = Career.buy_truck(truck_id, price)
	if not success:
		dialogue_label.text = "ट्रक खरीद/चयन नहीं हुआ। पैसे या ownership जाँचें।"
		_update_garage_info()
		return
	truck.apply_truck_profile(Career.get_selected_truck_profile())
	_apply_owned_accessories()
	_update_garage_info()
	_save_driving_state()
	dialogue_label.text = "%s %s." % [str(profile.get("name", truck_id)), "चयनित" if already_owned else "खरीदा गया"]

func _add_garage_button(parent: Container, caption: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.pressed.connect(callback)
	parent.add_child(button)



func _change_truck_paint(direction: int) -> void:
	_change_truck_appearance(direction, 0)


func _change_truck_livery(direction: int) -> void:
	_change_truck_appearance(0, direction)


func _change_truck_appearance(paint_delta: int, design_delta: int) -> void:
	if not Career.active_trip.is_empty():
		dialogue_label.text = "Active delivery ke dauran paint ya design nahi badal sakte."
		return
	var profile := Career.get_selected_truck_profile()
	var appearance := Career.get_truck_appearance(Career.selected_truck)
	var option_counts := TruckController.get_appearance_option_counts(str(profile.get("region", "India")))
	var next_paint := posmod(int(appearance.get("paint_index", 0)) + paint_delta, option_counts.x)
	var next_design := posmod(int(appearance.get("design_index", 0)) + design_delta, option_counts.y)
	if not Career.set_truck_appearance(Career.selected_truck, next_paint, next_design):
		dialogue_label.text = "Paint/design save nahi hua. Local storage check karein."
		return
	truck.apply_truck_profile(Career.get_selected_truck_profile())
	_apply_owned_accessories()
	_update_garage_info()
	_save_driving_state()
	dialogue_label.text = TruckController.get_appearance_summary(Career.get_selected_truck_profile()).replace("\n", " • ")

func _is_near_workshop() -> bool:
	if not is_instance_valid(truck) or absf(truck.current_speed_kmh) > 2.0:
		return false
	for service in get_tree().get_nodes_in_group("truck_workshop"):
		if is_instance_valid(service) and service is Node3D:
			if truck.global_position.distance_to((service as Node3D).global_position) <= 27.0:
				return true
	return false

func _toggle_garage() -> void:
	if not garage_panel.visible and not _is_near_workshop():
		dialogue_label.text = "ट्रक वर्कशॉप के पास रोकें और फिर गैराज खोलें।"
		return
	garage_panel.visible = not garage_panel.visible
	save_panel.visible = false
	_update_garage_info()

func _update_garage_info() -> void:
	if is_instance_valid(garage_info):
		garage_info.text = "CASH ₹%d\n%s\nClass %s • Freight ₹%d/km\nCapacity %.1f t • Engine %.0f kW\n%s" % [Career.balance, truck.get_maintenance_report(), str(Career.get_selected_truck_profile().get("category", "D")), int(Career.CATEGORY_RATE_PER_KM.get(str(Career.get_selected_truck_profile().get("category", "D")), 0)), Career.get_selected_capacity_kg() / 1000.0, truck.engine_power_kw, Career.get_driver_dispatch_text()]
	if is_instance_valid(garage_appearance_info):
		garage_appearance_info.text = TruckController.get_appearance_summary(Career.get_selected_truck_profile())

func _require_workshop_for_service() -> bool:
	if _is_near_workshop():
		return true
	if is_instance_valid(dialogue_label):
		dialogue_label.text = "सर्विस/अपग्रेड के लिए ट्रक को वर्कशॉप के पास रोकें।"
	if is_instance_valid(garage_panel):
		garage_panel.visible = false
	return false

func _service_oil() -> void:
	if not _require_workshop_for_service():
		return
	if Career.pay_maintenance(5000):
		truck.change_engine_oil()
	_update_garage_info()
	_save_driving_state()

func _service_brakes() -> void:
	if not _require_workshop_for_service():
		return
	if Career.pay_maintenance(7500):
		truck.service_brakes()
	_update_garage_info()
	_save_driving_state()

func _repair_punctures() -> void:
	if not _require_workshop_for_service():
		return
	var count := truck.punctured_wheels.size()
	if count > 0 and Career.pay_maintenance(count * 2500):
		truck.repair_punctures()
	_update_garage_info()
	_save_driving_state()

func _service_tires() -> void:
	if not _require_workshop_for_service():
		return
	if Career.pay_maintenance(18000):
		truck.replace_tires()
	_update_garage_info()
	_save_driving_state()

func _service_engine() -> void:
	if not _require_workshop_for_service():
		return
	if Career.pay_maintenance(25000):
		truck.engine_wear = maxf(0.0, truck.engine_wear - 55.0)
		truck.oil_condition = maxf(truck.oil_condition, 85.0)
		truck.repair_collision_damage()
	_update_garage_info()
	_save_driving_state()

func _service_transmission() -> void:
	if not _require_workshop_for_service():
		return
	if Career.pay_maintenance(12000):
		truck.service_transmission()
	_update_garage_info()
	_save_driving_state()

func _service_suspension() -> void:
	if not _require_workshop_for_service():
		return
	if Career.pay_maintenance(14000):
		truck.service_suspension()
	_update_garage_info()
	_save_driving_state()

func _install_premium_tires() -> void:
	if not _require_workshop_for_service():
		return
	if Career.install_accessory("premium_tires", 32000):
		truck.fit_premium_tires()
	_update_garage_info()
	_save_driving_state()

func _install_leds() -> void:
	if not _require_workshop_for_service():
		return
	if Career.install_accessory("led_headlights", 12000):
		for lamp in headlight_nodes:
			lamp.light_energy = 5.0
		headlights_on = true
		_update_headlights()
	_update_garage_info()
	_save_driving_state()

func _apply_owned_accessories() -> void:
	var accessory_nodes := {
		"front_bullbar":"FrontBullBar",
		"roof_accessory_bar":"RoofAccessoryBar",
		"mirror_upgrade":"LeftMirror"
	}
	for accessory_id in accessory_nodes:
		if accessory_id in Career.owned_accessories:
			var node := truck.get_node_or_null(str(accessory_nodes[accessory_id]))
			if node is Node3D:
				(node as Node3D).visible = true
	if "mirror_upgrade" in Career.owned_accessories:
		var right_mirror := truck.get_node_or_null("RightMirror")
		if right_mirror is Node3D:
			(right_mirror as Node3D).visible = true
	if "premium_tires" in Career.owned_accessories:
		truck.tyre_quality_multiplier = 1.12
		for wheel in truck.get_children():
			if wheel is VehicleWheel3D:
				var tyre_visual := wheel.get_node_or_null("WheelVisual") as MeshInstance3D
				if tyre_visual != null:
					tyre_visual.scale = Vector3(1.05, 1.04, 1.05)
	if "led_headlights" in Career.owned_accessories:
		for lamp in headlight_nodes:
			lamp.light_energy = 5.0
	if "high_beam_upgrade" in Career.owned_accessories:
		for lamp in headlight_nodes:
			lamp.light_energy = 8.0
			lamp.spot_range = 68.0
	for accessory_id in accessory_light_nodes:
		var lamp := accessory_light_nodes[accessory_id] as SpotLight3D
		if is_instance_valid(lamp):
			lamp.visible = (headlights_on or night_mode) and Career.owned_accessories.has(str(accessory_id))
	var visual_upgrades := {
		"mud_flaps":"MudFlaps",
		"sun_visor":"CabSunVisor",
		"chrome_grille":"ChromeFrontGrille",
		"side_steps":"MetalSideSteps",
		"air_horns_mount":"ChromeHornMount",
		"rear_guard":"RearUnderrunGuard",
		"decorative_roof_lights":"DecorativeRoofLamps",
		"side_marker_lights":"SideMarkerLights",
		"mirror_upgrade":"ChromeMirrorUpgrade",
		"cabin_interior_lights":"CabinInteriorLights",
		"wheel_hub_caps":"ChromeWheelHubCaps"
	}
	for accessory_id in visual_upgrades:
		if Career.owned_accessories.has(accessory_id):
			_create_accessory_visual(str(visual_upgrades[accessory_id]), accessory_id)

func _create_accessory_visual(node_name: String, accessory_id: String) -> void:
	if truck.get_node_or_null(node_name) != null:
		return
	if accessory_id == "wheel_hub_caps":
		for wheel in truck.get_children():
			if wheel is VehicleWheel3D:
				var cap := MeshInstance3D.new()
				cap.name = "ChromeHubCap"
				var cap_mesh := CylinderMesh.new()
				cap_mesh.top_radius = 0.22
				cap_mesh.bottom_radius = 0.22
				cap_mesh.height = 0.08
				cap.mesh = cap_mesh
				cap.rotation.z = PI * 0.5
				cap.position.x = -0.18 if wheel.position.x < 0.0 else 0.18
				cap.material_override = _mat(Color(0.72, 0.76, 0.80))
				wheel.add_child(cap)
		return
	if accessory_id == "cabin_interior_lights":
		var cabin_light := OmniLight3D.new()
		cabin_light.name = "CabinInteriorGlow"
		cabin_light.position = Vector3(0.0, 2.35, -1.0)
		cabin_light.light_color = Color(1.0, 0.76, 0.46)
		cabin_light.light_energy = 0.7
		cabin_light.omni_range = 4.0
		cabin_light.visible = night_mode
		cabin_light.add_to_group("night_lights")
		truck.add_child(cabin_light)
		return
	if accessory_id == "mirror_upgrade":
		for side in [-1.0, 1.0]:
			var mirror_shell := MeshInstance3D.new()
			mirror_shell.name = "ChromeMirrorShell"
			var shell_mesh := BoxMesh.new()
			shell_mesh.size = Vector3(0.22, 0.46, 0.30)
			mirror_shell.mesh = shell_mesh
			mirror_shell.position = Vector3(side * 1.30, 2.05, -1.65)
			mirror_shell.material_override = _mat(Color(0.56, 0.61, 0.66))
			truck.add_child(mirror_shell)
			var mirror_glass := MeshInstance3D.new()
			mirror_glass.name = "ChromeMirrorReflector"
			var glass_mesh := BoxMesh.new()
			glass_mesh.size = Vector3(0.025, 0.30, 0.21)
			mirror_glass.mesh = glass_mesh
			mirror_glass.position = Vector3(side * 1.42, 2.05, -1.65)
			var glass_material := StandardMaterial3D.new()
			glass_material.albedo_color = Color(0.20, 0.29, 0.34)
			glass_material.metallic = 0.82
			glass_material.roughness = 0.16
			mirror_glass.material_override = glass_material
			truck.add_child(mirror_glass)
		return
	if accessory_id == "side_marker_lights":
		for side in [-1.0, 1.0]:
			var marker := MeshInstance3D.new()
			marker.name = "SideMarkerLamp"
			var marker_mesh := BoxMesh.new()
			marker_mesh.size = Vector3(0.06, 0.12, 0.22)
			marker.mesh = marker_mesh
			marker.position = Vector3(side * 1.08, 1.0, 0.15)
			var marker_material := StandardMaterial3D.new()
			marker_material.albedo_color = Color(1.0, 0.48, 0.08)
			marker_material.emission_enabled = true
			marker_material.emission = Color(1.0, 0.28, 0.02)
			marker_material.emission_energy_multiplier = 1.0
			marker.material_override = marker_material
			marker.add_to_group("night_lights")
			truck.add_child(marker)
		return
	var dimensions := Vector3(1.6, 0.2, 0.12)
	var at := Vector3.ZERO
	var color := Color(0.62, 0.65, 0.68)
	match accessory_id:
		"mud_flaps":
			dimensions = Vector3(1.9, 0.55, 0.07)
			at = Vector3(0.0, 0.58, 2.36)
			color = Color(0.025, 0.03, 0.035)
		"sun_visor":
			dimensions = Vector3(2.1, 0.12, 0.42)
			at = Vector3(0.0, 2.63, -1.92)
			color = Color(0.08, 0.09, 0.10)
		"chrome_grille":
			dimensions = Vector3(1.38, 0.42, 0.08)
			at = Vector3(0.0, 1.34, -2.02)
		"side_steps":
			dimensions = Vector3(0.16, 0.18, 2.5)
			at = Vector3(1.12, 0.48, 0.12)
		"air_horns_mount":
			dimensions = Vector3(1.0, 0.12, 0.18)
			at = Vector3(0.0, 2.72, -0.72)
		"rear_guard":
			dimensions = Vector3(2.12, 0.22, 0.18)
			at = Vector3(0.0, 0.5, 2.48)
			color = Color(0.12, 0.13, 0.14)
		"decorative_roof_lights":
			dimensions = Vector3(1.35, 0.14, 0.16)
			at = Vector3(0.0, 2.78, -0.7)
			color = Color(0.88, 0.72, 0.36)
	var visual := MeshInstance3D.new()
	visual.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	visual.mesh = mesh
	visual.position = at
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = 0.78 if accessory_id in ["chrome_grille", "air_horns_mount", "side_steps", "rear_guard"] else 0.18
	material.roughness = 0.32 if material.metallic > 0.5 else 0.72
	if accessory_id == "decorative_roof_lights":
		material.emission_enabled = true
		material.emission = Color(1.0, 0.68, 0.24)
		material.emission_energy_multiplier = 1.4
	visual.material_override = material
	truck.add_child(visual)
	if accessory_id == "side_steps":
		var opposite := visual.duplicate() as MeshInstance3D
		opposite.name = "MetalSideStepsOpposite"
		opposite.position.x = -at.x
		truck.add_child(opposite)

func _install_bullbar() -> void:
	if not _require_workshop_for_service():
		return
	if Career.install_accessory("front_bullbar", 8000):
		var node := truck.get_node_or_null("FrontBullBar")
		if node is Node3D:
			(node as Node3D).visible = true
	_update_garage_info()
	_save_driving_state()

func _install_roof_bar() -> void:
	if not _require_workshop_for_service():
		return
	if Career.install_accessory("roof_accessory_bar", 6000):
		var node := truck.get_node_or_null("RoofAccessoryBar")
		if node is Node3D:
			(node as Node3D).visible = true
	_update_garage_info()
	_save_driving_state()

func _install_mirrors() -> void:
	if not _require_workshop_for_service():
		return
	if Career.install_accessory("mirror_upgrade", 4000):
		for node_name in ["LeftMirror", "RightMirror"]:
			var node := truck.get_node_or_null(node_name)
			if node is Node3D:
				(node as Node3D).visible = true
	_update_garage_info()
	_save_driving_state()

func _hire_company_driver() -> void:
	if Career.hire_default_driver():
		dialogue_label.text = "Company driver hired. Per-trip salary ₹1,800."
	_update_garage_info()

func _rent_category_driver() -> void:
	var category := str(Career.get_selected_truck_profile().get("category", "D"))
	if Career.rent_driver("Rental Driver", category):
		dialogue_label.text = "Rental driver reserved for next trip."
	_update_garage_info()

func _assign_first_driver() -> void:
	if Career.hired_drivers.is_empty():
		dialogue_label.text = "No owned driver. Hire one first."
	elif Career.assign_owned_driver(0):
		dialogue_label.text = "Owned driver assigned to next trip."
	_update_garage_info()

func _release_driver() -> void:
	if not Career.active_trip.is_empty():
		dialogue_label.text = "Active delivery में driver release नहीं कर सकते।"
		return
	Career.rented_driver.clear()
	Career.save_career()
	_update_garage_info()

func _dispatch_company_driver() -> void:
	if Career.hired_drivers.is_empty():
		dialogue_label.text = "पहले Company Driver hire करें।"
		return
	var driver_index := -1
	for i in range(Career.hired_drivers.size()):
		if str(Career.hired_drivers[i].get("status", "available")) == "available":
			driver_index = i
			break
	if driver_index < 0:
		dialogue_label.text = "कोई driver अभी available नहीं है।"
		return
	for truck_id in Career.owned_trucks:
		if str(truck_id) == Career.selected_truck:
			continue
		if Career.dispatch_driver_to_truck(driver_index, str(truck_id)):
			dialogue_label.text = "Driver dispatched. Delivery time and earnings are being tracked."
			_update_garage_info()
			return
	dialogue_label.text = "दूसरे ट्रक पर driver भेजने के लिए एक अतिरिक्त owned truck चाहिए।"

func _dispatch_rental_driver() -> void:
	for truck_id in Career.owned_trucks:
		if str(truck_id) == Career.selected_truck:
			continue
		if Career.dispatch_rental_driver_to_truck(str(truck_id)):
			dialogue_label.text = "Rental driver dispatched. Category rent will be deducted at trip completion."
			_update_garage_info()
			return
	dialogue_label.text = "दूसरे ट्रक पर rental driver भेजने के लिए एक अतिरिक्त owned truck चाहिए।"

func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.025, 0.035, 0.05, 0.78)
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 7
	style.content_margin_bottom = 7
	return style

func _mat(color: Color, roughness: float = 0.78, metallic: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = clampf(roughness, 0.0, 1.0)
	material.metallic = clampf(metallic, 0.0, 1.0)
	return material

func _on_truck_body_entered(body: Node) -> void:
	if collision_cooldown > 0.0 or not is_instance_valid(truck):
		return
	if body == trailer:
		return
	# Static road/terrain contacts must never count as crashes.
	if not body.is_in_group("traffic") and not (body is RigidBody3D):
		return
	var truck_velocity: Vector3 = truck.linear_velocity
	var obstacle_velocity := Vector3.ZERO
	if body is RigidBody3D:
		obstacle_velocity = (body as RigidBody3D).linear_velocity
	elif body is CharacterBody3D:
		obstacle_velocity = (body as CharacterBody3D).velocity
	var relative_speed_kmh := (truck_velocity - obstacle_velocity).length() * 3.6
	if relative_speed_kmh < 22.0:
		return
	var damage := truck.apply_collision_damage(relative_speed_kmh)
	if damage <= 0.0:
		return
	collision_cooldown = 2.5
	dialogue_label.text = "हल्की टक्कर! वाहन क्षति +%.2f%%" % damage
	_save_driving_state()

func _process(delta: float) -> void:
	_update_cabin_look(delta)
	_update_performance_monitor(delta)
	collision_cooldown = maxf(0.0, collision_cooldown - delta)
	var active_trip_id := str(Career.active_trip.get("job_id", "")) if not Career.active_trip.is_empty() else ""
	if active_trip_id != configured_trip_id:
		_configure_active_trip_world()
	if not game_paused and not Career.active_trip.is_empty():
		Career.record_trip_time(delta)
	_update_traffic_stream()
	_update_weather_transition(delta)
	_update_cloud_and_wind_effects(delta)
	if not game_paused:
		weather_auto_elapsed += delta
		if weather_auto_elapsed >= weather_auto_interval:
			weather_auto_elapsed = 0.0
			weather_auto_interval = traffic_rng.randf_range(180.0, 300.0)
			_cycle_weather()
	autosave_elapsed += delta
	driver_update_elapsed += delta
	if driver_update_elapsed >= 1.0:
		Career.settle_driver_dispatches()
		if is_instance_valid(garage_panel) and garage_panel.visible:
			_update_garage_info()
		driver_update_elapsed = 0.0
	if autosave_elapsed >= AUTOSAVE_INTERVAL:
		_save_driving_state()
		autosave_elapsed = 0.0
	if on_foot:
		_update_on_foot(delta)
		if Input.is_action_just_pressed("interact"):
			if not _try_dhaba_meal():
				_talk_to_guide()
		if Input.is_action_just_pressed("exit_vehicle"):
			_toggle_walk_mode()
		return
	if Input.is_action_just_pressed("exit_vehicle") and absf(truck.current_speed_kmh) < 1.0:
		_toggle_walk_mode()
	if is_instance_valid(truck):
		_update_driver_needs(delta)
		if is_instance_valid(trailer):
			trailer.set_brake_input(maxf(Input.get_action_strength("brake"), truck.traffic_signal_brake_input), truck.mass)
		truck_audio.update_engine(truck.engine_rpm, Input.get_action_strength("accelerate"), truck.engine_running)
		if truck.current_gear != last_audio_gear:
			if truck.engine_running:
				truck_audio.play_gear_shift()
			last_audio_gear = truck.current_gear
		if Input.is_action_just_pressed("brake") and absf(truck.current_speed_kmh) > 8.0:
			truck_audio.play_air_brake()
		if Input.is_action_just_pressed("interact"):
			if not _try_trailer_coupling():
				_try_dhaba_meal()
		if Input.is_action_just_pressed("refuel"):
			_try_refuel()
		if Input.is_action_just_pressed("engine_toggle"):
			_toggle_engine()
		if Input.is_action_just_pressed("cycle_horn"):
			_cycle_horn_type()
		if Input.is_action_just_pressed("toggle_hazards"):
			truck.toggle_hazards()
		if Input.is_action_just_pressed("cycle_wiper_speed"):
			_cycle_wiper_speed()
		if Input.is_action_just_pressed("windshield_washer"):
			_activate_windshield_washer()
		_update_vehicle_effects(delta)
		_update_terrain_tracks()
		_update_wipers(delta)
		_update_windshield_surface(delta)
		_check_rollover(delta)
		speed_label.text = "%03d km/h" % int(absf(truck.current_speed_kmh))
		status_label.text = "%s | %s | %s | %s | %s | %s" % ["MANUAL G%d" % truck.current_gear if truck.manual_transmission else "AUTO", "REV" if truck.reverse_selected else "FWD", "NIGHT" if night_mode else "DAY", weather_state, truck.road_surface_name.to_upper(), "PUNCTURE" if not truck.punctured_wheels.is_empty() else "TYRES OK"]
		rpm_label.text = "ENGINE: %04d RPM" % int(truck.engine_rpm)
		fuel_label.text = "FUEL: %03d L | LOAD: %.1f T | AVG: %.1f km/L | ENERGY: %.0f%%" % [int(truck.fuel_litres), trailer.cargo_mass_kg / 1000.0, truck.get_estimated_average_km_per_litre(), driver_energy]
		var moved := truck.global_position.distance_to(last_position)
		if moved < 5.0 and moved > 0.001:
			distance_since_save += moved
			truck.apply_distance_wear(moved)
			GameSave.total_distance_km += moved / 1000.0
			var forward_moved := (truck.global_position - last_position).dot(-truck.global_transform.basis.z)
			if forward_moved > 0.0:
				Career.record_trip_distance(forward_moved / 1000.0)
		last_position = truck.global_position
		trip_label.text = "CAREER DISTANCE: %.2f km" % Career.lifetime_distance_km
		if Career.active_trip.is_empty():
			navigation_label.text = "NAV: Accept a delivery to start a route."
		else:
			var route_total := float(Career.active_trip.get("distance_km", 0.0))
			var route_progress := float(Career.active_trip.get("progress_km", 0.0))
			var route_remaining := maxf(0.0, route_total - route_progress)
			var route_hint := _get_next_road_instruction()
			var elapsed_seconds := int(Career.active_trip.get("elapsed_seconds", 0.0))
			var elapsed_text := "%02d:%02d" % [elapsed_seconds / 60, elapsed_seconds % 60]
			var required_seconds := int(Career.active_trip.get("minimum_duration_seconds", Career.MIN_TRIP_DURATION_SECONDS))
			var required_text := "%02d:%02d" % [required_seconds / 60, required_seconds % 60]
			navigation_label.text = "NAV → %s | %.1f / %.1f km | %.1f km left | TIME %s / %s\n%s" % [str(Career.active_trip.get("to", "Destination")), route_progress, route_total, route_remaining, elapsed_text, required_text, route_hint]
		career_label.text = "CASH: ₹%d | TRIPS: %d" % [Career.balance, Career.completed_trips]
		job_label.text = Career.get_board_text()
		if Career.active_trip.is_empty():
			job_button.text = "ACCEPT DELIVERY"
			job_button.disabled = false
		else:
			job_button.text = "DELIVERY IN PROGRESS"
			job_button.disabled = true
			if Career.can_complete_trip():
				if not delivery_parking_pending:
					_begin_delivery_parking()
				elif delivery_parking_truck_inside and delivery_parking_trailer_inside:
					_try_complete_delivery_parking()
		if distance_since_save >= 500.0:
			GameSave.fuel_litres = truck.fuel_litres
			GameSave.save_game()
			Career.save_career()
			distance_since_save = 0.0
	if Input.is_action_just_pressed("toggle_day_night"):
		_toggle_day_night()
	if Input.is_action_just_pressed("toggle_headlights"):
		_toggle_headlights()
	if Input.is_action_just_pressed("cycle_weather"):
		_cycle_weather()
	if Input.is_action_just_pressed("toggle_camera"):
		_toggle_camera_view()

static func is_delivery_parking_aligned(truck_forward: Vector3, bay_forward: Vector3, max_angle_degrees: float = 12.0) -> bool:
	if truck_forward.length_squared() < 0.0001 or bay_forward.length_squared() < 0.0001:
		return false
	var limit := clampf(max_angle_degrees, 0.0, 90.0)
	return truck_forward.normalized().dot(bay_forward.normalized()) >= cos(deg_to_rad(limit))

func _begin_delivery_parking() -> void:
	if delivery_parking_pending or not is_instance_valid(truck) or not is_instance_valid(trailer):
		return
	delivery_parking_pending = true
	delivery_parking_truck_inside = false
	delivery_parking_trailer_inside = false
	delivery_parking_bay = Node3D.new()
	delivery_parking_bay.name = "DestinationTruckParkingBay"
	delivery_parking_bay.global_position = truck.global_position + truck.global_transform.basis * Vector3(0.0, 0.0, -18.0)
	delivery_parking_bay.global_rotation.y = truck.global_rotation.y
	add_child(delivery_parking_bay)
	var pad := MeshInstance3D.new()
	pad.name = "ParkingBayConcretePad"
	var pad_mesh := BoxMesh.new()
	pad_mesh.size = Vector3(5.2, 0.08, 36.0)
	pad.mesh = pad_mesh
	pad.position.y = -0.10
	pad.material_override = _mat(Color(0.25, 0.28, 0.29))
	delivery_parking_bay.add_child(pad)
	for side in [-1.0, 1.0]:
		var line := MeshInstance3D.new()
		line.name = "ParkingBayBoundaryLine"
		var line_mesh := BoxMesh.new()
		line_mesh.size = Vector3(0.14, 0.025, 35.0)
		line.mesh = line_mesh
		line.position = Vector3(side * 2.42, -0.045, 0.0)
		line.material_override = _mat(Color(0.92, 0.82, 0.28))
		delivery_parking_bay.add_child(line)
	var area := Area3D.new()
	area.name = "DeliveryParkingDetectionArea"
	area.collision_layer = 0
	area.collision_mask = 1
	var shape_node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(4.8, 3.0, 34.0)
	shape_node.shape = shape
	area.add_child(shape_node)
	area.body_entered.connect(_on_delivery_parking_body_entered)
	area.body_exited.connect(_on_delivery_parking_body_exited)
	delivery_parking_bay.add_child(area)
	delivery_parking_area = area
	dialogue_label.text = "गंतव्य आ गया। पीली लाइनों के बीच ट्रक और ट्रेलर पार्क करें, फिर पूरी तरह रोकें।"

func _on_delivery_parking_body_entered(body: Node3D) -> void:
	if body == truck:
		delivery_parking_truck_inside = true
	elif body == trailer:
		delivery_parking_trailer_inside = true

func _on_delivery_parking_body_exited(body: Node3D) -> void:
	if body == truck:
		delivery_parking_truck_inside = false
	elif body == trailer:
		delivery_parking_trailer_inside = false

func _try_complete_delivery_parking() -> void:
	if not delivery_parking_pending or not Career.can_complete_trip():
		return
	if not Career.is_delivery_stop_ready(truck.current_speed_kmh, 0.5):
		dialogue_label.text = "पार्किंग बे के अंदर ट्रक और ट्रेलर रोकें।"
		return
	var truck_forward := -truck.global_transform.basis.z.normalized()
	var bay_forward := -delivery_parking_bay.global_transform.basis.z.normalized()
	if not is_delivery_parking_aligned(truck_forward, bay_forward):
		dialogue_label.text = "ट्रक को पार्किंग लाइनों के समानांतर सीधा करें।"
		return
	var delivery_result: Dictionary = Career.complete_trip()
	if not bool(delivery_result.get("ok", false)):
		dialogue_label.text = "डिलीवरी पार्किंग पूरी नहीं हुई: %s" % str(delivery_result.get("message", "Unknown error"))
		return
	trailer.load_cargo(0.0)
	truck.set_towed_mass(trailer.mass)
	delivery_parking_pending = false
	if is_instance_valid(delivery_parking_bay):
		delivery_parking_bay.queue_free()
	delivery_parking_bay = null
	delivery_parking_area = null
	delivery_parking_truck_inside = false
	delivery_parking_trailer_inside = false
	status_label.text = "DELIVERED • PARKED | NET ₹%d" % int(delivery_result.get("net", 0))
	dialogue_label.text = "डिलीवरी पूरी। ट्रक और खाली ट्रेलर सुरक्षित पार्क हो गए।"

func _input(event: InputEvent) -> void:
	if not is_instance_valid(camera):
		return
	if camera_mode == 1:
		_handle_cabin_look_input(event)
		return
	if camera_mode not in [0, 2]:
		return
	if event is InputEventMouseButton:
		var mouse_button := event as InputEventMouseButton
		if mouse_button.button_index == MOUSE_BUTTON_RIGHT:
			camera_drag_active = mouse_button.pressed
			camera_last_pointer = mouse_button.position
		elif mouse_button.pressed and mouse_button.button_index == MOUSE_BUTTON_WHEEL_UP:
			camera_orbit_distance = clampf(camera_orbit_distance - 0.8, 4.5, 22.0)
			_update_orbit_camera()
		elif mouse_button.pressed and mouse_button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			camera_orbit_distance = clampf(camera_orbit_distance + 0.8, 4.5, 22.0)
			_update_orbit_camera()
	elif event is InputEventMouseMotion and camera_drag_active:
		var motion := event as InputEventMouseMotion
		var pointer_delta := motion.position - camera_last_pointer
		camera_last_pointer = motion.position
		_apply_camera_drag(pointer_delta)
	elif event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed and camera_touch_id == -1:
			camera_touch_id = touch.index
			camera_last_pointer = touch.position
		elif not touch.pressed and touch.index == camera_touch_id:
			camera_touch_id = -1
	elif event is InputEventScreenDrag:
		var screen_drag := event as InputEventScreenDrag
		if screen_drag.index == camera_touch_id:
			_apply_camera_drag(screen_drag.relative)
	elif event is InputEventMagnifyGesture:
		var magnify := event as InputEventMagnifyGesture
		camera_orbit_distance = clampf(camera_orbit_distance / maxf(magnify.factor, 0.1), 4.5, 22.0)
		_update_orbit_camera()

func _handle_cabin_look_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			camera_touch_id = touch.index
			camera_last_pointer = touch.position
			cabin_look_returning = false
		else:
			if touch.index == camera_touch_id:
				camera_touch_id = -1
				cabin_look_hold_timer = 3.0
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == camera_touch_id:
			# Dragging right looks left; dragging left looks right.
			cabin_look_target_yaw = calculate_cabin_look_yaw(cabin_look_target_yaw, drag.relative.x)
			cabin_look_yaw = cabin_look_target_yaw
			camera.rotation = Vector3(deg_to_rad(-2.0), cabin_look_yaw, 0.0)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			camera_drag_active = true
			camera_last_pointer = event.position
			cabin_look_returning = false
		else:
			camera_drag_active = false
			cabin_look_hold_timer = 3.0
	elif event is InputEventMouseMotion and camera_drag_active:
		var motion := event as InputEventMouseMotion
		var delta_x := motion.position.x - camera_last_pointer.x
		camera_last_pointer = motion.position
		cabin_look_target_yaw = calculate_cabin_look_yaw(cabin_look_target_yaw, delta_x)
		cabin_look_yaw = cabin_look_target_yaw
		camera.rotation = Vector3(deg_to_rad(-2.0), cabin_look_yaw, 0.0)

func _update_cabin_look(delta: float) -> void:
	if camera_mode != 1 or not is_instance_valid(camera):
		return
	if camera_touch_id != -1 or camera_drag_active:
		return
	if absf(cabin_look_yaw) < 0.001:
		cabin_look_yaw = 0.0
		cabin_look_target_yaw = 0.0
		cabin_look_returning = false
		return
	if cabin_look_hold_timer > 0.0:
		cabin_look_hold_timer = maxf(0.0, cabin_look_hold_timer - delta)
		return
	# Return smoothly to the road-facing view over about four seconds.
	cabin_look_returning = true
	cabin_look_yaw = move_toward(cabin_look_yaw, 0.0, absf(cabin_look_yaw) * delta / 4.0 + delta * 0.035)
	camera.rotation = Vector3(deg_to_rad(-2.0), cabin_look_yaw, 0.0)
	if absf(cabin_look_yaw) < 0.008:
		cabin_look_yaw = 0.0
		cabin_look_target_yaw = 0.0
		camera.rotation = Vector3(deg_to_rad(-2.0), 0.0, 0.0)
		cabin_look_returning = false

func _apply_camera_drag(pointer_delta: Vector2) -> void:
	camera_orbit_yaw = wrapf(camera_orbit_yaw - pointer_delta.x * 0.008, -PI, PI)
	camera_orbit_pitch = clampf(camera_orbit_pitch - pointer_delta.y * 0.006, -1.05, 0.20)
	_update_orbit_camera()

func _update_orbit_camera() -> void:
	if not is_instance_valid(camera):
		return
	var distance := camera_orbit_distance
	var horizontal := cos(camera_orbit_pitch) * distance
	camera.position = Vector3(sin(camera_orbit_yaw) * horizontal, 1.25 - sin(camera_orbit_pitch) * distance, cos(camera_orbit_yaw) * horizontal)
	camera.rotation = Vector3(camera_orbit_pitch, camera_orbit_yaw, 0.0)

func _toggle_camera_view() -> void:
	if not is_instance_valid(camera) or not is_instance_valid(truck):
		return
	camera_mode = next_camera_mode(camera_mode)
	cabin_camera = camera_mode == 1
	camera_drag_active = false
	camera_touch_id = -1
	cabin_look_yaw = 0.0
	cabin_look_target_yaw = 0.0
	cabin_look_hold_timer = 0.0
	cabin_look_returning = false
	match camera_mode:
		0: # Exterior full-truck orbit, default view.
			camera_orbit_yaw = 0.0
			camera_orbit_pitch = -0.24
			camera_orbit_distance = 9.0
			_update_orbit_camera()
		1: # Driver eye point inside the cab.
			camera.position = Vector3(-0.52, 2.1, -0.35)
			cabin_look_yaw = 0.0
			cabin_look_target_yaw = 0.0
			cabin_look_hold_timer = 0.0
			camera.rotation_degrees = Vector3(-2.0, 0.0, 0.0)
		2: # Free 360-degree inspection orbit with wider zoom range.
			camera_orbit_yaw = 0.0
			camera_orbit_pitch = -0.18
			camera_orbit_distance = 12.0
			_update_orbit_camera()
		3: # Roof-mounted view over the cab.
			camera.position = Vector3(0.0, 4.25, 1.15)
			camera.rotation_degrees = Vector3(-48.0, 0.0, 0.0)
		4: # Bonnet / front-fascia view.
			camera.position = Vector3(0.0, 1.78, -2.55)
			camera.rotation_degrees = Vector3(-1.5, 0.0, 0.0)
		5: # Low side tracking view, useful for wheels and suspension.
			camera.position = Vector3(4.8, 1.25, 3.2)
			camera.rotation = Vector3(-0.12, deg_to_rad(56.0), 0.0)
		6: # Front-facing cinematic follow view.
			camera.position = Vector3(0.0, 3.0, -8.0)
			camera.rotation_degrees = Vector3(-10.0, 180.0, 0.0)
	var cabin_shell := truck.get_node_or_null("Cabin") as MeshInstance3D
	var cabin_interior := truck.get_node_or_null("CabinInterior") as Node3D
	if cabin_shell != null:
		cabin_shell.visible = not cabin_camera
	if cabin_interior != null:
		cabin_interior.visible = cabin_camera

static func calculate_cabin_look_yaw(current_yaw: float, drag_delta_x: float) -> float:
	return clampf(current_yaw - drag_delta_x * 0.006, deg_to_rad(-72.0), deg_to_rad(72.0))

static func next_camera_mode(current_mode: int) -> int:
	return posmod(current_mode + 1, 7)

func _get_next_road_instruction() -> String:
	if not is_instance_valid(truck) or not is_instance_valid(world_streamer):
		return "ROAD: awaiting vehicle position"
	var travelled_m := maxf(0.0, -truck.global_position.z)
	var remaining_m := 1440.0
	if not Career.active_trip.is_empty():
		var route_total := maxf(0.0, float(Career.active_trip.get("distance_km", 0.0)))
		var route_progress := maxf(0.0, float(Career.active_trip.get("progress_km", 0.0)))
		remaining_m = maxf(0.0, route_total - route_progress) * 1000.0
	var route_offset := int(world_streamer.get("_route_profile_offset"))
	return IndianWorldStreamer.get_next_junction_guidance(travelled_m, route_offset, remaining_m)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_save_driving_state()

func _toggle_walk_mode() -> void:
	if not on_foot:
		if absf(truck.current_speed_kmh) > 1.0:
			dialogue_label.text = "पहले ट्रक पूरी तरह रोकें।"
			return
		on_foot = true
		truck.controls_enabled = false
		foot_player = CharacterBody3D.new()
		foot_player.name = "PlayerOnFoot"
		foot_player.position = truck.global_position + truck.global_transform.basis.x * 2.8
		foot_player.position.y = 0.0
		foot_player.floor_snap_length = 0.55
		foot_player.floor_max_angle = deg_to_rad(50.0)
		foot_player.collision_layer = 2
		foot_player.collision_mask = 1
		var capsule := CapsuleShape3D.new()
		capsule.radius = 0.34
		capsule.height = 1.65
		var collider := CollisionShape3D.new()
		collider.shape = capsule
		collider.position.y = 0.86
		foot_player.add_child(collider)
		var body_mesh := CapsuleMesh.new()
		body_mesh.radius = 0.34
		body_mesh.height = 1.65
		var body_visual := MeshInstance3D.new()
		body_visual.mesh = body_mesh
		body_visual.position.y = 0.86
		body_visual.material_override = _mat(Color(0.18, 0.32, 0.62))
		foot_player.add_child(body_visual)
		add_child(foot_player)
		foot_camera = Camera3D.new()
		foot_camera.position = Vector3(0, 1.55, 3.0)
		foot_camera.rotation_degrees.x = -8.0
		foot_player.add_child(foot_camera)
		foot_camera.current = true
		camera.current = false
		_spawn_local_guide()
		dialogue_label.text = "आप ट्रक से उतर गए। लोकल आदमी से रास्ता पूछने के लिए TALK दबाएँ।"
	else:
		on_foot = false
		if is_instance_valid(foot_player):
			foot_player.queue_free()
		if is_instance_valid(local_guide):
			local_guide.queue_free()
		camera.current = true
		truck.controls_enabled = true
		dialogue_label.text = "आप वापस ट्रक में बैठ गए।"

func _update_driver_needs(delta: float) -> void:
	meal_elapsed += delta
	if meal_elapsed >= 180.0:
		meal_elapsed = 0.0
		driver_energy = maxf(0.0, driver_energy - 5.0)
	if driver_energy <= 25.0:
		dhaba_hint_elapsed += delta
		if dhaba_hint_elapsed >= 30.0:
			dialogue_label.text = "DRIVER TIRED: Stop at a DHABA and buy a meal (₹250)."
			dhaba_hint_elapsed = 0.0

func _on_weighbridge_reached(_gate: Area3D) -> void:
	var cargo_tonnes := trailer.cargo_mass_kg / 1000.0
	var capacity_tonnes := float(Career.get_selected_truck_profile().get("capacity_kg", 0.0)) / 1000.0
	var gross_tonnes := (truck.base_mass_kg + trailer.empty_mass_kg + trailer.cargo_mass_kg) / 1000.0
	if trailer.cargo_mass_kg > float(Career.get_selected_truck_profile().get("capacity_kg", 0.0)) + 1.0:
		dialogue_label.text = "WEIGHBRIDGE: OVERLOAD %.1f t / %.1f t. Cargo must be reduced." % [cargo_tonnes, capacity_tonnes]
	else:
		dialogue_label.text = "WEIGHBRIDGE: PASS | Cargo %.1f t / %.1f t | Gross %.1f t" % [cargo_tonnes, capacity_tonnes, gross_tonnes]

func _on_toll_gate_reached(gate: Area3D) -> void:
	if bool(gate.get_meta("paid", false)):
		return
	const TOLL_FEE := 150
	if Career.pay_maintenance(TOLL_FEE):
		gate.set_meta("paid", true)
		dialogue_label.text = "टोल भुगतान: ₹%d" % TOLL_FEE
	else:
		dialogue_label.text = "टोल शुल्क ₹%d के लिए पर्याप्त पैसे नहीं हैं।" % TOLL_FEE
	career_label.text = "CASH: ₹%d | TRIPS: %d" % [Career.balance, Career.completed_trips]

func _try_refuel() -> bool:
	if not is_instance_valid(truck) or absf(truck.current_speed_kmh) > 2.0:
		return false
	var nearest_station: Node3D = null
	var nearest_distance := 22.0
	for service in get_tree().get_nodes_in_group("fuel_station"):
		if not is_instance_valid(service) or not (service is Node3D):
			continue
		var distance := truck.global_position.distance_to((service as Node3D).global_position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest_station = service as Node3D
	if nearest_station == null:
		dialogue_label.text = "डीजल भरवाने के लिए पेट्रोल पंप के पास ट्रक रोकें।"
		return true
	var litres_needed := truck.tank_capacity_litres - truck.fuel_litres
	if litres_needed <= 0.1:
		dialogue_label.text = "टंकी पहले से भरी हुई है।"
		return true
	var price_per_litre := 92.0
	var total_cost := int(ceil(litres_needed * price_per_litre))
	if not Career.pay_maintenance(total_cost):
		dialogue_label.text = "डीजल के लिए ₹%d चाहिए।" % total_cost
		return true
	var added := truck.refuel(litres_needed)
	dialogue_label.text = "डीजल भरा: %.1f L | खर्च ₹%d" % [added, total_cost]
	career_label.text = "CASH: ₹%d | TRIPS: %d" % [Career.balance, Career.completed_trips]
	return true

func _try_dhaba_meal() -> bool:
	if not is_instance_valid(truck) or absf(truck.current_speed_kmh) > 2.0:
		return false
	var nearest_dhaba: Node3D = null
	var nearest_distance := 18.0
	for service in get_tree().get_nodes_in_group("dhaba_service"):
		if not is_instance_valid(service) or not (service is Node3D):
			continue
		var distance := truck.global_position.distance_to((service as Node3D).global_position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest_dhaba = service as Node3D
	if nearest_dhaba == null:
		return false
	if not Career.pay_maintenance(250):
		dialogue_label.text = "DHABA: Meal costs ₹250. Insufficient cash."
		return true
	driver_energy = minf(100.0, driver_energy + 35.0)
	dialogue_label.text = "DHABA: Meal purchased for ₹250. Driver energy %.0f%%." % driver_energy
	career_label.text = "CASH: ₹%d | TRIPS: %d" % [Career.balance, Career.completed_trips]
	return true

func _update_on_foot(delta: float) -> void:
	if not is_instance_valid(foot_player):
		return
	var move_input := Input.get_vector("steer_left", "steer_right", "brake", "accelerate")
	var move_dir := truck.global_transform.basis * Vector3(move_input.x, 0.0, -move_input.y)
	move_dir.y = 0.0
	if move_dir.length() > 1.0:
		move_dir = move_dir.normalized()
	foot_player.velocity.x = move_dir.x * 3.2
	foot_player.velocity.z = move_dir.z * 3.2
	foot_player.velocity.y -= 22.0 * delta
	foot_player.move_and_slide()
	if foot_player.global_position.y < -4.0:
		# Safety recovery for streamed-world seams or any missing collision tile.
		foot_player.global_position = Vector3(truck.global_position.x + truck.global_transform.basis.x.x * 2.8, 0.0, truck.global_position.z + truck.global_transform.basis.x.z * 2.8)
		foot_player.velocity = Vector3.ZERO
		dialogue_label.text = "सुरक्षित स्थान पर वापस रखा गया—आगे जमीन की टक्कर जाँचें।"

func _spawn_local_guide() -> void:
	local_guide = Node3D.new()
	local_guide.name = "VillageRoadGuide"
	guide_position = truck.global_position + truck.global_transform.basis.x * 7.0 - truck.global_transform.basis.z * 15.0
	local_guide.global_position = guide_position
	# Low-poly articulated human NPC assembled from separate 3D body parts.
	_add_person_part(local_guide,"Torso",Vector3(0,1.13,0),Vector3(0.48,0.72,0.25),_mat(Color(0.72,0.30,0.08)))
	_add_person_part(local_guide,"Head",Vector3(0,1.82,0),Vector3(0.43,0.48,0.43),_mat(Color(0.48,0.29,0.18)),true)
	_add_person_part(local_guide,"Hair",Vector3(0,2.04,0),Vector3(0.44,0.16,0.44),_mat(Color(0.075,0.055,0.04)),true)
	_add_person_part(local_guide,"LeftArm",Vector3(-0.34,1.18,0),Vector3(0.16,0.68,0.17),_mat(Color(0.48,0.29,0.18)),true)
	_add_person_part(local_guide,"RightArm",Vector3(0.34,1.18,0),Vector3(0.16,0.68,0.17),_mat(Color(0.48,0.29,0.18)),true)
	_add_person_part(local_guide,"LeftLeg",Vector3(-0.13,0.43,0),Vector3(0.19,0.72,0.22),_mat(Color(0.12,0.16,0.22)),true)
	_add_person_part(local_guide,"RightLeg",Vector3(0.13,0.43,0),Vector3(0.19,0.72,0.22),_mat(Color(0.12,0.16,0.22)),true)
	_add_person_part(local_guide,"LeftShoe",Vector3(-0.13,0.08,-0.07),Vector3(0.22,0.12,0.36),_mat(Color(0.035,0.03,0.025)))
	_add_person_part(local_guide,"RightShoe",Vector3(0.13,0.08,-0.07),Vector3(0.22,0.12,0.36),_mat(Color(0.035,0.03,0.025)))
	var marker := Label3D.new()
	marker.text = "गाँव वाला"
	marker.position.y = 2.45
	marker.font_size = UI_THEME.FONT_WORLD_MARKER
	local_guide.add_child(marker)
	add_child(local_guide)

func _add_person_part(parent: Node3D, part_name: String, at: Vector3, dimensions: Vector3, material: Material, rounded := false) -> void:
	var part := MeshInstance3D.new()
	part.name = part_name
	if rounded:
		var capsule := CapsuleMesh.new()
		capsule.radius = minf(dimensions.x, dimensions.z) * 0.5
		capsule.height = maxf(dimensions.y, capsule.radius * 2.0)
		part.mesh = capsule
	else:
		var box := BoxMesh.new()
		box.size = dimensions
		part.mesh = box
	part.material_override = material
	part.position = at
	parent.add_child(part)

func _talk_to_guide() -> void:
	if not on_foot or not is_instance_valid(local_guide) or not is_instance_valid(foot_player):
		return
	if foot_player.global_position.distance_to(local_guide.global_position) > 4.5:
		dialogue_label.text = "गाँव वाले के पास जाकर TALK दबाएँ।"
		return
	dialogue_label.text = "गाँव वाला: आगे मुख्य सड़क खुदी है। दाईं तरफ पुराना कच्चा रास्ता है। ट्रक खाली हो तो धीरे निकल जाएगा, लेकिन माल लदा है तो बहुत धीमे चलना—गड्ढों में सामान खिसक सकता है।"

func _toggle_headlights() -> void:
	headlights_on = not headlights_on
	_update_headlights()

func _toggle_day_night() -> void:
	night_mode = not night_mode
	sun.visible = not night_mode
	sun.light_energy = 0.0 if night_mode else 1.1
	moon.visible = night_mode
	moon_visual.visible = night_mode
	if is_instance_valid(star_field):
		star_field.visible = night_mode and weather_state not in ["CLOUDY", "MONSOON", "RAIN", "FOG"]
	if is_instance_valid(sun_visual):
		sun_visual.visible = not night_mode
	world_environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world_environment.environment.ambient_light_color = Color(0.20, 0.25, 0.39) if night_mode else Color(0.62, 0.68, 0.78)
	world_environment.environment.ambient_light_energy = 0.42 if night_mode else 0.7
	world_environment.environment.fog_light_color = Color(0.075, 0.095, 0.16) if night_mode else Color(0.66, 0.75, 0.82)
	world_environment.environment.fog_density = 0.0022 if night_mode else 0.0018
	world_environment.environment.background_color = Color(0.018, 0.028, 0.065) if night_mode else Color(0.62, 0.75, 0.88)
	sky_material.sky_top_color = Color(0.008, 0.014, 0.045) if night_mode else Color(0.12, 0.32, 0.62)
	sky_material.sky_horizon_color = Color(0.035, 0.055, 0.11) if night_mode else Color(0.62, 0.75, 0.88)
	sky_material.ground_bottom_color = Color(0.012, 0.018, 0.035) if night_mode else Color(0.24, 0.28, 0.32)
	_update_headlights()
	_update_world_lights()
	if is_instance_valid(world_streamer):
		world_streamer.set_night_mode(night_mode)
	_apply_weather()

func _build_settings_panel(layer: CanvasLayer) -> void:
	settings_panel = PanelContainer.new()
	settings_panel.position = Vector2(14, 190)
	settings_panel.custom_minimum_size = Vector2(320, 300)
	settings_panel.add_theme_stylebox_override("panel", _panel_style())
	settings_panel.visible = false
	layer.add_child(settings_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	settings_panel.add_child(box)
	var heading := Label.new()
	heading.text = "GRAPHICS & PERFORMANCE"
	box.add_child(heading)
	var quality_label := Label.new()
	quality_label.text = "Graphics quality"
	box.add_child(quality_label)
	settings_quality = OptionButton.new()
	settings_quality.add_item("LOW")
	settings_quality.add_item("MEDIUM")
	settings_quality.add_item("HIGH")
	settings_quality.add_item("ULTRA")
	settings_quality.select(maxi(0, ["LOW", "MEDIUM", "HIGH", "ULTRA"].find(GameSettings.graphics_quality)))
	settings_quality.item_selected.connect(_on_graphics_quality_selected)
	box.add_child(settings_quality)
	var fps_label_control := Label.new()
	fps_label_control.text = "Frame-rate target"
	box.add_child(fps_label_control)
	settings_fps = OptionButton.new()
	settings_fps.add_item("30 FPS")
	settings_fps.add_item("60 FPS")
	settings_fps.select(1 if GameSettings.target_fps >= 60 else 0)
	settings_fps.item_selected.connect(_on_fps_selected)
	box.add_child(settings_fps)
	var volume_title := Label.new()
	volume_title.text = "Master volume"
	box.add_child(volume_title)
	settings_volume = HSlider.new()
	settings_volume.min_value = 0.0
	settings_volume.max_value = 1.0
	settings_volume.step = 0.05
	settings_volume.value = GameSettings.master_volume
	settings_volume.value_changed.connect(_on_master_volume_changed)
	box.add_child(settings_volume)
	settings_volume_label = Label.new()
	settings_volume_label.text = "%d%%" % int(GameSettings.master_volume * 100.0)
	box.add_child(settings_volume_label)
	var ui_scale_title := Label.new()
	ui_scale_title.text = "Settings panel size"
	box.add_child(ui_scale_title)
	settings_ui_scale = HSlider.new()
	settings_ui_scale.min_value = 0.85
	settings_ui_scale.max_value = 1.35
	settings_ui_scale.step = 0.05
	settings_ui_scale.value = GameSettings.ui_scale
	settings_ui_scale.value_changed.connect(_on_ui_scale_changed)
	box.add_child(settings_ui_scale)
	settings_ui_scale_label = Label.new()
	settings_ui_scale_label.text = "%d%%" % int(GameSettings.ui_scale * 100.0)
	box.add_child(settings_ui_scale_label)
	var note := Label.new()
	note.text = "Actual FPS depends on device load and scene complexity."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(note)
	_add_garage_button(box, "RESET SETTINGS", _reset_settings_from_ui)
	_add_garage_button(box, "CLOSE", _toggle_settings_panel)
	settings_panel.scale = Vector2.ONE * GameSettings.ui_scale
	_apply_runtime_graphics_settings()

func _reset_settings_from_ui() -> void:
	GameSettings.reset_all_settings()
	if is_instance_valid(settings_quality):
		settings_quality.select(2)
	if is_instance_valid(settings_fps):
		settings_fps.select(1)
	if is_instance_valid(settings_volume):
		settings_volume.value = GameSettings.master_volume
	if is_instance_valid(settings_volume_label):
		settings_volume_label.text = "%d%%" % int(GameSettings.master_volume * 100.0)
	if is_instance_valid(settings_ui_scale):
		settings_ui_scale.value = GameSettings.ui_scale
	if is_instance_valid(settings_ui_scale_label):
		settings_ui_scale_label.text = "%d%%" % int(GameSettings.ui_scale * 100.0)
	if is_instance_valid(settings_panel):
		settings_panel.scale = Vector2.ONE
	_apply_runtime_graphics_settings()

func _on_master_volume_changed(value: float) -> void:
	GameSettings.set_master_volume(value)
	if is_instance_valid(settings_volume_label):
		settings_volume_label.text = "%d%%" % int(value * 100.0)

func _on_ui_scale_changed(value: float) -> void:
	GameSettings.set_ui_scale(value)
	settings_panel.scale = Vector2.ONE * value
	if is_instance_valid(settings_ui_scale_label):
		settings_ui_scale_label.text = "%d%%" % int(value * 100.0)

func _toggle_settings_panel() -> void:
	settings_panel.visible = not settings_panel.visible
	save_panel.visible = false
	garage_panel.visible = false

func _on_graphics_quality_selected(index: int) -> void:
	GameSettings.set_graphics_quality(["LOW", "MEDIUM", "HIGH", "ULTRA"][clampi(index, 0, 3)])
	_apply_runtime_graphics_settings()

func _on_fps_selected(index: int) -> void:
	GameSettings.set_target_fps(60 if index == 1 else 30)

func _apply_runtime_graphics_settings() -> void:
	if is_instance_valid(world_environment) and is_instance_valid(sun):
		GameSettings.apply_graphics(world_environment.environment, sun, get_viewport())
	if is_instance_valid(rain_particles):
		rain_particles.amount = GameSettings.quality_int(55, 80, 105, 140)
	if is_instance_valid(snow_particles):
		snow_particles.amount = GameSettings.quality_int(45, 70, 95, 125)
	if is_instance_valid(fog_mist_particles):
		fog_mist_particles.amount = GameSettings.quality_int(8, 14, 22, 28)
	if is_instance_valid(exhaust_particles):
		exhaust_particles.amount = GameSettings.quality_int(16, 26, 36, 48)
	if is_instance_valid(dust_particles):
		dust_particles.amount = GameSettings.quality_int(10, 22, 34, 48)
	if is_instance_valid(water_splash_particles):
		water_splash_particles.amount = GameSettings.quality_int(8, 16, 24, 36)
	if is_instance_valid(mud_splash_particles):
		mud_splash_particles.amount = GameSettings.quality_int(6, 12, 20, 30)
