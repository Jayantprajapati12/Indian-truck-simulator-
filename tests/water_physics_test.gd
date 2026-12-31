extends SceneTree

func _initialize() -> void:
	var truck_script = load("res://scripts/truck_controller.gd")
	assert(truck_script != null, "Truck controller script must load")
	assert(is_equal_approx(truck_script.get_water_drag_factor("Flooded road"), 0.72), "Flooded roads must apply stronger water resistance")
	assert(is_equal_approx(truck_script.get_water_drag_factor("River ford water"), 0.62), "River fords must apply shallow-water resistance and spray feedback")
	assert(is_equal_approx(truck_script.get_water_drag_factor("Wet mud"), 0.28), "Wet mud must apply moderate rolling resistance")
	assert(is_equal_approx(truck_script.get_water_drag_factor("Puddle water"), 0.44), "Rain puddles must add tyre drag while crossed")
	assert(is_zero_approx(truck_script.get_water_drag_factor("Asphalt")), "Dry asphalt must not apply water drag")
	assert(is_zero_approx(truck_script.get_water_drag_factor("Loose gravel")), "Loose gravel must not apply water drag")
	print("WATER_PHYSICS_TESTS_PASSED: flooded-road drag, wet-mud drag and dry-surface behaviour")
	quit(0)
