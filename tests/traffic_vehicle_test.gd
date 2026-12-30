extends SceneTree

func _initialize() -> void:
	var traffic_script = load("res://scripts/traffic_vehicle.gd")
	assert(traffic_script != null, "Traffic vehicle script must load")
	assert(traffic_script.sanitize_travel_direction(Vector3.ZERO) == Vector3(0.0, 0.0, -1.0), "Zero direction must use a safe forward default")
	assert(traffic_script.sanitize_travel_direction(Vector3(INF, 0.0, 0.0)) == Vector3(0.0, 0.0, -1.0), "Non-finite direction must use a safe default")
	var normalized: Vector3 = traffic_script.sanitize_travel_direction(Vector3(0.0, 0.0, -5.0))
	assert(normalized.is_equal_approx(Vector3(0.0, 0.0, -1.0)), "Valid direction must be normalized")
	assert(traffic_script.sanitize_traffic_value(NAN, 52.0, 0.0, 140.0) == 52.0, "Non-finite traffic values must use fallback")
	assert(traffic_script.sanitize_traffic_value(-20.0, 52.0, 0.0, 140.0) == 0.0, "Negative traffic speed must be clamped")
	assert(traffic_script.sanitize_traffic_value(250.0, 52.0, 0.0, 140.0) == 140.0, "Traffic speed must be capped")
	print("TRAFFIC_VEHICLE_TESTS_PASSED: spawn parameter and direction validation")
	quit(0)
