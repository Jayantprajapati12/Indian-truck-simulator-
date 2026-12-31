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
	assert(is_equal_approx(traffic_script.calculate_lateral_velocity(2.4, 3.1, 1.4), 0.98), "Lane correction must use a bounded lateral velocity")
	assert(is_equal_approx(traffic_script.calculate_lateral_velocity(2.4, 20.0, 1.4), 2.8), "Lane correction must cap lateral speed")
	assert(is_equal_approx(traffic_script.calculate_lateral_velocity(2.4, 3.1, NAN), 0.98), "Invalid response must use a safe fallback")
	assert(is_equal_approx(traffic_script.calculate_following_gap(2.0), 7.0), "Low speed following gap must retain a safe minimum")
	assert(is_equal_approx(traffic_script.calculate_following_gap(20.0), 28.0), "High speed following gap must increase with speed")
	assert(is_equal_approx(traffic_script.calculate_obstacle_safe_speed(30.0, 6.5, 10.0, 4.0, 12.0), sqrt(2.0 * 6.5 * 16.0)), "Player-truck braking must preserve the larger safety envelope")
	assert(is_equal_approx(traffic_script.calculate_obstacle_safe_speed(8.0, 6.5, 10.0, 4.0, 12.0), 0.0), "Traffic must stop when already inside the player safety gap")
	var recycled_vehicle = traffic_script.new()
	recycled_vehicle._avoidance_offset = 0.72
	recycled_vehicle._lane_change_cooldown = 1.4
	recycled_vehicle.reset_traffic_lane(-2.4)
	assert(is_equal_approx(recycled_vehicle.lane_center_x, -2.4), "Recycled vehicle must adopt its new lane")
	assert(is_equal_approx(recycled_vehicle._base_lane_x, -2.4), "Recycled vehicle base lane must be reset")
	assert(is_equal_approx(recycled_vehicle._avoidance_offset, 0.0), "Recycled vehicle must clear old avoidance offset")
	assert(is_equal_approx(recycled_vehicle._lane_change_cooldown, 0.0), "Recycled vehicle must clear old lane-change cooldown")
	recycled_vehicle.free()
	var horn_vehicle = traffic_script.new()
	horn_vehicle.global_position = Vector3.ZERO
	horn_vehicle.travel_direction = Vector3(0.0, 0.0, -1.0)
	horn_vehicle.request_yield_to_player_horn(Vector3(0.0, 0.0, 24.0))
	assert(horn_vehicle._horn_yield_requested, "A nearby following vehicle horn must request a safe yield")
	horn_vehicle._horn_yield_requested = false
	horn_vehicle.request_yield_to_player_horn(Vector3(0.0, 0.0, 60.0))
	assert(not horn_vehicle._horn_yield_requested, "Distant horns must not trigger a yield")
	horn_vehicle.free()
	print("TRAFFIC_VEHICLE_TESTS_PASSED: spawn, direction and collision-aware lane correction validation")
	quit(0)
