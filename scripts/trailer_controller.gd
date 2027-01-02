extends RigidBody3D
class_name CargoTrailer

@export var empty_mass_kg := 5200.0
@export var cargo_mass_kg := 0.0
@export var cargo_center_of_mass_z := 0.0
@export var max_cargo_mass_kg := 35000.0
@export var brake_strength := 3.8
@export var brake_friction_coefficient := 0.62
@export var trailer_brake_load_gain := 0.28
@export var cargo_shift_strength := 0.000018
@export var roll_stability := 3.8
@export var yaw_damping := 1.6
@export var suspension_stiffness := 520000.0
@export var suspension_damping := 68000.0
@export var suspension_rest_length := 0.48
@export var suspension_travel := 0.28

var wheel_visuals: Array[MeshInstance3D] = []
var suspension_visuals: Array[Node3D] = []
var cargo_straps: Array[MeshInstance3D] = []
var trailer_lamp_materials: Array[StandardMaterial3D] = []
var wheel_anchors: Array[Vector3] = [
	Vector3(-1.12, 0.52, -2.0),
	Vector3(1.12, 0.52, -2.0),
	Vector3(-1.12, 0.52, 2.0),
	Vector3(1.12, 0.52, 2.0)
]
var cargo_visual: MeshInstance3D
var cargo_visual_root: Node3D
var cargo_type := "General cargo"
var catalog_profile_type := "box"
var catalog_axle_count := 3
var _previous_velocity := Vector3.ZERO
var _cargo_offset := Vector3.ZERO
var _brake_input := 0.0
var _tractor_mass_kg := 7200.0
var _tractor_body: RigidBody3D

func _ready() -> void:
	empty_mass_kg = sanitize_trailer_value(empty_mass_kg, 5200.0, 100.0, 100000.0)
	max_cargo_mass_kg = sanitize_trailer_value(max_cargo_mass_kg, 35000.0, 0.0, 100000.0)
	cargo_mass_kg = sanitize_trailer_value(cargo_mass_kg, 0.0, 0.0, max_cargo_mass_kg)
	cargo_center_of_mass_z = sanitize_trailer_value(cargo_center_of_mass_z, 0.0, -1.5, 1.5)
	brake_strength = sanitize_trailer_value(brake_strength, 3.8, 0.0, 12.0)
	brake_friction_coefficient = sanitize_trailer_value(brake_friction_coefficient, 0.62, 0.05, 1.2)
	trailer_brake_load_gain = sanitize_trailer_value(trailer_brake_load_gain, 0.28, 0.0, 0.6)
	cargo_shift_strength = sanitize_trailer_value(cargo_shift_strength, 0.000018, 0.0, 0.001)
	roll_stability = sanitize_trailer_value(roll_stability, 3.8, 0.0, 20.0)
	yaw_damping = sanitize_trailer_value(yaw_damping, 1.6, 0.0, 20.0)
	suspension_stiffness = sanitize_trailer_value(suspension_stiffness, 520000.0, 10000.0, 1500000.0)
	suspension_damping = sanitize_trailer_value(suspension_damping, 68000.0, 1000.0, 250000.0)
	suspension_rest_length = sanitize_trailer_value(suspension_rest_length, 0.48, 0.1, 1.5)
	suspension_travel = sanitize_trailer_value(suspension_travel, 0.28, 0.05, 0.8)
	mass = empty_mass_kg + cargo_mass_kg
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0.0, calculate_loaded_center_of_mass_y(empty_mass_kg, cargo_mass_kg), calculate_loaded_center_of_mass_z(empty_mass_kg, cargo_mass_kg, cargo_center_of_mass_z))
	_previous_velocity = linear_velocity
	cargo_visual = get_node_or_null("CargoVisual") as MeshInstance3D
	cargo_visual_root = Node3D.new()
	cargo_visual_root.name = "DetailedCargoLoad"
	add_child(cargo_visual_root)
	_build_trailer_suspension_visuals()
	_build_cargo_straps()
	_build_trailer_lamps()
	_build_trailer_exterior_details()
	for node_name in ["WheelFrontLeft", "WheelFrontRight", "WheelRearLeft", "WheelRearRight"]:
		var wheel := get_node_or_null(NodePath(node_name)) as MeshInstance3D
		if wheel != null:
			wheel_visuals.append(wheel)
	_configure_axle_count(catalog_axle_count)
	_update_cargo_visual()

