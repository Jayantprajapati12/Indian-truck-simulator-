extends VehicleBody3D
class_name TruckController

@export_group("Engine and transmission")
@export var peak_torque_nm := 1250.0
@export var idle_rpm := 650.0
@export var redline_rpm := 2300.0
@export var upshift_rpm := 1950.0
@export var downshift_rpm := 950.0
@export var gear_ratios: Array[float] = [3.8, 2.45, 1.62, 1.18, 0.88, 0.68]
@export var final_drive_ratio := 4.1
@export var drivetrain_efficiency := 0.86
@export var wheel_radius_m := 0.48
@export var max_forward_speed_kmh := 105.0
@export var max_reverse_speed_kmh := 16.0
@export_group("Road handling")
@export var road_friction_slip := 2.8
@export var surface_response := 4.0
@export_group("Brakes and steering")
@export var service_brake_power := 210.0
@export var reverse_torque_nm := 650.0
@export var max_steering_angle := 0.42
@export var steering_response := 2.8
@export_group("Mass and condition")
@export var base_mass_kg := 7200.0
@export var cargo_mass_kg := 0.0
@export var fuel_litres := 280.0
@export var tank_capacity_litres := 280.0

var current_speed_kmh := 0.0
var engine_rpm := 650.0
var current_gear := 1
var fuel_used_litres := 0.0
var engine_wear := 0.0
var brake_wear := 0.0
var tyre_wear := 0.0
var tyre_quality_multiplier := 1.0
var oil_condition := 100.0
var transmission_condition := 100.0
var suspension_condition := 100.0
var odometer_km := 0.0
var indicator_left := false
var indicator_right := false
var engine_running := true
var controls_enabled := true
var reverse_selected := false
var manual_transmission := false
var road_surface_name := "Asphalt"
var target_friction_slip := 2.8
var target_suspension_scale := 1.0
var weather_friction_multiplier := 1.0
var _wheel_nodes: Array[VehicleWheel3D] = []
var _extra_axles: Array[VehicleWheel3D] = []
var engine_power_kw := 210.0

func _ready() -> void:
	add_to_group("player_truck")
	mass = base_mass_kg + cargo_mass_kg
	for wheel_path in ["FrontLeftWheel", "FrontRightWheel", "RearLeftWheel", "RearRightWheel"]:
		var wheel := get_node_or_null(NodePath(wheel_path)) as VehicleWheel3D
		if wheel != null:
			_wheel_nodes.append(wheel)
			wheel.wheel_friction_slip = road_friction_slip

func _physics_process(delta: float) -> void:
	_update_surface_response(delta)
	var throttle := Input.get_action_strength("accelerate") if controls_enabled else 0.0
	var brake_input := Input.get_action_strength("brake") if controls_enabled else 0.0
	var steering_input := Input.get_axis("steer_left", "steer_right") if controls_enabled else 0.0
	steering = move_toward(steering, steering_input * max_steering_angle, steering_response * delta)

	var signed_speed := linear_velocity.dot(-global_transform.basis.z)
	current_speed_kmh = signed_speed * 3.6
	if not manual_transmission:
		_update_transmission(absf(signed_speed))
	else:
		_update_manual_rpm(absf(signed_speed))
	engine_force = 0.0
	brake = 0.0

	if brake_input > 0.0:
		brake = service_brake_power * (1.0 - brake_wear * 0.004) * brake_input
		if absf(current_speed_kmh) > 5.0:
			brake_wear = minf(100.0, brake_wear + delta * 0.002 * brake_input)
	elif engine_running and fuel_litres > 0.0 and throttle > 0.0:
		var desired_sign := -1.0 if reverse_selected else 1.0
		if signed_speed * desired_sign < -0.6:
			brake = service_brake_power * 0.8 * throttle
		elif absf(signed_speed) < (max_reverse_speed_kmh if reverse_selected else max_forward_speed_kmh) / 3.6:
			var torque := reverse_torque_nm if reverse_selected else _torque_at_rpm(engine_rpm)
			var angular_speed := maxf(engine_rpm * TAU / 60.0, 1.0)
			if not reverse_selected:
				torque = minf(torque, engine_power_kw * 1000.0 / angular_speed)
			var ratio := gear_ratios[current_gear - 1] if not reverse_selected else 1.0
			var transmission_factor := 0.65 + transmission_condition * 0.0035
			var wheel_force := torque * ratio * final_drive_ratio * drivetrain_efficiency * transmission_factor / wheel_radius_m
			engine_force = wheel_force * throttle * desired_sign

	if controls_enabled and Input.is_action_pressed("handbrake"):
		brake = maxf(brake, service_brake_power * 1.8)
		if absf(current_speed_kmh) > 5.0:
			brake_wear = minf(100.0, brake_wear + delta * 0.003)

	if throttle > 0.75 and engine_rpm > upshift_rpm:
		engine_wear = minf(100.0, engine_wear + delta * 0.0008)
	if throttle > 0.0 and fuel_litres > 0.0:
		var load_factor := 1.0 + cargo_mass_kg / maxf(base_mass_kg, 1.0)
		var maintenance_penalty := 1.0 + engine_wear * 0.006 + (100.0 - oil_condition) * 0.004 + tyre_wear * 0.004
		var litres_per_second := 0.00042 * throttle * load_factor * (0.7 + engine_rpm / redline_rpm) * maintenance_penalty
		var consumed := litres_per_second * delta
		fuel_litres = maxf(0.0, fuel_litres - consumed)
		fuel_used_litres += consumed
		if fuel_litres <= 0.0:
			engine_running = false

