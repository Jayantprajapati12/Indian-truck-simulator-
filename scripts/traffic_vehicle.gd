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
var braking_for_traffic := false
var _base_lane_x := 0.0
var _avoidance_offset := 0.0
var wheel_visuals: Array[MeshInstance3D] = []
var brake_lamps: Array[MeshInstance3D] = []

func _ready() -> void:
	travel_direction = travel_direction.normalized()
	current_speed_mps = speed_kmh / 3.6
	_base_lane_x = lane_center_x
	for child in find_children("TrafficWheel", "MeshInstance3D", true, false):
		wheel_visuals.append(child as MeshInstance3D)
	for child in find_children("TrafficBrakeLamp", "MeshInstance3D", true, false):
		brake_lamps.append(child as MeshInstance3D)
	add_to_group("traffic")

func _physics_process(delta: float) -> void:
	var desired_speed := maxf(0.0, speed_kmh / 3.6)
	braking_for_traffic = false
	var space := get_world_3d().direct_space_state
	var origin := global_position + Vector3.UP * 0.65
	var forward := travel_direction.normalized()
	var query := PhysicsRayQueryParameters3D.create(origin, origin + forward * detection_distance_m)
	query.exclude = [get_rid()]
	query.collision_mask = 1
	var hit := space.intersect_ray(query)
	if not hit.is_empty():
		var gap := origin.distance_to(hit.position)
		var obstacle := hit.get("collider") as Node
		if is_instance_valid(obstacle):
			var stopping_gap := maxf(0.0, gap - safe_following_gap_m)
			var safe_speed := sqrt(2.0 * braking_mps2 * stopping_gap)
			desired_speed = minf(desired_speed, safe_speed)
			braking_for_traffic = true
			if obstacle.is_in_group("traffic"):
				# Follow slower traffic while moving toward the outer shoulder, never into the opposing lane.
				desired_speed = minf(desired_speed, maxf(0.0, (gap - safe_following_gap_m) * 0.55))
				if gap < detection_distance_m * 0.72:
					_avoidance_offset = signf(_base_lane_x) * 1.15

	# Obey the nearest signal that controls this vehicle's direction and lane.
	for signal_node in get_tree().get_nodes_in_group("traffic_signals"):
		if not is_instance_valid(signal_node) or not (signal_node is Node3D):
			continue
		var signal_direction: Vector3 = signal_node.get("controlled_direction")
		if signal_direction.length_squared() < 0.5 or forward.dot(signal_direction.normalized()) < 0.85:
			continue
		var to_signal: Vector3 = signal_node.global_position - global_position
		var signal_distance := to_signal.dot(forward)
		if signal_distance <= 0.0 or signal_distance > detection_distance_m:
			continue
		if absf(to_signal.x) > 8.0:
			continue
		var signal_state := str(signal_node.get("state"))
		if signal_state == "RED" or signal_state == "AMBER":
			var stopping_gap := maxf(0.0, signal_distance - 5.5)
			var signal_safe_speed := sqrt(2.0 * braking_mps2 * stopping_gap)
			desired_speed = minf(desired_speed, signal_safe_speed)
			braking_for_traffic = true

	var rate := braking_mps2 if braking_for_traffic else acceleration_mps2
	current_speed_mps = move_toward(current_speed_mps, desired_speed, rate * delta)
	velocity = forward * current_speed_mps
	move_and_slide()
	var wheel_rotation := current_speed_mps / 0.34 * delta
	for wheel in wheel_visuals:
		wheel.rotate_object_local(Vector3.UP, wheel_rotation)
	for lamp in brake_lamps:
		var lamp_material := lamp.material_override as StandardMaterial3D
		if lamp_material != null:
			lamp_material.emission = Color(0.85, 0.025, 0.008) if braking_for_traffic else Color(0.12, 0.005, 0.002)
			lamp_material.emission_energy_multiplier = 1.8 if braking_for_traffic else 0.25

	# Return smoothly to the authored lane centre after avoiding a collision.
	var target_x := _base_lane_x + _avoidance_offset
	global_position.x = move_toward(global_position.x, target_x, lane_return_rate * delta)
	_avoidance_offset = move_toward(_avoidance_offset, 0.0, lane_return_rate * delta)
