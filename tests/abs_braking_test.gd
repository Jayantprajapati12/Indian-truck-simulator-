extends SceneTree

func _initialize() -> void:
	var truck_script = load("res://scripts/truck_controller.gd")
	assert(truck_script != null, "Truck controller must load")
	assert(absf(truck_script.calculate_abs_brake_scale(1.0) - 1.0) < 0.001, "Normal tyre grip must preserve full brake pressure")
	assert(truck_script.calculate_abs_brake_scale(0.1) < truck_script.calculate_abs_brake_scale(0.4), "ABS must reduce pressure further as wheel skid increases")
	assert(truck_script.calculate_abs_brake_scale(0.0) >= 0.35, "ABS must retain controlled minimum brake pressure")
	assert(truck_script.calculate_abs_brake_scale(NAN) == 1.0, "Invalid skid information must not disable braking")
	print("ABS_BRAKING_TESTS_PASSED: skid-aware brake pressure")
	quit(0)
