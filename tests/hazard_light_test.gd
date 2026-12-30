extends SceneTree

func _initialize() -> void:
	var truck_script = load("res://scripts/truck_controller.gd")
	assert(truck_script != null, "Truck controller script must load")
	var truck = truck_script.new()
	truck.toggle_hazards()
	assert(truck.hazards_enabled and truck.indicator_left and truck.indicator_right, "Hazards must activate both sides")
	truck.toggle_left_indicator()
	assert(not truck.hazards_enabled and truck.indicator_left and not truck.indicator_right, "Left indicator must take over from hazards")
	truck.toggle_hazards()
	truck.toggle_right_indicator()
	assert(not truck.hazards_enabled and truck.indicator_right and not truck.indicator_left, "Right indicator must take over from hazards")
	truck.toggle_hazards()
	truck.toggle_hazards()
	assert(not truck.hazards_enabled and not truck.indicator_left and not truck.indicator_right, "Hazards must switch fully off")
	truck.free()
	print("HAZARD_LIGHT_TESTS_PASSED: dual-side flash and turn-signal priority")
	quit(0)
