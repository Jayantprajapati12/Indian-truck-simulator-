extends SceneTree

func _initialize() -> void:
	var traffic_script = load("res://scripts/traffic_vehicle.gd")
	assert(traffic_script != null, "Traffic vehicle script must load")
	var safe_speed: float = traffic_script.calculate_signal_approach_speed(25.0, 6.5)
	assert(safe_speed > 0.0 and safe_speed < 20.0, "Traffic should approach a red light at a controlled speed")
	assert(is_zero_approx(traffic_script.calculate_signal_approach_speed(5.5, 6.5)), "Traffic must stop at the stop line")
	assert(is_zero_approx(traffic_script.calculate_signal_approach_speed(2.0, 6.5)), "Traffic must not creep beyond the stop line")
	assert(is_zero_approx(traffic_script.calculate_signal_approach_speed(30.0, 0.0)), "Zero braking must not create a false approach speed")
	assert(traffic_script.should_recycle_traffic(156.0), "Traffic far behind the player should recycle")
	assert(traffic_script.should_recycle_traffic(-921.0), "Traffic beyond the forward corridor should recycle")
	assert(not traffic_script.should_recycle_traffic(-250.0), "Traffic inside the active corridor must remain")
	print("TRAFFIC_SIGNAL_TESTS_PASSED: controlled signal approach, full stop and bounded traffic recycling")
	quit(0)
