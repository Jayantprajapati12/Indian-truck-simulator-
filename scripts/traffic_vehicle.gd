extends CharacterBody3D
class_name TrafficVehicle

@export var speed_kmh := 52.0
@export var travel_direction := Vector3(0, 0, -1)
@export var lane_center_x := 2.4
@export var acceleration_mps2 := 1.8
@export var braking_mps2 := 5.5
@export var detection_distance_m := 22.0

var current_speed_mps := 0.0
var braking_for_traffic := false

func _ready() -> void:
	travel_direction = travel_direction.normalized()
	current_speed_mps = speed_kmh / 3.6
	add_to_group("traffic")

func _physics_process(delta: float) -> void:
	var desired_speed := speed_kmh / 3.6
	braking_for_traffic = false
	var space := get_world_3d().direct_space_state
	var origin := global_position + Vector3.UP * 0.55
	var query := PhysicsRayQueryParameters3D.create(origin, origin + travel_direction * detection_distance_m)
	query.exclude = [get_rid()]
	query.collision_mask = 1
	var hit := space.intersect_ray(query)
	if not hit.is_empty():
		var obstacle := hit.get("collider") as Node
		if is_instance_valid(obstacle) and (obstacle.is_in_group("traffic") or obstacle.is_in_group("player_truck")):
			var gap := origin.distance_to(hit.position)
			if gap < 15.0:
				desired_speed = minf(desired_speed, maxf(0.0, (gap - 4.0) * 0.65))
				braking_for_traffic = true
	var rate := braking_mps2 if braking_for_traffic else acceleration_mps2
	current_speed_mps = move_toward(current_speed_mps, desired_speed, rate * delta)
	velocity = travel_direction * current_speed_mps
	move_and_slide()
	global_position.x = move_toward(global_position.x, lane_center_x, 1.4 * delta)