func _update_manual_rpm(speed_mps: float) -> void:
	var wheel_rps := speed_mps / (TAU * wheel_radius_m)
	var ratio := gear_ratios[clampi(current_gear - 1, 0, gear_ratios.size() - 1)] * final_drive_ratio
	engine_rpm = clampf(maxf(idle_rpm, wheel_rps * 60.0 * ratio), idle_rpm, redline_rpm)

func shift_up() -> void:
	if manual_transmission:
		current_gear = mini(current_gear + 1, gear_ratios.size())

func shift_down() -> void:
	if manual_transmission:
		current_gear = maxi(current_gear - 1, 1)

func toggle_direction() -> void:
	if absf(current_speed_kmh) < 2.0:
		reverse_selected = not reverse_selected

func toggle_transmission_mode() -> void:
	manual_transmission = not manual_transmission
	current_gear = 1

func _update_transmission(speed_mps: float) -> void:
	var wheel_rps := speed_mps / (TAU * wheel_radius_m)
	var ratio := gear_ratios[current_gear - 1] * final_drive_ratio
	engine_rpm = maxf(idle_rpm, wheel_rps * 60.0 * ratio)
	if current_gear < gear_ratios.size() and engine_rpm > upshift_rpm:
		current_gear += 1
	elif current_gear > 1 and engine_rpm < downshift_rpm:
		current_gear -= 1
	ratio = gear_ratios[current_gear - 1] * final_drive_ratio
	engine_rpm = clampf(maxf(idle_rpm, wheel_rps * 60.0 * ratio), idle_rpm, redline_rpm)

func _torque_at_rpm(rpm: float) -> float:
	var normalized := clampf((rpm - idle_rpm) / maxf(redline_rpm - idle_rpm, 1.0), 0.0, 1.0)
	var curve := 0.72 + 0.28 * sin(normalized * PI)
	return peak_torque_nm * curve * (1.0 - engine_wear * 0.003) * (0.75 + oil_condition * 0.0025)

func set_cargo_mass(value_kg: float) -> void:
	cargo_mass_kg = clampf(value_kg, 0.0, 40000.0)
	mass = base_mass_kg + cargo_mass_kg
	center_of_mass = Vector3(0.0, -0.18 if cargo_mass_kg > 0.0 else 0.0, 0.0)

func refuel(litres: float) -> float:
	var added := minf(maxf(litres, 0.0), tank_capacity_litres - fuel_litres)
	fuel_litres += added
	if fuel_litres > 0.0:
		engine_running = true
	return added

func toggle_left_indicator() -> void:
	indicator_left = not indicator_left
	if indicator_left:
		indicator_right = false

func toggle_right_indicator() -> void:
	indicator_right = not indicator_right
	if indicator_right:
		indicator_left = false

func set_road_surface(surface_name: String, friction: float, suspension_scale: float) -> void:
	road_surface_name = surface_name
	target_friction_slip = clampf(friction, 0.8, 3.5)
	target_suspension_scale = clampf(suspension_scale, 0.65, 1.15)

func set_weather_condition(wetness: float) -> void:
	weather_friction_multiplier = clampf(1.0 - wetness * 0.22, 0.72, 1.0)

func _update_surface_response(delta: float) -> void:
	var blend := clampf(surface_response * delta, 0.0, 1.0)
	var effective_friction := target_friction_slip * weather_friction_multiplier * tyre_quality_multiplier * (1.0 - tyre_wear * 0.003)
	road_friction_slip = lerpf(road_friction_slip, effective_friction, blend)
	for i in range(_wheel_nodes.size()):
		var wheel := _wheel_nodes[i]
		wheel.wheel_friction_slip = road_friction_slip
		var base_stiffness := 28.0 if i < 2 else 32.0
		wheel.suspension_stiffness = base_stiffness * target_suspension_scale * (0.65 + suspension_condition * 0.0035)

func apply_truck_profile(profile: Dictionary) -> void:
	peak_torque_nm = float(profile.get("torque_nm", peak_torque_nm))
	engine_power_kw = float(profile.get("power_kw", engine_power_kw))
	max_forward_speed_kmh = clampf(float(profile.get("max_speed_kmh", max_forward_speed_kmh)), 120.0, 220.0)
	_apply_truck_visual_profile(profile)

