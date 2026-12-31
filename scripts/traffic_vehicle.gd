extends CharacterBody3D
class_name TrafficVehicle

@export var speed_kmh := 52.0
@export var travel_direction := Vector3(0, 0, -1)
@export var lane_center_x := 2.4
@export var acceleration_mps2 := 1.8
@export var braking_mps2 := 6.5
@export var detection_distance_m := 30.0
@export var safe_following_gap_m := 7.0
@export var lane_return_rate := 1.4

var current_speed_mps := 0.0
var weather_speed_factor := 1.0
var wet_road_speed_factor := 1.0
var braking_for_traffic := false
var _base_lane_x := 0.0
var _avoidance_offset := 0.0
var wheel_visuals: Array[MeshInstance3D] = []
var brake_lamps: Array[MeshInstance3D] = []
var indicator_materials: Array[StandardMaterial3D] = []
var traffic_headlights: Array[SpotLight3D] = []
var traffic_rear_lamps: Array[StandardMaterial3D] = []
var indicator_elapsed := 0.0
var indicator_lit := false
var _lane_change_cooldown := 0.0
var _last_obstacle_side := 0.0
var _horn_yield_requested := false
var _horn_yield_timer := 0.0

func _ready() -> void:
	travel_direction = sanitize_travel_direction(travel_direction)
	speed_kmh = sanitize_traffic_value(speed_kmh, 52.0, 0.0, 140.0)
	acceleration_mps2 = sanitize_traffic_value(acceleration_mps2, 1.8, 0.1, 8.0)
	braking_mps2 = sanitize_traffic_value(braking_mps2, 6.5, 0.1, 12.0)
	detection_distance_m = sanitize_traffic_value(detection_distance_m, 30.0, 5.0, 100.0)
	safe_following_gap_m = sanitize_traffic_value(safe_following_gap_m, 7.0, 2.0, 30.0)
	lane_return_rate = sanitize_traffic_value(lane_return_rate, 1.4, 0.1, 5.0)
	lane_center_x = sanitize_traffic_value(lane_center_x, 2.4, -12.0, 12.0)
	current_speed_mps = speed_kmh / 3.6
	_base_lane_x = lane_center_x
	for child in find_children("TrafficWheel", "MeshInstance3D", true, false):
		wheel_visuals.append(child as MeshInstance3D)
	for child in find_children("TrafficBrakeLamp", "MeshInstance3D", true, false):
		brake_lamps.append(child as MeshInstance3D)
	add_to_group("traffic")
	_build_traffic_indicators()
	_build_traffic_lighting()

func request_yield_to_player_horn(player_position: Vector3) -> void:
	var to_player := player_position - global_position
	var behind_distance := -to_player.dot(travel_direction)
	var lateral_axis := get_lateral_axis(travel_direction)
	var lateral_distance := absf(to_player.dot(lateral_axis))
	if behind_distance >= 0.0 and behind_distance <= 38.0 and lateral_distance <= 5.5:
		_horn_yield_requested = true
		_horn_yield_timer = 3.5

func reset_traffic_lane(new_lane_x: float) -> void:
	var safe_lane := sanitize_traffic_value(new_lane_x, 2.4, -12.0, 12.0)
	lane_center_x = safe_lane
	_base_lane_x = safe_lane
	_avoidance_offset = 0.0
	_lane_change_cooldown = 0.0
	_horn_yield_requested = false
	_horn_yield_timer = 0.0
	var lateral_axis := get_lateral_axis(travel_direction)
	var current_lane := global_position.dot(lateral_axis)
	global_position += lateral_axis * (safe_lane - current_lane)

