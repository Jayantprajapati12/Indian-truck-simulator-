extends SceneTree

func _initialize() -> void:
	var main_script = load("res://scripts/main.gd")
	assert(main_script != null, "Main scene script must load")
	assert(main_script.next_camera_mode(0) == 1, "Chase camera must switch to cabin camera")
	assert(main_script.next_camera_mode(1) == 2, "Cabin camera must switch to bonnet camera")
	assert(main_script.next_camera_mode(2) == 0, "Bonnet camera must cycle back to chase camera")
	assert(main_script.next_camera_mode(-1) == 0, "Invalid negative camera mode must normalize to chase camera")
	print("CAMERA_MODE_TESTS_PASSED: chase, cabin and bonnet camera cycle")
	quit(0)
