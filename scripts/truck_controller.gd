extends VehicleBody3D
class_name TruckController

@export var engine_power := 11500.0
@export var service_brake_power := 180.0
@export var reverse_power := 4200.0
@export var max_steering_angle := 0.42
@export var steering_response := 2.8
@export var max_forward_speed_kmh := 105.0
@export var max_reverse_speed_kmh := 18.0

var steering_input := 0.0
var throttle_input := 0.0
var brake_input := 0.0
var handbrake_active := false
var current_speed_kmh := 0.0

func _ready() -> void:
	add_to_group("player_truck")

func _physics_process(delta: float) -> void:
	throttle_input = Input.get_action_strength("accelerate")
	brake_input = Input.get_action_strength("brake")
	steering_input = Input.get_axis("steer_left", "steer_right")
	handbrake_active = Input.is_action_pressed("handbrake")

	var target_steering := steering_input * max_steering_angle
	steering = move_toward(steering, target_steering, steering_response * delta)

	var forward_speed := linear_velocity.dot(-global_transform.basis.z)
	current_speed_kmh = linear_velocity.length() * 3.6
	var forward_limit := max_forward_speed_kmh / 3.6
	var reverse_limit := max_reverse_speed_kmh / 3.6

	if throttle_input > 0.0:
		if forward_speed < -0.5:
			brake = service_brake_power * throttle_input
			engine_force = 0.0
		elif forward_speed < forward_limit:
			brake = 0.0
			engine_force = engine_power * throttle_input
		else:
			engine_force = 0.0
			brake = 0.0
	elif brake_input > 0.0:
		if forward_speed > 0.8:
			brake = service_brake_power * brake_input
			engine_force = 0.0
		elif forward_speed > -reverse_limit:
			brake = 0.0
			engine_force = -reverse_power * brake_input
		else:
			engine_force = 0.0
			brake = 0.0
	else:
		engine_force = 0.0
		brake = 0.0

	if handbrake_active:
		brake = maxf(brake, service_brake_power * 1.7)
