extends SceneTree

func _initialize() -> void:
	var main_script = load("res://scripts/main.gd")
	assert(main_script != null, "Main scene script must load")
	for mode in range(7):
		assert(main_script.next_camera_mode(mode) == (mode + 1) % 7, "Camera cycle must include all seven views")
	assert(main_script.next_camera_mode(-1) == 0, "Invalid negative camera mode must normalize to exterior orbit")
	assert(main_script.next_camera_mode(6) == 0, "Final cinematic view must cycle back to exterior orbit")
	print("CAMERA_MODE_TESTS_PASSED: seven perspectives and wraparound")
	quit(0)
