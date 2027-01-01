extends SceneTree

func _initialize() -> void:
	var trailer_script = load("res://scripts/trailer_controller.gd")
	assert(trailer_script != null, "Trailer controller script must load")

	var static_support: float = trailer_script.calculate_axle_suspension_force(2500.0, 520000.0, 68000.0, 0.0, 0.0)
	var compressed_support: float = trailer_script.calculate_axle_suspension_force(2500.0, 520000.0, 68000.0, 0.10, 0.0)
	var upward_damped_support: float = trailer_script.calculate_axle_suspension_force(2500.0, 520000.0, 68000.0, 0.10, 0.5)
	assert(static_support > 2500.0 * 9.81 * 0.9, "Each contacted axle must carry static sprung load at rest")
	assert(compressed_support > static_support, "Bump compression must increase suspension support")
	assert(upward_damped_support < compressed_support, "Upward suspension velocity must reduce damping support")

	var banked_ray: Dictionary = trailer_script.calculate_suspension_ray(Vector3(4.0, 2.0, -8.0), Vector3(0.0, 0.8, 0.6), 0.48, 0.28)
	var expected_axis := Vector3(0.0, 0.8, 0.6).normalized()
	var banked_axis: Vector3 = banked_ray["axis"]
	var banked_start: Vector3 = banked_ray["start"]
	var banked_end: Vector3 = banked_ray["end"]
	assert(banked_axis.is_equal_approx(expected_axis), "Suspension ray must follow the chassis-up axis on a banked road")
	assert(banked_start.is_equal_approx(Vector3(4.0, 2.0, -8.0) + expected_axis * 0.12), "Suspension ray must begin slightly above the wheel anchor")
	assert(banked_end.is_equal_approx(Vector3(4.0, 2.0, -8.0) - expected_axis * 0.76), "Suspension ray must cover rest length and travel along chassis axis")

	var bounded_ray: Dictionary = trailer_script.calculate_suspension_ray(Vector3.ZERO, Vector3.UP, 99.0, 99.0)
	assert(bounded_ray["end"].is_equal_approx(Vector3(0.0, -2.3, 0.0)), "Suspension ray lengths must use the same safe limits as suspension compression")
	var invalid_ray: Dictionary = trailer_script.calculate_suspension_ray(Vector3(INF, 0.0, 0.0), Vector3.ZERO, NAN, INF)
	assert(invalid_ray["start"].is_equal_approx(Vector3(0.0, 0.12, 0.0)), "Invalid anchor and axis values must use safe ray defaults")
	assert(invalid_ray["end"].is_equal_approx(Vector3(0.0, -0.76, 0.0)), "Invalid suspension dimensions must use configured safe defaults")

	assert(trailer_script.calculate_axle_suspension_force(2500.0, 520000.0, 68000.0, 0.0, 100.0) >= 2500.0 * 9.81 * 0.15, "Suspension support must retain a safe lower bound")
	var brake_force: Vector3 = trailer_script.calculate_trailer_brake_force(12000.0, Vector3(0.0, 0.0, -10.0), 3.8, 0.62, 1.0)
	assert(brake_force.z > 0.0, "Trailer service brakes must oppose forward travel")
	assert(trailer_script.calculate_trailer_brake_force(12000.0, Vector3.ZERO, 3.8, 0.62, 1.0) == Vector3.ZERO, "Stationary trailer must not receive rolling brake force")
	var light_trailer_bias: float = trailer_script.calculate_trailer_brake_load_bias(8000.0, 12000.0)
	var heavy_trailer_bias: float = trailer_script.calculate_trailer_brake_load_bias(24000.0, 12000.0)
	assert(heavy_trailer_bias > light_trailer_bias, "Heavier trailer combinations must receive a stronger proportional trailer brake command")
	assert(light_trailer_bias >= 0.88 and heavy_trailer_bias <= 1.18, "Trailer brake load bias must remain within stable tuning limits")
	assert(trailer_script.calculate_trailer_brake_load_bias(24000.0, 0.0) <= 1.18, "Invalid tractor mass must use a safe bounded brake bias")

	var empty_com: float = trailer_script.calculate_loaded_center_of_mass_y(5200.0, 0.0)
	var loaded_com: float = trailer_script.calculate_loaded_center_of_mass_y(5200.0, 30000.0)
	assert(loaded_com > empty_com, "Raised cargo mass must raise the combined trailer centre of mass")
	print("TRAILER_PHYSICS_TESTS_DEFINED: static support, bump response, damping, brakes and loaded centre of mass")
	quit(0)
