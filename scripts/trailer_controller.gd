extends RigidBody3D
class_name CargoTrailer

@export var empty_mass_kg := 5200.0
@export var cargo_mass_kg := 0.0
@export var max_cargo_mass_kg := 35000.0
@export var brake_strength := 2.4
@export var cargo_shift_strength := 0.000018
@export var roll_stability := 3.8
@export var yaw_damping := 1.6
@export var suspension_stiffness := 52000.0
@export var suspension_damping := 7800.0
@export var suspension_rest_length := 0.48
@export var suspension_travel := 0.28

var wheel_visuals: Array[MeshInstance3D] = []
var cargo_straps: Array[MeshInstance3D] = []
var trailer_lamp_materials: Array[StandardMaterial3D] = []
var wheel_anchors: Array[Vector3] = [
	Vector3(-1.12, 0.52, -2.0),
	Vector3(1.12, 0.52, -2.0),
	Vector3(-1.12, 0.52, 2.0),
	Vector3(1.12, 0.52, 2.0)
]
var cargo_visual: MeshInstance3D
var _previous_velocity := Vector3.ZERO
var _cargo_offset := Vector3.ZERO
var _brake_input := 0.0

func _ready() -> void:
	mass = empty_mass_kg + cargo_mass_kg
	_previous_velocity = linear_velocity
	cargo_visual = get_node_or_null("CargoVisual") as MeshInstance3D
	_build_cargo_straps()
	_build_trailer_lamps()
	for node_name in ["WheelFrontLeft", "WheelFrontRight", "WheelRearLeft", "WheelRearRight"]:
		var wheel := get_node_or_null(NodePath(node_name)) as MeshInstance3D
		if wheel != null:
			wheel_visuals.append(wheel)
	_update_cargo_visual()

func _physics_process(delta: float) -> void:
	if delta <= 0.0:
		return
	_update_independent_axle_suspension()
	var local_velocity := global_transform.basis.inverse() * linear_velocity
	var wheel_rotation := -local_velocity.z / 0.48 * delta
	for wheel in wheel_visuals:
		wheel.rotate_object_local(Vector3.UP, wheel_rotation)

	_brake_input = maxf(_brake_input, Input.get_action_strength("brake"))
	if Input.is_action_pressed("handbrake"):
		_brake_input = maxf(_brake_input, 1.0)
	if _brake_input > 0.0:
		var horizontal_velocity := Vector3(linear_velocity.x, 0.0, linear_velocity.z)
		apply_central_force(-horizontal_velocity * mass * brake_strength * _brake_input)
	for lamp_material in trailer_lamp_materials:
		lamp_material.emission_energy_multiplier = 2.0 if _brake_input > 0.05 else 0.22

	# Cargo inertia shifts under acceleration and cornering. The resulting
	# off-centre force creates a small, mass-dependent trailer sway response.
	var world_acceleration := (linear_velocity - _previous_velocity) / delta
	_previous_velocity = linear_velocity
	var local_acceleration := global_transform.basis.inverse() * world_acceleration
	var load_ratio := clampf(cargo_mass_kg / maxf(max_cargo_mass_kg, 1.0), 0.0, 1.0)
	var target_offset := Vector3(
		clampf(-local_acceleration.x * cargo_shift_strength * cargo_mass_kg, -0.42, 0.42),
		0.0,
		clampf(local_acceleration.z * cargo_shift_strength * cargo_mass_kg, -0.48, 0.48)
	)
	_cargo_offset = _cargo_offset.lerp(target_offset, clampf(delta * (1.2 + load_ratio), 0.0, 1.0))
	var shifted_force := global_transform.basis * Vector3(
		-local_acceleration.x * cargo_mass_kg * 0.10,
		0.0,
		-local_acceleration.z * cargo_mass_kg * 0.08
	)
	# Restraint straps resist excessive load movement instead of allowing an
	# unrestricted cargo offset to build up during braking and cornering.
	var restraint_force := global_transform.basis * Vector3(
		-_cargo_offset.x * cargo_mass_kg * 0.35,
		0.0,
		-_cargo_offset.z * cargo_mass_kg * 0.35
	)
	if cargo_mass_kg > 0.0:
		apply_force(shifted_force + restraint_force, global_transform.basis * _cargo_offset)

	# Resist excessive roll and yaw without locking the trailer articulation.
	var local_angular := global_transform.basis.inverse() * angular_velocity
	var stability_torque := Vector3(
		-local_angular.x * yaw_damping * mass,
		-local_angular.y * yaw_damping * mass * 0.55,
		-local_angular.z * roll_stability * mass
	)
	apply_torque(global_transform.basis * stability_torque)