func _apply_truck_visual_profile(profile: Dictionary) -> void:
	var axle_count := clampi(int(profile.get("axles", 2)), 2, 4)
	var extra_count := axle_count - 2
	var chassis := get_node_or_null("Chassis") as MeshInstance3D
	var collision := get_node_or_null("BodyCollision") as CollisionShape3D
	var chassis_length := 4.5 + float(extra_count) * 1.15
	if chassis != null:
		var chassis_mesh := BoxMesh.new()
		chassis_mesh.size = Vector3(2.15, 0.65, chassis_length)
		chassis.mesh = chassis_mesh
	if collision != null:
		var body_shape := BoxShape3D.new()
		body_shape.size = Vector3(2.1, 1.15, chassis_length + 0.3)
		collision.shape = body_shape
	for wheel in _extra_axles:
		_wheel_nodes.erase(wheel)
		if is_instance_valid(wheel):
			wheel.queue_free()
	_extra_axles.clear()
	var wheel_visual_source := get_node_or_null("RearLeftWheel/WheelVisual") as MeshInstance3D
	for axle_index in range(extra_count):
		var z_position := 2.65 + float(axle_index) * 1.05
		for side in [-1.0, 1.0]:
			var wheel := VehicleWheel3D.new()
			wheel.name = "ExtraAxle%d_%s" % [axle_index + 1, "Left" if side < 0.0 else "Right"]
			wheel.position = Vector3(side * 1.02, 0.48, z_position)
			wheel.use_as_traction = true
			wheel.wheel_radius = 0.48
			wheel.wheel_rest_length = 0.28
			wheel.suspension_travel = 0.22
			wheel.suspension_stiffness = 32.0
			wheel.damping_compression = 0.7
			wheel.damping_relaxation = 0.85
			wheel.wheel_friction_slip = road_friction_slip
			add_child(wheel)
			if wheel_visual_source != null:
				var visual := MeshInstance3D.new()
				visual.name = "WheelVisual"
				visual.mesh = wheel_visual_source.mesh
				visual.rotation = wheel_visual_source.rotation
				wheel.add_child(visual)
			_extra_axles.append(wheel)
			_wheel_nodes.append(wheel)
	var hue := float(absi(str(profile.get("name", "Truck")).hash()) % 1000) / 1000.0
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color.from_hsv(hue, 0.58, 0.78)
	paint.roughness = 0.58
	var cabin := get_node_or_null("Cabin") as MeshInstance3D
	if cabin != null:
		cabin.material_override = paint
	var chassis_paint := StandardMaterial3D.new()
	chassis_paint.albedo_color = Color.from_hsv(hue, 0.42, 0.30)
	chassis_paint.roughness = 0.82
	if chassis != null:
		chassis.material_override = chassis_paint

func apply_distance_wear(distance_m: float) -> void:
	if distance_m <= 0.0:
		return
	odometer_km += distance_m / 1000.0
	tyre_wear = minf(100.0, tyre_wear + distance_m * 0.000012)
	oil_condition = maxf(0.0, oil_condition - distance_m * 0.00001)
	engine_wear = minf(100.0, engine_wear + distance_m * 0.0000015)
	transmission_condition = maxf(0.0, transmission_condition - distance_m * 0.000002)
	suspension_condition = maxf(0.0, suspension_condition - distance_m * 0.000001)

func replace_tires() -> void:
	tyre_wear = 0.0
	if tyre_quality_multiplier < 1.0:
		tyre_quality_multiplier = 1.0

func fit_premium_tires() -> void:
	tyre_wear = 0.0
	tyre_quality_multiplier = 1.12

func change_engine_oil() -> void:
	oil_condition = 100.0
	engine_wear = maxf(0.0, engine_wear - 2.0)

func service_brakes() -> void:
	brake_wear = 0.0

func service_transmission() -> void:
	transmission_condition = 100.0

func service_suspension() -> void:
	suspension_condition = 100.0

func get_estimated_average_km_per_litre() -> float:
	var maintenance_penalty := 1.0 + engine_wear * 0.006 + (100.0 - oil_condition) * 0.004 + tyre_wear * 0.004
	var load_penalty := 1.0 + cargo_mass_kg / maxf(base_mass_kg, 1.0) * 0.22
	return 3.6 / maxf(maintenance_penalty * load_penalty, 0.1)

func get_maintenance_report() -> String:
	return "Tyres %.0f%% worn | Oil %.0f%% used | Brakes %.0f%% worn | Engine %.0f%% worn | Gearbox %.0f%% | Suspension %.0f%% | %.0f km" % [tyre_wear, 100.0 - oil_condition, brake_wear, engine_wear, transmission_condition, suspension_condition, odometer_km]
