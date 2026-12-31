extends SceneTree

func _initialize() -> void:
	var truck_script = load("res://scripts/truck_controller.gd")
	assert(truck_script != null, "Truck controller script must load")
	assert(is_equal_approx(truck_script.calculate_vehicle_mass_kg(7200.0, 12000.0), 19200.0), "Truck mass must combine valid chassis and cargo masses")
	assert(is_equal_approx(truck_script.calculate_vehicle_mass_kg(NAN, 12000.0), 19200.0), "Invalid base mass must use the safe chassis default")
	assert(is_equal_approx(truck_script.calculate_vehicle_mass_kg(7200.0, NAN), 7200.0), "Invalid cargo mass must safely become zero")
	assert(is_equal_approx(truck_script.calculate_vehicle_mass_kg(INF, INF), 7200.0), "Infinite mass inputs must not contaminate vehicle physics")
	assert(is_equal_approx(truck_script.calculate_vehicle_mass_kg(-500.0, -100.0), 2500.0), "Negative mass inputs must clamp to safe minimums")
	assert(is_equal_approx(truck_script.calculate_vehicle_mass_kg(50000.0, 90000.0), 70000.0), "Excessive chassis and cargo mass must be bounded")
	var truck = truck_script.new()
	truck.base_mass_kg = 7200.0
	truck.set_cargo_mass(NAN)
	assert(is_equal_approx(truck.cargo_mass_kg, 0.0), "Cargo setter must reject NaN before updating rigid-body mass")
	assert(is_equal_approx(truck.mass, 7200.0), "Rigid-body mass must remain finite after invalid cargo input")
	truck.free()
	print("TRUCK_MASS_SAFETY_TESTS_PASSED")
	quit(0)
