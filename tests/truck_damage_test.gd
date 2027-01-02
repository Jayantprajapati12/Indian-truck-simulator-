extends SceneTree

func _initialize() -> void:
	var truck_script = load("res://scripts/truck_controller.gd")
	assert(truck_script != null, "Truck controller script must load")
	var truck = truck_script.new()

	var invalid_hit: float = truck.apply_collision_damage(NAN)
	assert(is_zero_approx(invalid_hit), "Non-finite impact speed must be ignored")
	assert(is_zero_approx(truck.collision_damage), "Invalid impact telemetry must not alter saved damage")
	var infinite_hit: float = truck.apply_collision_damage(INF)
	assert(is_zero_approx(infinite_hit), "Infinite impact speed must be ignored")
	var tiny_bump: float = truck.apply_collision_damage(18.0)
	assert(is_zero_approx(tiny_bump), "Impacts below the threshold must cause no damage")
	assert(is_zero_approx(truck.collision_damage), "Small bumps must not accumulate damage")

	var city_speed_hit: float = truck.apply_collision_damage(60.0)
	assert(city_speed_hit > 0.0 and city_speed_hit < 1.0, "A 60 km/h impact must cause less than one percent damage")
	assert(truck.engine_running, "A normal collision must not stall the engine")

	var maximum_hit: float = truck.apply_collision_damage(120.0)
	assert(is_equal_approx(maximum_hit, 2.5), "A capped 120 km/h impact must add no more than 2.5 percent")
	assert(truck.collision_damage < 4.0, "A single high-speed impact must remain mild")

	for i in range(20):
		truck.apply_collision_damage(120.0)
	assert(is_equal_approx(truck.collision_damage, 25.0), "Accumulated collision condition loss must be capped at 25 percent")
	assert(truck.engine_running, "Repeated collision damage must not automatically shut down the engine")

	truck.repair_collision_damage()
	assert(is_zero_approx(truck.collision_damage), "Workshop crash repair must clear accumulated collision damage")
	truck.free()

	print("TRUCK_DAMAGE_TESTS_PASSED: low-speed immunity, mild impact damage, no collision stall, 25 percent cumulative cap and repair")
	quit(0)