func _physics_process(delta: float) -> void:
	if not is_finite(delta) or delta <= 0.0:
		return
	_update_independent_axle_suspension()
	var local_velocity := global_transform.basis.inverse() * linear_velocity
	var wheel_rotation := calculate_wheel_rotation(local_velocity.z, delta)
	for wheel in wheel_visuals:
		wheel.rotate_object_local(Vector3.RIGHT, wheel_rotation)

	# Consume the externally supplied brake value once per physics frame.
	# Keeping the previous frame's value would latch trailer brakes permanently.
	var active_brake_input := resolve_brake_input(_brake_input, Input.get_action_strength("brake"), Input.is_action_pressed("handbrake"))
	_brake_input = 0.0
	if active_brake_input > 0.0:
		var load_bias := calculate_trailer_brake_load_bias(mass, _tractor_mass_kg, trailer_brake_load_gain)
		apply_central_force(calculate_trailer_brake_force(mass, linear_velocity, brake_strength * load_bias, brake_friction_coefficient, active_brake_input, global_transform.basis.y))
	for lamp_material in trailer_lamp_materials:
		lamp_material.emission_energy_multiplier = 2.0 if active_brake_input > 0.05 else 0.22

	# Cargo inertia shifts under acceleration and cornering. The resulting
	# off-centre force creates a small, mass-dependent trailer sway response.
	var world_acceleration := calculate_cargo_inertial_acceleration(_previous_velocity, linear_velocity, delta)
	_previous_velocity = linear_velocity
	var local_acceleration := global_transform.basis.inverse() * world_acceleration
	var load_ratio := clampf(cargo_mass_kg / maxf(max_cargo_mass_kg, 1.0), 0.0, 1.0)
	var target_offset := Vector3(
		clampf(-local_acceleration.x * cargo_shift_strength * cargo_mass_kg, -0.42, 0.42),
		0.0,
		clampf(local_acceleration.z * cargo_shift_strength * cargo_mass_kg, -0.48, 0.48)
	)
	_cargo_offset = _cargo_offset.lerp(target_offset, clampf(delta * (1.2 + load_ratio), 0.0, 1.0))
	if is_instance_valid(cargo_visual_root):
		cargo_visual_root.position = _cargo_offset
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
	var tractor_angular_velocity := _tractor_body.angular_velocity if is_instance_valid(_tractor_body) else Vector3.ZERO
	var relative_yaw_rate := calculate_articulation_yaw_rate(angular_velocity, tractor_angular_velocity, global_transform.basis.y)
	var stability_torque := Vector3(
		-local_angular.x * yaw_damping * mass,
		-relative_yaw_rate * yaw_damping * mass * 0.55,
		-local_angular.z * roll_stability * mass
	)
	apply_torque(global_transform.basis * stability_torque)

func apply_visual_asset_key(asset_key: String, visual_scale: Vector3 = Vector3.ONE) -> bool:
	var loader := get_node_or_null("GeneratedVisualLoader") as GeneratedVehicleVisualLoader
	if loader == null:
		return false
	var safe_key := asset_key.strip_edges()
	if safe_key.is_empty():
		return false
	var model_path := TruckController.resolve_generated_vehicle_model_path(safe_key)
	if model_path.is_empty():
		return false
	if not visual_scale.is_finite() or visual_scale.x <= 0.0 or visual_scale.y <= 0.0 or visual_scale.z <= 0.0:
		return false
	loader.model_scale = visual_scale
	loader.set_model_path(model_path)
	return true


func apply_catalog_profile(profile: Dictionary) -> bool:
	var requested_type := str(profile.get("trailer_type", "box")).strip_edges().to_lower()
	if requested_type not in ["box", "container", "flatbed", "lowbed", "tanker"] or not is_instance_valid(cargo_visual):
		return false
	var requested_tare := sanitize_trailer_value(float(profile.get("tare_mass_kg", empty_mass_kg)), empty_mass_kg, 100.0, 100000.0)
	var requested_payload := sanitize_trailer_value(float(profile.get("max_payload_kg", max_cargo_mass_kg)), max_cargo_mass_kg, 1000.0, 100000.0)
	var requested_axles := clampi(int(profile.get("axle_count", catalog_axle_count)), 2, 4)
	_configure_axle_count(requested_axles)
	empty_mass_kg = requested_tare
	max_cargo_mass_kg = requested_payload
	cargo_mass_kg = clampf(cargo_mass_kg, 0.0, max_cargo_mass_kg)
	mass = empty_mass_kg + cargo_mass_kg
	catalog_profile_type = requested_type
	cargo_visual.visible = requested_type in ["container", "lowbed", "tanker"]
	cargo_visual.position = Vector3(0.0, 1.65, 0.0)
	cargo_visual.rotation = Vector3.ZERO
	match requested_type:
		"box":
			var box_mesh := BoxMesh.new()
			box_mesh.size = Vector3(2.3, 1.6, 6.8)
			cargo_visual.mesh = box_mesh
		"container":
			var container_mesh := BoxMesh.new()
			container_mesh.size = Vector3(2.3, 2.25, 6.8)
			cargo_visual.mesh = container_mesh
			cargo_visual.position.y = 1.82
		"flatbed":
			cargo_visual.visible = false
		"lowbed":
			var lowbed_mesh := BoxMesh.new()
			lowbed_mesh.size = Vector3(2.3, 0.72, 6.8)
			cargo_visual.mesh = lowbed_mesh
			cargo_visual.position.y = 1.12
		"tanker":
			var tank_mesh := CylinderMesh.new()
			tank_mesh.top_radius = 1.08
			tank_mesh.bottom_radius = 1.08
			tank_mesh.height = 6.8
			tank_mesh.radial_segments = 48
			cargo_visual.mesh = tank_mesh
			cargo_visual.rotation = Vector3(PI * 0.5, 0.0, 0.0)
			cargo_visual.position.y = 1.65
	for detail in get_children():
		if detail is MeshInstance3D:
			var detail_name := str(detail.name)
			if detail_name.begins_with("TrailerBodyRib_") or detail_name.begins_with("TrailerRoofBow_") or detail_name.begins_with("TrailerSideTopCap_") or detail_name.begins_with("TrailerSideBottomCap_"):
				detail.visible = requested_type in ["box", "container"]
	_update_cargo_visual()
	return true

