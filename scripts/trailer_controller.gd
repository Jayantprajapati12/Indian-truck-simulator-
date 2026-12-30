extends RigidBody3D
class_name CargoTrailer

@export var empty_mass_kg := 5200.0
@export var cargo_mass_kg := 0.0
@export var max_cargo_mass_kg := 25000.0
@export var brake_strength := 2.4

var wheel_visuals: Array[MeshInstance3D] = []

func _ready() -> void:
	mass = empty_mass_kg + cargo_mass_kg
	for node_name in ["WheelFrontLeft", "WheelFrontRight", "WheelRearLeft", "WheelRearRight"]:
		var wheel := get_node_or_null(NodePath(node_name)) as MeshInstance3D
		if wheel != null:
			wheel_visuals.append(wheel)

func _physics_process(delta: float) -> void:
	var local_velocity := global_transform.basis.inverse() * linear_velocity
	var wheel_rotation := -local_velocity.z / 0.48 * delta
	for wheel in wheel_visuals:
		wheel.rotate_object_local(Vector3.RIGHT, wheel_rotation)
	if Input.get_action_strength("brake") > 0.0:
		var horizontal_velocity := Vector3(linear_velocity.x, 0.0, linear_velocity.z)
		apply_central_force(-horizontal_velocity * mass * brake_strength)

func load_cargo(weight_kg: float) -> void:
	cargo_mass_kg = clampf(weight_kg, 0.0, max_cargo_mass_kg)
	mass = empty_mass_kg + cargo_mass_kg