func _build_traffic_indicators() -> void:
	var forward := sanitize_travel_direction(travel_direction)
	var lateral := get_lateral_axis(forward)
	var facing_y := atan2(-forward.x, -forward.z)
	for side in [-1.0, 1.0]:
		for end_sign in [-1.0, 1.0]:
			var lamp := MeshInstance3D.new()
			lamp.name = "TrafficIndicator_%s_%s" % ["Left" if side < 0.0 else "Right", "Front" if end_sign > 0.0 else "Rear"]
			var mesh := BoxMesh.new()
			mesh.size = Vector3(0.20, 0.11, 0.055)
			lamp.mesh = mesh
			lamp.rotation.y = facing_y
			lamp.position = lateral * side * 0.91 + Vector3.UP * 0.78 + forward * end_sign * 2.0
			var material := StandardMaterial3D.new()
			material.albedo_color = Color(0.95, 0.25, 0.015)
			material.emission_enabled = true
			material.emission = Color(1.0, 0.22, 0.015)
			material.emission_energy_multiplier = 0.0
			lamp.material_override = material
			add_child(lamp)
			indicator_materials.append(material)

func _build_traffic_lighting() -> void:
	var forward := sanitize_travel_direction(travel_direction)
	var lateral := get_lateral_axis(forward)
	var facing_y := atan2(-forward.x, -forward.z)
	for side in [-1.0, 1.0]:
		var front := SpotLight3D.new()
		front.name = "TrafficHeadlight"
		front.position = lateral * side * 0.58 + Vector3.UP * 0.92 + forward * 1.9
		front.rotation.y = facing_y
		front.light_color = Color(1.0, 0.91, 0.72)
		front.light_energy = 2.0
		front.spot_range = 25.0
		front.spot_angle = 32.0
		front.shadow_enabled = false
		front.add_to_group("night_lights")
		front.visible = false
		add_child(front)
		traffic_headlights.append(front)
		var front_lens := MeshInstance3D.new()
		front_lens.name = "TrafficHeadlightLens"
		var front_mesh := BoxMesh.new()
		front_mesh.size = Vector3(0.28, 0.16, 0.05)
		front_lens.mesh = front_mesh
		front_lens.rotation.y = facing_y
		front_lens.position = front.position + forward * 0.08
		var front_material := StandardMaterial3D.new()
		front_material.albedo_color = Color(0.82, 0.88, 0.92)
		front_material.emission_enabled = true
		front_material.emission = Color(0.82, 0.90, 1.0)
		front_material.emission_energy_multiplier = 0.8
		front_lens.material_override = front_material
		front_lens.add_to_group("night_lights")
		front_lens.visible = false
		add_child(front_lens)
		var rear := MeshInstance3D.new()
		rear.name = "TrafficRearLamp"
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.22, 0.13, 0.05)
		rear.mesh = mesh
		rear.rotation.y = facing_y
		rear.position = lateral * side * 0.62 + Vector3.UP * 0.78 - forward * 1.9
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.18, 0.015, 0.01)
		material.emission_enabled = true
		material.emission = Color(1.0, 0.025, 0.008)
		material.emission_energy_multiplier = 0.2
		rear.material_override = material
		add_child(rear)
		traffic_rear_lamps.append(material)

static func calculate_desired_speed_mps(base_speed_kmh: float, visibility_factor: float, wet_road_factor: float) -> float:
	var safe_speed := sanitize_traffic_value(base_speed_kmh, 52.0, 0.0, 140.0)
	var safe_visibility := sanitize_traffic_value(visibility_factor, 1.0, 0.50, 1.0)
	var safe_wet_road := sanitize_traffic_value(wet_road_factor, 1.0, 0.50, 1.0)
	return safe_speed / 3.6 * clampf(safe_visibility * safe_wet_road, 0.25, 1.0)

static func sanitize_physics_delta(delta: float) -> float:
	if not is_finite(delta) or delta <= 0.0:
		return 0.0
	return minf(delta, 0.1)

