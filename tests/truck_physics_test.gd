extends SceneTree

func _initialize() -> void:
	var truck_script = load("res://scripts/truck_controller.gd")
	assert(truck_script != null, "Truck controller script must load")
	assert(is_equal_approx(truck_script.calculate_speed_scaled_steering_limit(0.42, 0.0, 0.42), 0.42), "Full steering authority must remain available at parking speed")
	assert(is_equal_approx(truck_script.calculate_speed_scaled_steering_limit(0.42, 27.78, 0.42), 0.1764), "Steering angle must reduce at 100 km/h")
	assert(is_equal_approx(truck_script.calculate_speed_scaled_steering_limit(0.42, -27.78, 0.42), 0.1764), "Steering fade must use absolute vehicle speed")
	assert(absf(truck_script.calculate_aerodynamic_drag_force(20.0, 5.8) - 1421.0) < 0.1, "Aerodynamic drag must follow the quadratic speed law")
	assert(is_equal_approx(truck_script.calculate_aerodynamic_drag_force(0.0, 5.8), 0.0), "Aerodynamic drag must be zero while stationary")
	assert(absf(truck_script.calculate_rolling_resistance_force(10000.0, 0.012) - 1177.2) < 0.1, "Rolling resistance must scale with gross vehicle mass")
	assert(is_equal_approx(truck_script.calculate_rolling_resistance_force(10000.0, -1.0), 0.0), "Negative rolling resistance coefficients must be rejected")
	var truck = truck_script.new()
	truck.set_road_surface("Pothole", 0.62, 0.35)
	assert(is_equal_approx(truck.target_friction_slip, 0.62), "Pothole surface must reduce tyre grip")
	assert(is_equal_approx(truck.target_suspension_scale, 0.35), "Pothole contact must apply the deep-impact suspension profile")
	truck.free()
	print("TRUCK_PHYSICS_TESTS_PASSED: speed-sensitive steering, aerodynamic drag and rolling resistance")
	quit(0)
