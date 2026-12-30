extends SceneTree

func _initialize() -> void:
	var truck_script = load("res://scripts/truck_controller.gd")
	assert(truck_script != null, "Truck controller script must load")
	assert(truck_script.clamp_gear_index(1, 6) == 1, "First gear must remain valid")
	assert(truck_script.clamp_gear_index(6, 6) == 6, "Highest gear must remain valid")
	assert(truck_script.clamp_gear_index(12, 6) == 6, "Out-of-range saved gears must clamp to the available gear count")
	assert(truck_script.clamp_gear_index(0, 6) == 1, "Zero gear must clamp to first gear")
	assert(truck_script.clamp_gear_index(4, 0) == 1, "Empty gearboxes must safely fall back to first gear")
	print("TRANSMISSION_TESTS_PASSED: gear index bounds and empty gearbox fallback")
	quit(0)