func _physics_process(delta: float) -> void:
	var step_delta := sanitize_physics_delta(delta)
	if step_delta <= 0.0:
		return
	var desired_speed := calculate_desired_speed_mps(speed_kmh, weather_speed_factor, wet_road_speed_factor)
	_horn_yield_timer = maxf(0.0, _horn_yield_timer - step_delta)
	if _horn_yield_timer <= 0.0:
		_horn_yield_requested = false
	_lane_change_cooldown = maxf(0.0, _lane_change_cooldown - step_delta)
	braking_for_traffic = false
	var space := get_world_3d().direct_space_state
	var origin := global_position + Vector3.UP * 0.65
	var forward := sanitize_travel_direction(travel_direction)
	var query := PhysicsRayQueryParameters3D.create(origin, origin + forward * detection_distance_m)
	query.exclude = [get_rid()]
	query.collision_mask = 1
	var hit := space.intersect_ray(query)
	if not hit.is_empty():
		var gap := origin.distance_to(hit.position)
		var obstacle := hit.get("collider") as Node
		if is_instance_valid(obstacle):
			var dynamic_gap := calculate_following_gap(current_speed_mps)
			if obstacle.is_in_group("player_truck"):
				# The player truck receives the largest safety envelope. Traffic
				# brakes first and only uses the outer shoulder after two clear rays.
				desired_speed = minf(desired_speed, calculate_obstacle_safe_speed(gap, braking_mps2, dynamic_gap, 4.0, 12.0))
				braking_for_traffic = true
				if gap < detection_distance_m * 0.78 and _lane_change_cooldown <= 0.0 and absf(_avoidance_offset) < 0.12 and get_safe_shoulder_sign(_base_lane_x) != 0.0:
					var shoulder_sign := get_safe_shoulder_sign(_base_lane_x)
					var side_origin := global_position + get_lateral_axis(forward) * shoulder_sign * 1.35 + Vector3.UP * 0.8
					var lateral_query := PhysicsRayQueryParameters3D.create(origin, side_origin)
					lateral_query.exclude = [get_rid()]
					lateral_query.collision_mask = 1
					var lateral_hit := space.intersect_ray(lateral_query)
					var forward_query := PhysicsRayQueryParameters3D.create(side_origin, side_origin + forward * 18.0)
					forward_query.exclude = [get_rid()]
					forward_query.collision_mask = 1
					var forward_hit := space.intersect_ray(forward_query)
					var rear_query := PhysicsRayQueryParameters3D.create(side_origin, side_origin - forward * 9.0)
					rear_query.exclude = [get_rid()]
					rear_query.collision_mask = 1
					var rear_hit := space.intersect_ray(rear_query)
					if can_use_shoulder(lateral_hit.is_empty(), forward_hit.is_empty(), rear_hit.is_empty()):
						_avoidance_offset = shoulder_sign * 0.82
						_lane_change_cooldown = 4.0
			elif obstacle.is_in_group("traffic"):
				# Follow slower traffic and make only a shoulder-side clearance
				# manoeuvre. Do not enter the opposing lane without a road graph.
				var stopping_gap := maxf(0.0, gap - dynamic_gap)
				desired_speed = minf(desired_speed, sqrt(2.0 * braking_mps2 * stopping_gap))
				braking_for_traffic = true
				if gap < detection_distance_m * 0.72 and _lane_change_cooldown <= 0.0 and absf(_avoidance_offset) < 0.12 and get_safe_shoulder_sign(_base_lane_x) != 0.0:
					var side_sign := get_safe_shoulder_sign(_base_lane_x)
					var side_origin := global_position + get_lateral_axis(forward) * side_sign * 1.1 + Vector3.UP * 0.8
					var lateral_query := PhysicsRayQueryParameters3D.create(origin, side_origin)
					lateral_query.exclude = [get_rid()]
					lateral_query.collision_mask = 1
					var lateral_hit := space.intersect_ray(lateral_query)
					var side_query := PhysicsRayQueryParameters3D.create(side_origin, side_origin + forward * 12.0)
					side_query.exclude = [get_rid()]
					side_query.collision_mask = 1
					var side_hit := space.intersect_ray(side_query)
					var rear_query := PhysicsRayQueryParameters3D.create(side_origin, side_origin - forward * 9.0)
					rear_query.exclude = [get_rid()]
					rear_query.collision_mask = 1
					var rear_hit := space.intersect_ray(rear_query)
					if can_use_shoulder(lateral_hit.is_empty(), side_hit.is_empty(), rear_hit.is_empty()):
						_avoidance_offset = side_sign * 0.72
						_lane_change_cooldown = 2.8
			else:
				var stopping_gap := maxf(0.0, gap - dynamic_gap)
				desired_speed = minf(desired_speed, sqrt(2.0 * braking_mps2 * stopping_gap))
				braking_for_traffic = true

	# A short horn from a vehicle following behind requests a gradual shoulder yield.
	# The vehicle never jumps lanes: both the side strip and forward shoulder must be clear.
	if _horn_yield_requested and _lane_change_cooldown <= 0.0 and absf(_avoidance_offset) < 0.12 and get_safe_shoulder_sign(_base_lane_x) != 0.0:
		var shoulder_sign := get_safe_shoulder_sign(_base_lane_x)
		var side_origin := global_position + get_lateral_axis(forward) * shoulder_sign * 1.25 + Vector3.UP * 0.8
		var lateral_query := PhysicsRayQueryParameters3D.create(origin, side_origin)
		lateral_query.exclude = [get_rid()]
		lateral_query.collision_mask = 1
		var lateral_hit := space.intersect_ray(lateral_query)
		var forward_query := PhysicsRayQueryParameters3D.create(side_origin, side_origin + forward * 16.0)
		forward_query.exclude = [get_rid()]
		forward_query.collision_mask = 1
		var forward_hit := space.intersect_ray(forward_query)
		var rear_query := PhysicsRayQueryParameters3D.create(side_origin, side_origin - forward * 9.0)
		rear_query.exclude = [get_rid()]
		rear_query.collision_mask = 1
		var rear_hit := space.intersect_ray(rear_query)
		if can_use_shoulder(lateral_hit.is_empty(), forward_hit.is_empty(), rear_hit.is_empty()):
			_avoidance_offset = shoulder_sign * 0.82
			_lane_change_cooldown = 3.8
			_horn_yield_requested = false

	# Select only the nearest signal aligned with this lane. A farther red
	# signal must not override a nearer green signal at another junction.
	var nearest_signal: Node3D = null
	var nearest_signal_distance := INF
	for signal_node in get_tree().get_nodes_in_group("traffic_signals"):
		if not is_instance_valid(signal_node) or not (signal_node is Node3D):
			continue
		var signal_direction_value = signal_node.get("controlled_direction")
		if not (signal_direction_value is Vector3):
			continue
		var signal_direction: Vector3 = signal_direction_value
		if signal_direction.length_squared() < 0.5 or forward.dot(signal_direction.normalized()) < 0.85:
			continue
		var to_signal: Vector3 = signal_node.global_position - global_position
		if not is_signal_relevant_to_lane(global_position, signal_node.global_position, forward, detection_distance_m, 8.0):
			continue
		var signal_distance := to_signal.dot(forward)
		if signal_distance < nearest_signal_distance:
			nearest_signal_distance = signal_distance
			nearest_signal = signal_node
	if nearest_signal != null:
		var signal_state := str(nearest_signal.get("state"))
		if signal_state == "RED" or signal_state == "AMBER":
			# Hold before the stop line with a bounded braking envelope.
			var signal_safe_speed := calculate_signal_approach_speed(nearest_signal_distance, braking_mps2)
			desired_speed = minf(desired_speed, signal_safe_speed)
			braking_for_traffic = true

	var rate := braking_mps2 if braking_for_traffic else acceleration_mps2
	current_speed_mps = move_toward(current_speed_mps, desired_speed, rate * step_delta)
	# Apply lateral lane correction through CharacterBody velocity so collision
	# resolution remains active; never teleport the traffic body sideways.
	var target_lane := _base_lane_x + _avoidance_offset
	var lateral_axis := get_lateral_axis(forward)
	var current_lane := global_position.dot(lateral_axis)
	velocity = forward * current_speed_mps
	velocity += lateral_axis * calculate_lateral_velocity(current_lane, target_lane, lane_return_rate)
	move_and_slide()
	var wheel_rotation := current_speed_mps / 0.34 * step_delta
	for wheel in wheel_visuals:
		wheel.rotate_object_local(Vector3.RIGHT, wheel_rotation)
	for lamp in brake_lamps:
		var lamp_material := lamp.material_override as StandardMaterial3D
		if lamp_material != null:
			lamp_material.emission = Color(0.85, 0.025, 0.008) if braking_for_traffic else Color(0.12, 0.005, 0.002)
			lamp_material.emission_energy_multiplier = 1.8 if braking_for_traffic else 0.25
	for lamp_material in traffic_rear_lamps:
		lamp_material.emission_energy_multiplier = 2.0 if braking_for_traffic else 0.2

	# Flash the appropriate indicator while moving around a slower vehicle.
	indicator_elapsed += step_delta
	if indicator_elapsed >= 0.42:
		indicator_elapsed = 0.0
		indicator_lit = not indicator_lit
	var indicating_left := _avoidance_offset < -0.12
	var indicating_right := _avoidance_offset > 0.12
	for index in range(indicator_materials.size()):
		var active := indicating_left if index < 2 else indicating_right
		indicator_materials[index].emission_energy_multiplier = 2.0 if active and indicator_lit else 0.0

	# Ease the temporary offset back only after the obstacle is cleared.
	if not braking_for_traffic and _avoidance_offset != 0.0 and absf(global_position.dot(lateral_axis) - target_lane) < 0.18:
		_avoidance_offset = move_toward(_avoidance_offset, 0.0, lane_return_rate * step_delta * 0.55)
	elif _avoidance_offset != 0.0 and _lane_change_cooldown <= 0.0:
		_avoidance_offset = move_toward(_avoidance_offset, 0.0, lane_return_rate * step_delta)