func _configure_axle_count(requested_count: int) -> void:
	catalog_axle_count = clampi(requested_count, 2, 4)
	wheel_anchors.clear()
	for axle_index in range(catalog_axle_count):
		var axle_z := lerpf(-2.0, 2.0, float(axle_index) / float(catalog_axle_count - 1))
		wheel_anchors.append(Vector3(-1.12, 0.52, axle_z))
		wheel_anchors.append(Vector3(1.12, 0.52, axle_z))
	if wheel_visuals.is_empty():
		return
	var wheel_template := wheel_visuals[0]
	while wheel_visuals.size() < wheel_anchors.size():
		var extra_wheel := wheel_template.duplicate() as MeshInstance3D
		extra_wheel.name = "TrailerWheel_%d" % wheel_visuals.size()
		add_child(extra_wheel)
		wheel_visuals.append(extra_wheel)
	while wheel_visuals.size() > wheel_anchors.size():
		var removed_wheel: MeshInstance3D = wheel_visuals.pop_back()
		if is_instance_valid(removed_wheel):
			removed_wheel.queue_free()
	for wheel_index in range(wheel_anchors.size()):
		wheel_visuals[wheel_index].position = wheel_anchors[wheel_index]
	for suspension in suspension_visuals:
		if is_instance_valid(suspension):
			suspension.queue_free()
	suspension_visuals.clear()
	_build_trailer_suspension_visuals()
	for detail in get_children():
		if detail is MeshInstance3D and str(detail.name).begins_with("AxleBracket_"):
			detail.queue_free()
	var bracket_material := _trailer_material(Color(0.075, 0.085, 0.095), 0.78, 0.62)
	for side in [-1.0, 1.0]:
		for axle_index in range(catalog_axle_count):
			var axle_z := wheel_anchors[axle_index * 2].z
			_add_trailer_box("AxleBracket_%s_%d" % [str(side), axle_index], Vector3(side * 1.12, 0.43, axle_z), Vector3(0.18, 0.28, 0.36), bracket_material)

func set_tractor_body(body: RigidBody3D) -> void:
	_tractor_body = body

func set_brake_input(value: float, tractor_mass_kg: float = 7200.0) -> void:
	_brake_input = sanitize_trailer_value(value, 0.0, 0.0, 1.0)
	_tractor_mass_kg = sanitize_trailer_value(tractor_mass_kg, 7200.0, 100.0, 200000.0)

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

func _build_trailer_exterior_details() -> void:
	var frame_mat := _trailer_material(Color(0.075, 0.085, 0.095), 0.78, 0.62)
	var alloy_mat := _trailer_material(Color(0.48, 0.53, 0.57), 0.28, 0.82)
	var rubber_mat := _trailer_material(Color(0.025, 0.028, 0.03), 0.96, 0.0)
	var amber_mat := _trailer_material(Color(1.0, 0.30, 0.025), 0.34, 0.05)
	var red_mat := _trailer_material(Color(0.72, 0.02, 0.012), 0.30, 0.05)
	# Structural side rails and cross-members add visible depth to the trailer frame.
	for side in [-1.0, 1.0]:
		_add_trailer_box("TrailerSideRail_%s" % str(side), Vector3(side * 1.16, 0.56, 0.0), Vector3(0.14, 0.24, 7.35), frame_mat)
		_add_trailer_box("TrailerUpperRubRail_%s" % str(side), Vector3(side * 1.24, 1.58, 0.0), Vector3(0.07, 0.12, 7.45), alloy_mat)
		_add_trailer_box("TrailerMudflap_%s" % str(side), Vector3(side * 1.12, 0.34, 2.75), Vector3(0.42, 0.62, 0.07), rubber_mat)
		for marker_index in range(7):
			var marker_z := -3.0 + float(marker_index) * 1.0
			_add_trailer_box("TrailerAmberReflector_%s_%d" % [str(side), marker_index], Vector3(side * 1.255, 0.92, marker_z), Vector3(0.035, 0.12, 0.24), amber_mat)
		for axle_index in range(0, wheel_anchors.size(), 2):
			_add_trailer_box("AxleBracket_%s_%d" % [str(side), axle_index / 2], Vector3(side * 1.12, 0.43, wheel_anchors[axle_index].z), Vector3(0.18, 0.28, 0.36), frame_mat)
	for cross_z in [-2.7, -0.9, 0.9, 2.7]:
		_add_trailer_box("TrailerCrossMember_%s" % str(cross_z), Vector3(0.0, 0.48, cross_z), Vector3(2.28, 0.16, 0.14), frame_mat)
	# Pressed vertical ribs and roof bows give the box body a stronger cargo-trailer silhouette.
	for side in [-1.0, 1.0]:
		for rib_index in range(19):
			var rib_z := -3.48 + float(rib_index) * 0.385
			_add_trailer_box("TrailerBodyRib_%s_%d" % [str(side), rib_index], Vector3(side * 1.205, 1.43, rib_z), Vector3(0.055, 1.55, 0.075), alloy_mat)
		_add_trailer_box("TrailerSideTopCap_%s" % str(side), Vector3(side * 1.20, 2.22, 0.0), Vector3(0.09, 0.10, 7.45), frame_mat)
		_add_trailer_box("TrailerSideBottomCap_%s" % str(side), Vector3(side * 1.20, 0.66, 0.0), Vector3(0.09, 0.10, 7.45), frame_mat)
	for bow_index in range(7):
		var bow_z := -3.0 + float(bow_index) * 1.0
		_add_trailer_box("TrailerRoofBow_%d" % bow_index, Vector3(0.0, 2.27, bow_z), Vector3(2.28, 0.08, 0.10), alloy_mat)
	# Rear door locking bars, hinges, bumper and reflective safety panels.
	_add_trailer_box("RearBumper", Vector3(0.0, 0.48, 3.82), Vector3(2.42, 0.18, 0.16), alloy_mat)
	for side in [-1.0, 1.0]:
		_add_trailer_box("RearDoorLockBar_%s" % str(side), Vector3(side * 0.72, 1.52, 3.77), Vector3(0.055, 1.55, 0.06), alloy_mat)
		for hinge_y in [0.82, 1.48, 2.12]:
			_add_trailer_box("RearDoorHinge_%s_%s" % [str(side), str(hinge_y)], Vector3(side * 1.12, hinge_y, 3.79), Vector3(0.10, 0.18, 0.10), frame_mat)
		_add_trailer_box("RearReflector_%s" % str(side), Vector3(side * 0.83, 0.62, 3.91), Vector3(0.42, 0.12, 0.025), red_mat)
	# Wheel hubs and lug bolts are attached to the visual wheels and rotate with them.
	for wheel_index in range(wheel_visuals.size()):
		var wheel := wheel_visuals[wheel_index]
		var side_sign := -1.0 if wheel.position.x < 0.0 else 1.0
		var hub := MeshInstance3D.new()
		hub.name = "TrailerAlloyHub"
		var hub_mesh := CylinderMesh.new()
		hub_mesh.top_radius = 0.19
		hub_mesh.bottom_radius = 0.19
		hub_mesh.height = 0.055
		hub_mesh.radial_segments = 20
		hub.mesh = hub_mesh
		hub.rotation.z = PI * 0.5
		hub.position.x = side_sign * 0.19
		hub.material_override = alloy_mat
		wheel.add_child(hub)
		for tread_index in range(16):
			var tread_angle := float(tread_index) * TAU / 16.0
			var tread := MeshInstance3D.new()
			tread.name = "TrailerTyreTread_%d" % tread_index
			var tread_mesh := BoxMesh.new()
			tread_mesh.size = Vector3(0.08, 0.105, 0.17)
			tread.mesh = tread_mesh
			tread.position = Vector3(0.0, cos(tread_angle) * 0.47, sin(tread_angle) * 0.47)
			tread.rotation.x = -tread_angle
			tread.material_override = rubber_mat
			wheel.add_child(tread)
		for bolt_index in range(8):
			var angle := float(bolt_index) * TAU / 8.0
			var bolt := MeshInstance3D.new()
			bolt.name = "TrailerLugBolt_%d" % bolt_index
			var bolt_mesh := SphereMesh.new()
			bolt_mesh.radius = 0.025
			bolt_mesh.height = 0.05
			bolt.mesh = bolt_mesh
			bolt.position = Vector3(side_sign * 0.225, cos(angle) * 0.145, sin(angle) * 0.145)
			bolt.material_override = frame_mat
			wheel.add_child(bolt)

