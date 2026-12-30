extends Node3D

const TRUCK_SCENE := preload("res://scenes/truck.tscn")
const TRAILER_SCENE := preload("res://scenes/trailer.tscn")
const ROAD_LENGTH := 900.0

var truck: TruckController
var speed_label: Label
var status_label: Label
var world_environment: WorldEnvironment
var sun: DirectionalLight3D
var night_mode := false
var camera: Camera3D
var cabin_camera := false
var rpm_label: Label
var fuel_label: Label
var trip_label: Label
var last_position := Vector3.ZERO
var distance_since_save := 0.0
var career_label: Label
var job_label: Label
var job_button: Button
var trailer: CargoTrailer

func _ready() -> void:
	_setup_input()
	_build_environment()
	_build_road()
	_spawn_truck()
	_spawn_trailer()
	_build_hud()
	last_position = truck.global_position
	_build_mobile_controls()
	_spawn_traffic()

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
	_add_key("toggle_lights", KEY_L)

func _add_key(action: String, key: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var event := InputEventKey.new()
	event.physical_keycode = key
	InputMap.action_add_event(action, event)

func _build_environment() -> void:
	world_environment = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.12, 0.32, 0.62)
	sky_material.sky_horizon_color = Color(0.62, 0.75, 0.88)
	sky.sky_material = sky_material
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.68, 0.78)
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world_environment.environment = env
	add_child(world_environment)

	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -25, 0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	add_child(sun)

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
	camera = Camera3D.new()
	camera.name = "ChaseCamera"
	camera.position = Vector3(0, 5.2, 10.5)
	camera.rotation_degrees = Vector3(-19, 0, 0)
	camera.current = true
	truck.add_child(camera)

func _spawn_trailer() -> void:
	trailer = TRAILER_SCENE.instantiate() as CargoTrailer
	trailer.position = truck.position + Vector3(0, 0.8, 7.0)
	add_child(trailer)
	var hitch := PinJoint3D.new()
	hitch.name = "TrailerHitch"
	add_child(hitch)
	hitch.global_position = truck.global_position + Vector3(0, 1.0, 2.5)
	hitch.node_a = truck.get_path()
	hitch.node_b = trailer.get_path()
	trailer.load_cargo(4500.0)
	truck.set_cargo_mass(trailer.cargo_mass_kg)

func _spawn_traffic() -> void:
	for i in range(8):
		var lane_x := -2.4 if i % 2 == 0 else 2.4
		var direction := Vector3(0, 0, -1) if i % 2 == 0 else Vector3(0, 0, 1)
		var vehicle := CharacterBody3D.new() as CharacterBody3D
		vehicle.set_script(load("res://scripts/traffic_vehicle.gd"))
		var traffic := vehicle as TrafficVehicle
		traffic.speed_kmh = 38.0 + float(i % 4) * 9.0
		traffic.travel_direction = direction
		traffic.lane_center_x = lane_x
		vehicle.name = "TrafficVehicle_%02d" % i
		vehicle.position = Vector3(lane_x, 0.65, -45.0 - float(i) * 68.0)
		add_child(vehicle)
		var body := MeshInstance3D.new()
		var body_mesh := BoxMesh.new()
		body_mesh.size = Vector3(1.8, 1.25, 3.6)
		body.mesh = body_mesh
		body.material_override = _mat(Color(0.18 + float(i) * 0.09, 0.28, 0.62 - float(i) * 0.07))
		vehicle.add_child(body)
		var hitbox := CollisionShape3D.new()
		var hitbox_shape := BoxShape3D.new()
		hitbox_shape.size = body_mesh.size
		hitbox.shape = hitbox_shape
		vehicle.add_child(hitbox)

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
	title.add_theme_font_size_override("font_size", 15)
	column.add_child(title)
	speed_label = Label.new()
	speed_label.add_theme_font_size_override("font_size", 23)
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

func _build_mobile_controls() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_PASS
	layer.add_child(root)
	_make_hold(root, "◀", Vector2(22, -100), Vector2(72, 70), "steer_left", false)
	_make_hold(root, "▶", Vector2(104, -100), Vector2(72, 70), "steer_right", false)
	_make_hold(root, "BRAKE / R", Vector2(-190, -100), Vector2(82, 70), "brake", true)
	_make_hold(root, "GAS", Vector2(-100, -100), Vector2(82, 70), "accelerate", true)
	_make_hold(root, "HANDBRAKE", Vector2(-190, -178), Vector2(82, 58), "handbrake", true)
	_make_action_button(root, "LEFT IND", Vector2(22, -178), Vector2(82, 58), func(): truck.toggle_left_indicator())
	_make_action_button(root, "RIGHT IND", Vector2(112, -178), Vector2(82, 58), func(): truck.toggle_right_indicator())
	var horn := Button.new()
	horn.text = "HORN"
	horn.custom_minimum_size = Vector2(82, 58)
	horn.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	horn.position = Vector2(-100, -178)
	horn.button_down.connect(func(): status_label.text = "HORN: ON")
	horn.button_up.connect(func(): status_label.text = "DRIVING")
	root.add_child(horn)