static func get_lane_coordinate(world_position: Vector3, direction: Vector3) -> float:
	if not is_finite(world_position.x) or not is_finite(world_position.y) or not is_finite(world_position.z):
		return 0.0
	return world_position.dot(get_lateral_axis(direction))

static func get_lateral_axis(direction: Vector3) -> Vector3:
	var forward := sanitize_travel_direction(direction)
	return Vector3(-forward.z, 0.0, forward.x)

static func get_safe_shoulder_sign(base_lane_x: float, minimum_lane_offset: float = 0.1) -> float:
	if not is_finite(base_lane_x) or not is_finite(minimum_lane_offset):
		return 0.0
	var safe_threshold := clampf(absf(minimum_lane_offset), 0.01, 1.0)
	if absf(base_lane_x) <= safe_threshold:
		return 0.0
	return signf(base_lane_x)

static func can_use_shoulder(lateral_clear: bool, forward_clear: bool, rear_clear: bool) -> bool:
	return lateral_clear and forward_clear and rear_clear

static func create_collision_shape(body_size: Vector3, body_height: float) -> CollisionShape3D:
	var safe_size := Vector3(
		maxf(absf(body_size.x), 0.2),
		maxf(absf(body_size.y), 0.2),
		maxf(absf(body_size.z), 0.2)
	)
	var collision := CollisionShape3D.new()
	collision.name = "TrafficCollision"
	var shape := BoxShape3D.new()
	shape.size = safe_size * Vector3(0.94, 0.90, 0.94)
	collision.shape = shape
	collision.position = Vector3(0.0, body_height, 0.0)
	return collision

