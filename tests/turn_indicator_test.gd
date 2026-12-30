extends SceneTree

func _initialize() -> void:
	var truck_script = load("res://scripts/truck_controller.gd")
	assert(truck_script != null, "Truck controller script must load")
	assert(not truck_script.should_auto_cancel_indicator(false, 0.0, 40.0), "An indicator must not cancel before a turn starts")
	assert(not truck_script.should_auto_cancel_indicator(true, 0.12, 40.0), "An indicator must remain active while steering through a turn")
	assert(not truck_script.should_auto_cancel_indicator(true, 0.0, 4.0), "An indicator must not cancel while crawling")
	assert(truck_script.should_auto_cancel_indicator(true, 0.0, 20.0), "An indicator must cancel after steering returns to centre at road speed")
	print("TURN_INDICATOR_TESTS_PASSED: turn detection and safe auto-cancel")
	quit(0)
