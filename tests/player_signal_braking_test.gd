extends SceneTree

func _initialize() -> void:
	var truck_script = load("res://scripts/truck_controller.gd")
	assert(truck_script != null, "Truck controller script must load")
	assert(is_zero_approx(truck_script.calculate_signal_brake_input(30.0, 100.0, 6.0)), "A distant signal must not request braking")
	assert(truck_script.calculate_signal_brake_input(60.0, 20.0, 6.0) > 0.0, "A close red signal must request braking")
	assert(truck_script.calculate_signal_brake_input(30.0, 4.0, 6.0) > 0.9, "A truck at the stop line must brake strongly")
	assert(is_zero_approx(truck_script.calculate_signal_brake_input(0.0, 4.0, 6.0)), "A stationary truck must not receive a braking command")
	print("PLAYER_SIGNAL_BRAKING_TESTS_PASSED: distance-aware red/amber braking")
	quit(0)