static func calculate_visibility_speed_factor(fog_density: float) -> float:
	var safe_fog := sanitize_traffic_value(fog_density, 0.0018, 0.0018, 0.010)
	var fog_progress := clampf((safe_fog - 0.0018) / 0.0082, 0.0, 1.0)
	return clampf(1.0 - fog_progress * 0.38, 0.62, 1.0)

func set_weather_fog_density(fog_density: float) -> void:
	weather_speed_factor = calculate_visibility_speed_factor(fog_density)

static func calculate_wet_road_speed_factor(wetness: float) -> float:
	var safe_wetness := sanitize_traffic_value(wetness, 0.0, 0.0, 1.0)
	return clampf(1.0 - safe_wetness * 0.18, 0.82, 1.0)

func set_weather_conditions(fog_density: float, wetness: float) -> void:
	weather_speed_factor = calculate_visibility_speed_factor(fog_density)
	wet_road_speed_factor = calculate_wet_road_speed_factor(wetness)

static func calculate_following_gap(speed_mps: float) -> float:
	var safe_speed := sanitize_traffic_value(speed_mps, 0.0, 0.0, 45.0)
	return clampf(maxf(7.0, safe_speed * 1.8), 7.0, 28.0)

static func calculate_obstacle_safe_speed(gap_m: float, braking_mps2: float, following_gap_m: float, extra_gap_m: float = 0.0, minimum_gap_m: float = 0.0) -> float:
	var safe_distance := sanitize_traffic_value(gap_m, 0.0, 0.0, 500.0)
	var safe_braking := sanitize_traffic_value(braking_mps2, 0.0, 0.0, 20.0)
	var safe_following := sanitize_traffic_value(following_gap_m, 0.0, 0.0, 60.0)
	var safe_extra := sanitize_traffic_value(extra_gap_m, 0.0, 0.0, 60.0)
	var safe_minimum := sanitize_traffic_value(minimum_gap_m, 0.0, 0.0, 60.0)
	var safe_gap := maxf(safe_minimum, safe_following + safe_extra)
	var stopping_distance := maxf(0.0, safe_distance - safe_gap)
	return sqrt(2.0 * safe_braking * stopping_distance)

