extends CharacterBody3D
class_name TrafficVehicle

@export var speed_kmh := 52.0
@export var travel_direction := Vector3(0, 0, -1)
@export var lane_center_x := 2.4

func _ready() -> void:
	travel_direction = travel_direction.normalized()
	add_to_group("traffic")

func _physics_process(_delta: float) -> void:
	velocity = travel_direction * (speed_kmh / 3.6)
	move_and_slide()
	if absf(global_position.x - lane_center_x) > 0.35:
		global_position.x = move_toward(global_position.x, lane_center_x, 0.025)