func set_brake_input(value: float) -> void:
	_brake_input = clampf(value, 0.0, 1.0)

func _build_trailer_lamps() -> void:
	for side in [-1.0, 1.0]:
		var lamp := MeshInstance3D.new()
		lamp.name = "TrailerRearLamp"
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.28, 0.18, 0.06)
		lamp.mesh = mesh
		lamp.position = Vector3(side * 1.05, 1.15, 3.72)
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.20, 0.015, 0.01)
		material.emission_enabled = true
		material.emission = Color(1.0, 0.025, 0.008)
		material.emission_energy_multiplier = 0.22
		lamp.material_override = material
		add_child(lamp)
		trailer_lamp_materials.append(material)

func _update_independent_axle_suspension() -> void:
	var space := get_world_3d().direct_space_state
	for anchor in wheel_anchors:
		var world_anchor := global_transform * anchor
		var ray_start := world_anchor + Vector3.UP * 0.12
		var ray_end := world_anchor - Vector3.UP * (suspension_rest_length + suspension_travel)
		var query := PhysicsRayQueryParameters3D.create(ray_start, ray_end)
		query.exclude = [get_rid()]
		query.collision_mask = 1
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			continue
		var hit_position: Vector3 = hit.position
		var current_length := ray_start.distance_to(hit_position) - 0.12
		var compression := clampf(suspension_rest_length - current_length, 0.0, suspension_travel)
		var point_velocity := linear_velocity + angular_velocity.cross(hit_position - global_position)
		var damping_force := -point_velocity.dot(Vector3.UP) * suspension_damping
		var spring_force := compression * suspension_stiffness
		var force_y := clampf(spring_force + damping_force, 0.0, 95000.0)
		apply_force(Vector3.UP * force_y, world_anchor - global_position)

func _build_cargo_straps() -> void:
	for strap_index in range(2):
		var strap := MeshInstance3D.new()
		strap.name = "CargoRestraintStrap_%d" % strap_index
		var strap_mesh := BoxMesh.new()
		strap_mesh.size = Vector3(2.48, 0.055, 0.10)
		strap.mesh = strap_mesh
		var strap_material := StandardMaterial3D.new()
		strap_material.albedo_color = Color(0.12, 0.14, 0.16)
		strap_material.metallic = 0.35
		strap_material.roughness = 0.72
		strap.material_override = strap_material
		strap.position.z = -2.25 if strap_index == 0 else 2.25
		add_child(strap)
		cargo_straps.append(strap)

func load_cargo(weight_kg: float) -> void:
	cargo_mass_kg = clampf(weight_kg, 0.0, max_cargo_mass_kg)
	mass = empty_mass_kg + cargo_mass_kg
	_cargo_offset = Vector3.ZERO
	_update_cargo_visual()

func _update_cargo_visual() -> void:
	if not is_instance_valid(cargo_visual):
		return
	cargo_visual.visible = cargo_mass_kg > 0.0
	var load_ratio := clampf(cargo_mass_kg / maxf(max_cargo_mass_kg, 1.0), 0.0, 1.0)
	cargo_visual.scale = Vector3(1.0, 0.35 + load_ratio * 0.65, 1.0)
	cargo_visual.position.y = 1.0 + load_ratio * 0.65
	var strap_height := cargo_visual.position.y + 0.82 * cargo_visual.scale.y + 0.045
	for strap in cargo_straps:
		strap.visible = cargo_mass_kg > 0.0
		strap.position.y = strap_height