static func calculate_lateral_velocity(current_x: float, target_x: float, response: float, maximum_speed: float = 2.8) -> float:
	if not is_finite(current_x) or not is_finite(target_x):
		return 0.0
	var safe_response := sanitize_traffic_value(response, 1.4, 0.1, 5.0)
	var safe_maximum := sanitize_traffic_value(maximum_speed, 2.8, 0.1, 6.0)
	return clampf((target_x - current_x) * safe_response, -safe_maximum, safe_maximum)

static func sanitize_travel_direction(direction: Vector3) -> Vector3:
	# Traffic follows the road plane. Vertical grade belongs to the road
	# surface/collision, not the lane heading or lateral coordinate system.
	if not is_finite(direction.x) or not is_finite(direction.y) or not is_finite(direction.z):
		return Vector3(0.0, 0.0, -1.0)
	var planar_direction := Vector3(direction.x, 0.0, direction.z)
	var length_squared := planar_direction.length_squared()
	if not is_finite(length_squared) or length_squared < 0.0001:
		return Vector3(0.0, 0.0, -1.0)
	return planar_direction / sqrt(length_squared)

static func sanitize_traffic_value(value: float, fallback: float, minimum: float, maximum: float) -> float:
	if not is_finite(value):
		return fallback
	return clampf(value, minimum, maximum)

static func should_recycle_traffic(relative_forward_distance: float) -> bool:
	if not is_finite(relative_forward_distance):
		return false
	return relative_forward_distance < -155.0 or relative_forward_distance > 920.0

static func is_signal_relevant_to_lane(vehicle_position: Vector3, signal_position: Vector3, direction: Vector3, max_forward_distance_m: float, max_lateral_distance_m: float) -> bool:
	if not is_finite(vehicle_position.x) or not is_finite(vehicle_position.y) or not is_finite(vehicle_position.z):
		return false
	if not is_finite(signal_position.x) or not is_finite(signal_position.y) or not is_finite(signal_position.z):
		return false
	var forward := sanitize_travel_direction(direction)
	var to_signal := signal_position - vehicle_position
	var forward_distance := to_signal.dot(forward)
	var lateral_axis := Vector3(-forward.z, 0.0, forward.x)
	var lateral_distance := absf(to_signal.dot(lateral_axis))
	var safe_forward := sanitize_traffic_value(max_forward_distance_m, 30.0, 0.0, 150.0)
	var safe_lateral := sanitize_traffic_value(max_lateral_distance_m, 8.0, 0.0, 30.0)
	return forward_distance > 0.0 and forward_distance <= safe_forward and lateral_distance <= safe_lateral

static func calculate_signal_approach_speed(signal_distance_m: float, braking_mps2: float, stop_line_offset_m: float = 5.5) -> float:
	var safe_distance := sanitize_traffic_value(signal_distance_m, 0.0, 0.0, 500.0)
	var safe_braking := sanitize_traffic_value(braking_mps2, 0.0, 0.0, 20.0)
	var safe_offset := sanitize_traffic_value(stop_line_offset_m, 5.5, 0.0, 30.0)
	var stopping_gap := safe_distance - safe_offset
	if stopping_gap <= 0.0:
		return 0.0
	return sqrt(2.0 * safe_braking * stopping_gap)
