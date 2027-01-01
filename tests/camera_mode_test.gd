extends SceneTree

func _initialize() -> void:
	var main_script = load("res://scripts/main.gd")
	assert(main_script != null, "Main scene script must load")
	for mode in range(7):
		assert(main_script.next_camera_mode(mode) == (mode + 1) % 7, "Camera cycle must include all seven views")
	assert(main_script.next_camera_mode(-1) == 0, "Invalid negative camera mode must normalize to exterior orbit")
	assert(main_script.next_camera_mode(6) == 0, "Final cinematic view must cycle back to exterior orbit")
	assert(is_equal_approx(main_script.calculate_cabin_look_yaw(0.0, 100.0), deg_to_rad(-34.377)), "Right swipe must glance left")
	assert(is_equal_approx(main_script.calculate_cabin_look_yaw(0.0, -100.0), deg_to_rad(34.377)), "Left swipe must glance right")
	assert(is_equal_approx(main_script.calculate_cabin_look_yaw(deg_to_rad(70.0), -100.0), deg_to_rad(72.0)), "Cabin glance must clamp to safe side angle")
	print("CAMERA_MODE_TESTS_PASSED: seven perspectives and wraparound")
	quit(0)
