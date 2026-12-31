extends SceneTree

func _initialize() -> void:
	var truck_script = load("res://scripts/truck_controller.gd")
	assert(truck_script != null, "Truck controller must load")
	var idle_torque: float = truck_script.diesel_torque_multiplier(0.0)
	var peak_band_torque: float = truck_script.diesel_torque_multiplier(0.42)
	var redline_torque: float = truck_script.diesel_torque_multiplier(1.0)
	assert(idle_torque < peak_band_torque, "Diesel torque must rise from idle into its low/mid RPM torque band")
	assert(peak_band_torque > redline_torque, "Diesel torque must fall toward the redline")
	assert(absf(peak_band_torque - 1.0) < 0.01, "Diesel torque curve must reach rated peak torque")
	assert(truck_script.diesel_torque_multiplier(NAN) >= 0.0, "Invalid RPM must not produce invalid torque")
	print("DIESEL_TORQUE_LOAD_TESTS_PASSED: low-mid torque band and safe input")
	quit(0)
