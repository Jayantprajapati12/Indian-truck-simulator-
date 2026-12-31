extends SceneTree

func _initialize() -> void:
	var truck_script = load("res://scripts/truck_controller.gd")
	assert(truck_script != null, "Truck controller must load")
	var front_rate: float = truck_script.calculate_wheel_spring_rate_n_per_mm(7200.0, 0.38, 2, 0.14)
	var rear_rate: float = truck_script.calculate_wheel_spring_rate_n_per_mm(7200.0, 0.62, 2, 0.14)
	assert(front_rate > 90.0 and front_rate < 120.0, "Front spring rate must support the expected static axle load")
	assert(rear_rate > 140.0 and rear_rate < 180.0, "Rear spring rate must support the expected static axle load")
	var heavier_rate: float = truck_script.calculate_wheel_spring_rate_n_per_mm(12000.0, 0.62, 2, 0.14)
	assert(heavier_rate > rear_rate, "Spring rate must rise with vehicle mass when target ride height is unchanged")
	var six_wheel_rate: float = truck_script.calculate_wheel_spring_rate_n_per_mm(12000.0, 0.62, 4, 0.14)
	assert(six_wheel_rate < heavier_rate, "Rear load must be shared across additional wheels")
	print("LOADED_SUSPENSION_TESTS_PASSED: front/rear axle load and 4/6-wheel load sharing")
	quit(0)
