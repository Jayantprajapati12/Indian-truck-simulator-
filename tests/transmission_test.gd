extends SceneTree

func _initialize() -> void:
	var truck_script = load("res://scripts/truck_controller.gd")
	assert(truck_script != null, "Truck controller script must load")
	assert(truck_script.clamp_gear_index(1, 6) == 1, "First gear must remain valid")
	assert(truck_script.clamp_gear_index(6, 6) == 6, "Highest gear must remain valid")
	assert(truck_script.clamp_gear_index(12, 6) == 6, "Out-of-range saved gears must clamp to the available gear count")
	assert(truck_script.clamp_gear_index(0, 6) == 1, "Zero gear must clamp to first gear")
	assert(truck_script.clamp_gear_index(4, 0) == 1, "Empty gearboxes must safely fall back to first gear")
	var invalid_ratios: Array[float] = [3.8, -1.0, INF, 0.0, 0.88]
	var safe_ratios: Array[float] = truck_script.sanitize_gear_ratios(invalid_ratios)
	assert(safe_ratios == [3.8, 1.0, 1.0, 1.0, 0.88], "Invalid gear ratios must be replaced with safe positive values")
	var empty_ratios: Array[float] = []
	var default_ratios: Array[float] = truck_script.sanitize_gear_ratios(empty_ratios)
	assert(default_ratios.size() == 6 and is_equal_approx(default_ratios[0], 3.8), "Empty gearbox definitions must restore the default six-speed ratios")
	print("TRANSMISSION_TESTS_PASSED: gear index bounds, ratio validation and empty gearbox fallback")
	quit(0)