func _add_trailer_box(node_name: String, at: Vector3, dimensions: Vector3, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	instance.mesh = mesh
	instance.position = at
	instance.material_override = material
	add_child(instance)
	return instance

func _trailer_material(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material

func _build_trailer_suspension_visuals() -> void:
	var spring_material := _trailer_material(Color(0.34, 0.38, 0.41), 0.42, 0.78)
	var damper_material := _trailer_material(Color(0.12, 0.14, 0.16), 0.58, 0.42)
	for axle_index in range(wheel_anchors.size()):
		var anchor: Vector3 = wheel_anchors[axle_index]
		var assembly := Node3D.new()
		assembly.name = "TrailerSuspension_%d" % axle_index
		assembly.position = Vector3(anchor.x, 0.0, anchor.z)
		add_child(assembly)
		var leaf_stack := Node3D.new()
		leaf_stack.name = "LeafSpringPack"
		leaf_stack.position = Vector3(0.0, 0.36, 0.0)
		assembly.add_child(leaf_stack)
		for leaf_index in range(4):
			var leaf_mesh := BoxMesh.new()
			leaf_mesh.size = Vector3(0.11, 0.035, 1.18 - float(leaf_index) * 0.13)
			var leaf := MeshInstance3D.new()
			leaf.name = "Leaf_%d" % leaf_index
			leaf.mesh = leaf_mesh
			leaf.position.y = float(leaf_index) * 0.045
			leaf.material_override = spring_material
			leaf_stack.add_child(leaf)
		var damper_mesh := CylinderMesh.new()
		damper_mesh.top_radius = 0.055
		damper_mesh.bottom_radius = 0.075
		damper_mesh.height = 0.42
		damper_mesh.radial_segments = 12
		var damper := MeshInstance3D.new()
		damper.name = "TrailerShockAbsorber"
		damper.mesh = damper_mesh
		damper.position = Vector3(signf(anchor.x) * -0.12, 0.62, 0.0)
		damper.rotation.z = signf(anchor.x) * 0.20
		damper.material_override = damper_material
		assembly.add_child(damper)
		suspension_visuals.append(assembly)

func _update_independent_axle_suspension() -> void:
	var space := get_world_3d().direct_space_state
	for axle_index in range(wheel_anchors.size()):
		var anchor: Vector3 = wheel_anchors[axle_index]
		var world_anchor := global_transform * anchor
		var ray_data := calculate_suspension_ray(world_anchor, global_transform.basis.y, suspension_rest_length, suspension_travel)
		var suspension_axis: Vector3 = ray_data.axis
		var query := PhysicsRayQueryParameters3D.create(ray_data.start, ray_data.end)
		query.exclude = [get_rid()]
		query.collision_mask = 1
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			if axle_index < wheel_visuals.size():
				wheel_visuals[axle_index].position.y = anchor.y - 0.04
			if axle_index < suspension_visuals.size():
				suspension_visuals[axle_index].position.y = 0.0
			continue
		var hit_position: Vector3 = hit.position
		var compression := calculate_suspension_compression(ray_data.start, hit_position, suspension_rest_length, suspension_travel)
		var hit_normal: Vector3 = hit.get("normal", Vector3.UP)
		var normal_alignment := calculate_suspension_support_alignment(hit_normal, suspension_axis)
		var support_alignment := maxf(normal_alignment, 0.35)
		var point_velocity := linear_velocity + angular_velocity.cross(hit_position - global_position)
		var suspension_velocity := point_velocity.dot(suspension_axis)
		var axle_number := int(axle_index / 2)
		var is_front_axle := axle_number == 0
		var local_velocity := global_transform.basis.inverse() * linear_velocity
		var local_acceleration := global_transform.basis.inverse() * ((linear_velocity - _previous_velocity) / maxf(get_physics_process_delta_time(), 0.0001))
		# Keep the signed chassis-longitudinal acceleration: forward braking
		# loads the front axle, while reverse braking loads the rear axle.
		var longitudinal_deceleration := local_acceleration.z if local_velocity.length_squared() > 0.04 else 0.0
		var lateral_acceleration := local_acceleration.x if local_velocity.length_squared() > 0.04 else 0.0
		var is_left_wheel := anchor.x < 0.0
		var rear_axle_z := wheel_anchors[wheel_anchors.size() - 2].z
		var axle_load_share := calculate_dynamic_wheel_load_fraction(
			center_of_mass.z, wheel_anchors[0].z, rear_axle_z,
			longitudinal_deceleration, lateral_acceleration, center_of_mass.y,
			absf(wheel_anchors[1].x - wheel_anchors[0].x), is_front_axle, is_left_wheel
		)
		if not is_front_axle:
			axle_load_share /= float(maxi(catalog_axle_count - 1, 1))
		var sprung_mass_per_wheel := mass * axle_load_share
		var support_force := calculate_axle_suspension_force(
			sprung_mass_per_wheel,
			suspension_stiffness,
			suspension_damping,
			compression,
			suspension_velocity
		)
		support_force = minf(support_force / support_alignment, sprung_mass_per_wheel * 3.0 * 9.81)
		# Apply suspension load along the actual chassis-up axis. The ray hit
		# normal is used to reject steep/side contacts rather than pushing the
		# trailer sideways from a wall or rock.
		if normal_alignment > 0.35:
			apply_force(suspension_axis * support_force, world_anchor - global_position)
		# Keep the visible axle wheels in sync with each independent spring.
		if axle_index < wheel_visuals.size():
			wheel_visuals[axle_index].position.y = anchor.y - 0.04 + compression
		if axle_index < suspension_visuals.size():
			suspension_visuals[axle_index].position.y = compression * 0.65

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

func load_cargo(weight_kg: float, load_type: String = "General cargo", payload_center_z: float = 0.0) -> void:
	empty_mass_kg = sanitize_trailer_value(empty_mass_kg, 5200.0, 100.0, 100000.0)
	max_cargo_mass_kg = sanitize_trailer_value(max_cargo_mass_kg, 35000.0, 0.0, 100000.0)
	cargo_mass_kg = sanitize_trailer_value(weight_kg, 0.0, 0.0, max_cargo_mass_kg)
	var safe_load_type := load_type.strip_edges()
	cargo_type = safe_load_type if not safe_load_type.is_empty() else "General cargo"
	cargo_center_of_mass_z = sanitize_trailer_value(payload_center_z, 0.0, -1.5, 1.5)
	mass = empty_mass_kg + cargo_mass_kg
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0.0, calculate_loaded_center_of_mass_y(empty_mass_kg, cargo_mass_kg), calculate_loaded_center_of_mass_z(empty_mass_kg, cargo_mass_kg, cargo_center_of_mass_z))
	_cargo_offset = Vector3.ZERO
	sleeping = false
	_update_cargo_visual()

func _add_detailed_cargo(mesh: Mesh, material: Material, at: Vector3, rotation_value: Vector3 = Vector3.ZERO, scale_value: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	instance.rotation = rotation_value
	instance.scale = scale_value
	cargo_visual_root.add_child(instance)
	return instance

func _build_box_cargo(load_ratio: float) -> void:
	var crate_material := _trailer_material(Color(0.48, 0.31, 0.16), 0.88, 0.0)
	var frame_material := _trailer_material(Color(0.12, 0.13, 0.14), 0.72, 0.28)
	var count := clampi(int(ceil(cargo_mass_kg / 2800.0)), 1, 12)
	var layer_count := 2 if load_ratio > 0.42 else 1
	var per_layer := int(ceil(float(count) / float(layer_count)))
	for index in range(count):
		var layer := index / per_layer
		var slot := index % per_layer
		var columns := mini(3, per_layer)
		var rows := int(ceil(float(per_layer) / float(columns)))
		var column := slot % columns
		var row := int(slot / columns)
		var x := (float(column) - float(columns - 1) * 0.5) * 0.76
		var z := (float(row) - float(rows - 1) * 0.5) * 1.48
		var crate := BoxMesh.new()
		crate.size = Vector3(0.70, 0.62, 1.34)
		var y := 1.27 + float(layer) * 0.66
		_add_detailed_cargo(crate, crate_material, Vector3(x, y, z))
		for band_side in [-1.0, 1.0]:
			var band := BoxMesh.new()
			band.size = Vector3(0.045, 0.64, 1.38)
			_add_detailed_cargo(band, frame_material, Vector3(x + band_side * 0.30, y, z))
		var top_band := BoxMesh.new()
		top_band.size = Vector3(0.72, 0.045, 1.36)
		_add_detailed_cargo(top_band, frame_material, Vector3(x, y + 0.31, z))

func _build_bag_cargo(load_ratio: float) -> void:
	var bag_material := _trailer_material(Color(0.68, 0.61, 0.43), 0.96, 0.0)
	var tie_material := _trailer_material(Color(0.26, 0.20, 0.13), 0.88, 0.0)
	var count := clampi(int(ceil(cargo_mass_kg / 1800.0)), 2, 18)
	for index in range(count):
		var layer := index / 9
		var slot := index % 9
		var x := (float(slot % 3) - 1.0) * 0.72
		var z := (float(int(slot / 3)) - 1.0) * 1.12
		var bag := SphereMesh.new()
		bag.radius = 0.43
		bag.height = 0.62
		_add_detailed_cargo(bag, bag_material, Vector3(x, 1.25 + float(layer) * 0.64, z), Vector3.ZERO, Vector3(1.0, 0.78, 1.45))
		var tie := BoxMesh.new()
		tie.size = Vector3(0.06, 0.58, 0.06)
		_add_detailed_cargo(tie, tie_material, Vector3(x, 1.25 + float(layer) * 0.64, z))
		
func _build_steel_coil_cargo() -> void:
	var steel_material := _trailer_material(Color(0.34, 0.39, 0.43), 0.32, 0.86)
	var inner_material := _trailer_material(Color(0.055, 0.065, 0.075), 0.58, 0.72)
	for index in range(3):
		var coil := CylinderMesh.new()
		coil.top_radius = 0.58
		coil.bottom_radius = 0.58
		coil.height = 0.92
		coil.radial_segments = 32
		_add_detailed_cargo(coil, steel_material, Vector3(0.0, 1.53, -2.35 + float(index) * 2.35), Vector3(PI * 0.5, 0.0, 0.0))
		var core := CylinderMesh.new()
		core.top_radius = 0.20
		core.bottom_radius = 0.20
		core.height = 0.94
		core.radial_segments = 24
		_add_detailed_cargo(core, inner_material, Vector3(0.0, 1.53, -2.35 + float(index) * 2.35), Vector3(PI * 0.5, 0.0, 0.0))


static func is_hitch_alignment_valid(truck_anchor_world: Vector3, trailer_anchor_world: Vector3, maximum_gap_m: float = 1.0) -> bool:
	if not truck_anchor_world.is_finite() or not trailer_anchor_world.is_finite():
		return false
	if not is_finite(maximum_gap_m) or maximum_gap_m <= 0.0:
		return false
	return truck_anchor_world.distance_to(trailer_anchor_world) <= clampf(maximum_gap_m, 0.1, 3.0)

static func is_hitch_orientation_valid(truck_forward: Vector3, trailer_forward: Vector3, maximum_angle_degrees: float = 20.0) -> bool:
	if not truck_forward.is_finite() or not trailer_forward.is_finite():
		return false
	if not is_finite(maximum_angle_degrees) or maximum_angle_degrees < 0.0:
		return false
	if truck_forward.length_squared() < 0.0001 or trailer_forward.length_squared() < 0.0001:
		return false
	var minimum_dot := cos(deg_to_rad(clampf(maximum_angle_degrees, 0.0, 90.0)))
	return truck_forward.normalized().dot(trailer_forward.normalized()) >= minimum_dot

static func calculate_articulation_yaw_rate(trailer_angular_velocity: Vector3, tractor_angular_velocity: Vector3, trailer_up: Vector3) -> float:
	if not trailer_angular_velocity.is_finite() or not tractor_angular_velocity.is_finite() or not trailer_up.is_finite():
		return 0.0
	if trailer_up.length_squared() < 0.0001:
		return 0.0
	return (trailer_angular_velocity - tractor_angular_velocity).dot(trailer_up.normalized())

static func calculate_hitch_pivot(truck_anchor_world: Vector3, trailer_anchor_world: Vector3) -> Vector3:
	if not truck_anchor_world.is_finite() or not trailer_anchor_world.is_finite():
		return Vector3.ZERO
	return (truck_anchor_world + trailer_anchor_world) * 0.5

static func calculate_cargo_inertial_acceleration(previous_velocity: Vector3, current_velocity: Vector3, delta: float, maximum_acceleration_mps2: float = 12.0) -> Vector3:
	if not is_finite(previous_velocity.x) or not is_finite(previous_velocity.y) or not is_finite(previous_velocity.z):
		return Vector3.ZERO
	if not is_finite(current_velocity.x) or not is_finite(current_velocity.y) or not is_finite(current_velocity.z):
		return Vector3.ZERO
	if not is_finite(delta) or delta <= 0.0:
		return Vector3.ZERO
	var safe_limit := clampf(maximum_acceleration_mps2, 0.0, 30.0) if is_finite(maximum_acceleration_mps2) else 12.0
	return ((current_velocity - previous_velocity) / delta).limit_length(safe_limit)

static func calculate_loaded_center_of_mass_y(empty_mass: float, payload_mass: float, empty_center_y: float = 0.78, payload_center_y: float = 1.65) -> float:
	var safe_empty := maxf(empty_mass, 0.0) if is_finite(empty_mass) else 0.0
	var safe_payload := maxf(payload_mass, 0.0) if is_finite(payload_mass) else 0.0
	var safe_empty_center := empty_center_y if is_finite(empty_center_y) else 0.78
	var safe_payload_center := payload_center_y if is_finite(payload_center_y) else 1.65
	var total := safe_empty + safe_payload
	if total <= 0.001:
		return safe_empty_center
	return (safe_empty * safe_empty_center + safe_payload * safe_payload_center) / total

static func calculate_loaded_center_of_mass_z(empty_mass: float, payload_mass: float, payload_center_z: float, empty_center_z: float = 0.0) -> float:
	var safe_empty := maxf(empty_mass, 0.0) if is_finite(empty_mass) else 0.0
	var safe_payload := maxf(payload_mass, 0.0) if is_finite(payload_mass) else 0.0
	var safe_payload_center := clampf(payload_center_z, -1.5, 1.5) if is_finite(payload_center_z) else 0.0
	var safe_empty_center := empty_center_z if is_finite(empty_center_z) else 0.0
	var total := safe_empty + safe_payload
	if total <= 0.001:
		return safe_empty_center
	return (safe_empty * safe_empty_center + safe_payload * safe_payload_center) / total

static func calculate_axle_load_fraction(center_z: float, front_axle_z: float, rear_axle_z: float, front_axle: bool) -> float:
	var safe_center := center_z if is_finite(center_z) else 0.0
	var safe_front := front_axle_z if is_finite(front_axle_z) else -2.0
	var safe_rear := rear_axle_z if is_finite(rear_axle_z) else 2.0
	var wheelbase := safe_rear - safe_front
	if wheelbase <= 0.1:
		return 0.5
	var front_fraction := clampf((safe_rear - safe_center) / wheelbase, 0.1, 0.9)
	return front_fraction if front_axle else 1.0 - front_fraction

static func calculate_dynamic_axle_load_fraction(center_z: float, front_axle_z: float, rear_axle_z: float, longitudinal_deceleration_mps2: float, center_of_mass_height_m: float, front_axle: bool) -> float:
	var static_front_fraction := calculate_axle_load_fraction(center_z, front_axle_z, rear_axle_z, true)
	var safe_front := front_axle_z if is_finite(front_axle_z) else -2.0
	var safe_rear := rear_axle_z if is_finite(rear_axle_z) else 2.0
	var wheelbase := safe_rear - safe_front
	if wheelbase <= 0.1:
		return 0.5
	var safe_deceleration := clampf(longitudinal_deceleration_mps2, -9.81, 9.81) if is_finite(longitudinal_deceleration_mps2) else 0.0
	var safe_height := clampf(center_of_mass_height_m, 0.1, 4.0) if is_finite(center_of_mass_height_m) else 0.78
	# Positive deceleration means braking while moving forward and transfers
	# normal load to the front axle; acceleration transfers it rearward.
	var transfer_fraction := safe_deceleration * safe_height / (wheelbase * 9.81)
	var dynamic_front_fraction := clampf(static_front_fraction + transfer_fraction, 0.1, 0.9)
	return dynamic_front_fraction if front_axle else 1.0 - dynamic_front_fraction

static func calculate_dynamic_wheel_load_fraction(center_z: float, front_axle_z: float, rear_axle_z: float, longitudinal_deceleration_mps2: float, lateral_acceleration_mps2: float, center_of_mass_height_m: float, track_width_m: float, front_axle: bool, left_wheel: bool) -> float:
	var axle_fraction := calculate_dynamic_axle_load_fraction(center_z, front_axle_z, rear_axle_z, longitudinal_deceleration_mps2, center_of_mass_height_m, front_axle)
	var safe_track := track_width_m if is_finite(track_width_m) and track_width_m > 0.1 else 2.24
	var safe_lateral := clampf(lateral_acceleration_mps2, -9.81, 9.81) if is_finite(lateral_acceleration_mps2) else 0.0
	var safe_height := clampf(center_of_mass_height_m, 0.1, 4.0) if is_finite(center_of_mass_height_m) else 0.78
	# Positive rightward chassis acceleration shifts normal load to the left wheels.
	var left_fraction := clampf(0.5 + safe_lateral * safe_height / (safe_track * 9.81), 0.1, 0.9)
	var side_fraction := left_fraction if left_wheel else 1.0 - left_fraction
	return axle_fraction * side_fraction

func _update_cargo_visual() -> void:
	if not is_instance_valid(cargo_visual_root):
		return
	if is_instance_valid(cargo_visual):
		cargo_visual.visible = catalog_profile_type in ["container", "lowbed", "tanker"]
	for child in cargo_visual_root.get_children():
		child.queue_free()
	var load_ratio := clampf(cargo_mass_kg / maxf(max_cargo_mass_kg, 1.0), 0.0, 1.0)
	if catalog_profile_type in ["container", "tanker"]:
		for strap in cargo_straps:
			strap.visible = false
		return
	if cargo_mass_kg > 0.0:
		var normalized_type := cargo_type.to_lower()
		if normalized_type.contains("steel") or normalized_type.contains("coil"):
			_build_steel_coil_cargo()
		elif normalized_type.contains("cement") or normalized_type.contains("food"):
			_build_bag_cargo(load_ratio)
		else:
			_build_box_cargo(load_ratio)
	var strap_height := 2.30 if load_ratio > 0.42 or cargo_type.to_lower().contains("steel") or cargo_type.to_lower().contains("coil") else 1.72
	for strap in cargo_straps:
		strap.visible = cargo_mass_kg > 0.0
		strap.position.y = strap_height


static func calculate_trailer_brake_load_bias(trailer_mass_kg: float, tractor_mass_kg: float, load_gain: float = 0.28) -> float:
	var safe_trailer_mass := maxf(trailer_mass_kg, 0.0) if is_finite(trailer_mass_kg) else 0.0
	var safe_tractor_mass := maxf(tractor_mass_kg, 100.0) if is_finite(tractor_mass_kg) else 7200.0
	var safe_gain := clampf(load_gain, 0.0, 0.6) if is_finite(load_gain) else 0.28
	var gross_ratio := safe_trailer_mass / safe_tractor_mass
	return clampf(0.88 + gross_ratio * safe_gain, 0.88, 1.18)

static func calculate_trailer_brake_force(trailer_mass_kg: float, horizontal_velocity: Vector3, requested_deceleration_mps2: float, friction_coefficient: float, brake_input: float, support_up: Vector3 = Vector3.UP) -> Vector3:
	var safe_mass := maxf(trailer_mass_kg, 0.0) if is_finite(trailer_mass_kg) else 0.0
	var safe_deceleration := maxf(requested_deceleration_mps2, 0.0) if is_finite(requested_deceleration_mps2) else 0.0
	var safe_friction := clampf(friction_coefficient, 0.0, 2.0) if is_finite(friction_coefficient) else 0.0
	var safe_input := clampf(brake_input, 0.0, 1.0) if is_finite(brake_input) else 0.0
	if not horizontal_velocity.is_finite() or not support_up.is_finite():
		return Vector3.ZERO
	var safe_up := support_up.normalized() if support_up.length_squared() > 0.0001 else Vector3.UP
	# Brake only the velocity tangent to the trailer support plane. This keeps
	# the force aligned on banked roads and grades instead of flattening it to
	# world X/Z and adding an artificial sideways or vertical component.
	var velocity := horizontal_velocity - safe_up * horizontal_velocity.dot(safe_up)
	if safe_mass <= 0.0 or not velocity.is_finite() or velocity.length_squared() <= 0.0001 or safe_input <= 0.0:
		return Vector3.ZERO
	var deceleration := minf(safe_deceleration, safe_friction * 9.81) * safe_input
	return -velocity.normalized() * safe_mass * deceleration

static func calculate_suspension_ray(anchor_world: Vector3, chassis_up: Vector3, rest_length: float, travel: float) -> Dictionary:
	var safe_anchor := anchor_world
	if not is_finite(anchor_world.x) or not is_finite(anchor_world.y) or not is_finite(anchor_world.z):
		safe_anchor = Vector3.ZERO
	var safe_up := chassis_up
	if not is_finite(chassis_up.x) or not is_finite(chassis_up.y) or not is_finite(chassis_up.z):
		safe_up = Vector3.UP
	var axis := safe_up.normalized() if safe_up.length_squared() > 0.0001 else Vector3.UP
	var safe_rest := sanitize_trailer_value(rest_length, 0.48, 0.1, 1.5)
	var safe_travel := sanitize_trailer_value(travel, 0.28, 0.05, 0.8)
	return {
		"axis": axis,
		"start": safe_anchor + axis * 0.12,
		"end": safe_anchor - axis * (safe_rest + safe_travel)
	}


static func calculate_suspension_compression(ray_start: Vector3, hit_position: Vector3, rest_length: float, travel: float, ray_origin_offset: float = 0.12) -> float:
	if not is_finite(ray_start.x) or not is_finite(ray_start.y) or not is_finite(ray_start.z):
		return 0.0
	if not is_finite(hit_position.x) or not is_finite(hit_position.y) or not is_finite(hit_position.z):
		return 0.0
	var safe_rest := sanitize_trailer_value(rest_length, 0.48, 0.1, 1.5)
	var safe_travel := sanitize_trailer_value(travel, 0.28, 0.05, 0.8)
	var safe_offset := sanitize_trailer_value(ray_origin_offset, 0.12, 0.0, 0.5)
	var hit_distance := ray_start.distance_to(hit_position)
	if not is_finite(hit_distance):
		return 0.0
	# The ray starts above the wheel anchor, so the anchor-to-contact distance
	# is the measured ray distance minus that upward origin offset.
	var current_length := maxf(0.0, hit_distance - safe_offset)
	return clampf(safe_rest - current_length, 0.0, safe_travel)

static func calculate_suspension_support_alignment(surface_normal: Vector3, suspension_axis: Vector3) -> float:
	if not is_finite(surface_normal.x) or not is_finite(surface_normal.y) or not is_finite(surface_normal.z):
		return 0.0
	if not is_finite(suspension_axis.x) or not is_finite(suspension_axis.y) or not is_finite(suspension_axis.z):
		return 0.0
	if surface_normal.length_squared() < 0.000001 or suspension_axis.length_squared() < 0.000001:
		return 0.0
	var safe_normal := surface_normal.normalized()
	var safe_axis := suspension_axis.normalized()
	var alignment := safe_normal.dot(safe_axis)
	return clampf(alignment, -1.0, 1.0) if is_finite(alignment) else 0.0

static func calculate_axle_suspension_force(sprung_mass_kg: float, spring_rate_n_m: float, damping_n_s_m: float, compression_m: float, vertical_velocity_m_s: float) -> float:
	var safe_mass := maxf(sprung_mass_kg, 0.0) if is_finite(sprung_mass_kg) else 0.0
	var safe_rate := maxf(spring_rate_n_m, 0.0) if is_finite(spring_rate_n_m) else 0.0
	var safe_damping := maxf(damping_n_s_m, 0.0) if is_finite(damping_n_s_m) else 0.0
	var safe_compression := maxf(compression_m, 0.0) if is_finite(compression_m) else 0.0
	var safe_velocity := vertical_velocity_m_s if is_finite(vertical_velocity_m_s) else 0.0
	var static_wheel_load := safe_mass * 9.81
	var damping_force := -safe_velocity * safe_damping
	# Spring compression represents the supported wheel load. Adding the full
	# static load again would double-count gravity at the static ride height.
	# Damping opposes vertical movement while the support floor prevents a
	# transient negative force from pulling the wheel into the ground.
	return clampf(maxf(static_wheel_load, safe_compression * safe_rate + damping_force), static_wheel_load * 0.15, static_wheel_load * 2.5)

static func calculate_wheel_rotation(local_forward_speed: float, delta: float, wheel_radius: float = 0.48) -> float:
	if not is_finite(local_forward_speed) or not is_finite(delta) or not is_finite(wheel_radius):
		return 0.0
	if delta <= 0.0 or wheel_radius <= 0.05:
		return 0.0
	return -local_forward_speed / wheel_radius * minf(delta, 0.1)

static func sanitize_trailer_value(value: float, fallback: float, minimum: float, maximum: float) -> float:
	if not is_finite(value):
		return fallback
	return clampf(value, minimum, maximum)

static func resolve_brake_input(external_input: float, service_input: float, handbrake_pressed: bool) -> float:
	if handbrake_pressed:
		return 1.0
	var safe_external := clampf(external_input, 0.0, 1.0) if is_finite(external_input) else 0.0
	var safe_service := clampf(service_input, 0.0, 1.0) if is_finite(service_input) else 0.0
	return maxf(safe_external, safe_service)