func _make_hold(root: Control, caption: String, offset: Vector2, button_size: Vector2, action: String, right_side: bool) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = button_size
	button.size = button_size
	button.add_theme_font_size_override("font_size", 14)
	button.modulate = Color(1, 1, 1, 0.86)
	button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT if right_side else Control.PRESET_BOTTOM_LEFT)
	button.position = offset
	button.button_down.connect(func(): Input.action_press(action))
	button.button_up.connect(func(): Input.action_release(action))
	root.add_child(button)

func _on_job_button_pressed() -> void:
	if Career.active_trip.is_empty() and not Career.available_jobs.is_empty():
		Career.accept_job(str(Career.available_jobs[0].get("id","")))
		Career.save_career()

func _make_action_button(root: Control, caption: String, offset: Vector2, button_size: Vector2, callback: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = button_size
	button.size = button_size
	button.add_theme_font_size_override("font_size", 11)
	button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	button.position = offset
	button.pressed.connect(callback)
	root.add_child(button)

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

func _mat(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.78
	return material

func _process(_delta: float) -> void:
	if is_instance_valid(truck):
		speed_label.text = "%03d km/h" % int(absf(truck.current_speed_kmh))
		status_label.text = "GEAR: %d | %s" % [truck.current_gear, "NIGHT" if night_mode else "DAY"]
		rpm_label.text = "ENGINE: %04d RPM" % int(truck.engine_rpm)
		fuel_label.text = "FUEL: %03d L | LOAD: %.1f T" % [int(truck.fuel_litres), trailer.cargo_mass_kg / 1000.0]
		var moved := truck.global_position.distance_to(last_position)
		if moved < 5.0:
			distance_since_save += moved
			Career.add_trip_distance(moved / 1000.0)
			GameSave.total_distance_km += moved / 1000.0
		last_position = truck.global_position
		trip_label.text = "CAREER DISTANCE: %.2f km" % Career.lifetime_distance_km
		career_label.text = "CASH: ₹%d | TRIPS: %d" % [Career.balance, Career.completed_trips]
		if Career.active_trip.is_empty():
			var next_job: Dictionary = Career.available_jobs[0] if not Career.available_jobs.is_empty() else {}
			job_label.text = "AVAILABLE: %s → %s\n%s | %.0f km | ₹%d" % [next_job.get("from","-"), next_job.get("to","-"), next_job.get("cargo",""), next_job.get("distance",0.0), next_job.get("payout",0)] if not next_job.is_empty() else "NO CONTRACTS"
			job_button.text = "ACCEPT DELIVERY"
			job_button.disabled = next_job.is_empty()
		else:
			job_label.text = "%s → %s\n%.1f / %.0f km" % [Career.active_trip.get("from",""), Career.active_trip.get("to",""), Career.active_trip.get("progress_km",0.0), Career.active_trip.get("distance",0.0)]
			job_button.text = "DELIVERY IN PROGRESS"
			job_button.disabled = true
			if float(Career.active_trip.progress_km) >= float(Career.active_trip.distance):
				Career.complete_trip()
		if distance_since_save >= 500.0:
			GameSave.fuel_litres = truck.fuel_litres
			GameSave.save_game()
			Career.save_career()
			distance_since_save = 0.0
	if Input.is_action_just_pressed("toggle_lights"):
		_toggle_day_night()
	if Input.is_action_just_pressed("toggle_camera"):
		cabin_camera = not cabin_camera
		camera.position = Vector3(0, 2.1, -0.35) if cabin_camera else Vector3(0, 5.2, 10.5)
		camera.rotation_degrees = Vector3(-2, 0, 0) if cabin_camera else Vector3(-19, 0, 0)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if is_instance_valid(truck):
			GameSave.fuel_litres = truck.fuel_litres
		GameSave.save_game()
		Career.save_career()

func _toggle_day_night() -> void:
	night_mode = not night_mode
	sun.light_energy = 0.18 if night_mode else 1.1
	sun.rotation_degrees.x = -12 if night_mode else -42
	world_environment.environment.ambient_light_energy = 0.22 if night_mode else 0.7
