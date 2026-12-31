extends SceneTree

func _initialize() -> void:
	var trailer_script = load("res://scripts/trailer_controller.gd")
	assert(trailer_script != null, "Trailer controller script must load")

	var static_support := trailer_script.calculate_axle_suspension_force(2500.0, 520000.0, 68000.0, 0.0, 0.0)
	var compressed_support := trailer_script.calculate_axle_suspension_force(2500.0, 520000.0, 68000.0, 0.10, 0.0)
	var upward_damped_support := trailer_script.calculate_axle_suspension_force(2500.0, 520000.0, 68000.0, 0.10, 0.5)
	assert(static_support > 2500.0 * 9.81 * 0.9, "Each contacted axle must carry static sprung load at rest")
	assert(compressed_support > static_support, "Bump compression must increase suspension support")
	assert(upward_damped_support < compressed_support, "Upward suspension velocity must reduce damping support")
	assert(trailer_script.calculate_axle_suspension_force(2500.0, 520000.0, 68000.0, 0.0, 100.0) >= 2500.0 * 9.81 * 0.15, "Suspension support must retain a safe lower bound")

	var brake_force: Vector3 = trailer_script.calculate_trailer_brake_force(12000.0, Vector3(0.0, 0.0, -10.0), 3.8, 0.62, 1.0)
	assert(brake_force.z > 0.0, "Trailer service brakes must oppose forward travel")
	assert(trailer_script.calculate_trailer_brake_force(12000.0, Vector3.ZERO, 3.8, 0.62, 1.0) == Vector3.ZERO, "Stationary trailer must not receive rolling brake force")

	var empty_com := trailer_script.calculate_loaded_center_of_mass_y(5200.0, 0.0)
	var loaded_com := trailer_script.calculate_loaded_center_of_mass_y(5200.0, 30000.0)
	assert(loaded_com > empty_com, "Raised cargo mass must raise the combined trailer centre of mass")
	print("TRAILER_PHYSICS_TESTS_DEFINED: static support, bump response, damping, brakes and loaded centre of mass")
	quit(0)
