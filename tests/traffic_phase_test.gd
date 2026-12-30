extends SceneTree

func _initialize() -> void:
	var signal_script = load("res://scripts/traffic_signal.gd")
	assert(signal_script != null, "Traffic signal script must load")
	assert(signal_script.get_phase_for_elapsed(0.0, 12.0, 2.0, 8.0) == "RED", "The first approach begins red")
	assert(signal_script.get_phase_for_elapsed(12.0, 12.0, 2.0, 8.0) == "AMBER", "Amber follows red")
	assert(signal_script.get_phase_for_elapsed(14.0, 12.0, 2.0, 8.0) == "GREEN", "Green follows amber")
	for step in range(0, 88):
		var elapsed := float(step) * 0.25
		var first_state: String = signal_script.get_phase_for_elapsed(elapsed, 12.0, 2.0, 8.0)
		var opposing_state: String = signal_script.get_phase_for_elapsed(elapsed + 10.0, 12.0, 2.0, 8.0)
		assert(not (first_state == "GREEN" and opposing_state == "GREEN"), "Opposing approaches must never receive green together")
	print("TRAFFIC_PHASE_TESTS_PASSED: no conflicting green phase")
	quit(0)
