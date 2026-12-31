extends SceneTree

func _initialize() -> void:
	var trailer_script = load("res://scripts/trailer_controller.gd")
	assert(trailer_script != null, "Trailer controller script must load")
	assert(trailer_script.sanitize_trailer_value(NAN, 5200.0, 100.0, 100000.0) == 5200.0, "Invalid trailer mass must use a safe fallback")
	assert(trailer_script.sanitize_trailer_value(-10.0, 0.0, 0.0, 35000.0) == 0.0, "Negative cargo mass must be rejected")
	assert(trailer_script.sanitize_trailer_value(50000.0, 0.0, 0.0, 35000.0) == 35000.0, "Cargo mass must respect trailer capacity")
	assert(trailer_script.resolve_brake_input(0.0, 0.0, false) == 0.0, "Released brakes must produce zero trailer brake input")
	assert(trailer_script.resolve_brake_input(0.0, 0.65, false) == 0.65, "Service brake must reach trailer")
	assert(trailer_script.resolve_brake_input(0.4, 0.65, false) == 0.65, "Trailer must use the strongest brake source")
	assert(trailer_script.resolve_brake_input(0.2, 0.1, true) == 1.0, "Handbrake must fully engage trailer brakes")
	assert(trailer_script.resolve_brake_input(NAN, 0.0, false) == 0.0, "Invalid brake input must not contaminate physics")
	assert(is_equal_approx(trailer_script.sanitize_trailer_value(35000.0, 0.0, 0.0, 35000.0), 35000.0), "Full trailer payload must remain on the trailer body, not be added again to the tractor")
	print("TRAILER_CONTROLLER_TESTS_PASSED: cargo bounds and brake input resolution")
	quit(0)
