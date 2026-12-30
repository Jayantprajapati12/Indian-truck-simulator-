extends SceneTree

func _initialize() -> void:
	var career_script = load("res://scripts/career_manager.gd")
	assert(career_script != null, "Career manager script must load")
	assert(career_script.is_delivery_stop_ready(0.0), "A stationary truck can unload")
	assert(career_script.is_delivery_stop_ready(1.5), "A slow truck within the unloading threshold can unload")
	assert(not career_script.is_delivery_stop_ready(2.1), "A moving truck must stop before unloading")
	assert(not career_script.is_delivery_stop_ready(-12.0), "A reversing truck must stop before unloading")
	print("DELIVERY_UNLOAD_TESTS_PASSED: unloading requires a stationary truck")
	quit(0)
