extends SceneTree

func _initialize() -> void:
	var main_script = load("res://scripts/main.gd")
	assert(main_script != null, "Main scene script must load for crash recovery checks")
	assert(main_script.can_start_crane_recovery(5000, 5000, false, true, false), "Recovery must start when fee is covered and truck is rolled over")
	assert(main_script.can_start_crane_recovery(12000, 5000, false, true, false), "Recovery must start when balance exceeds the fee")
	assert(not main_script.can_start_crane_recovery(4999, 5000, false, true, false), "Recovery must reject insufficient funds")
	assert(not main_script.can_start_crane_recovery(5000, 5000, true, true, false), "Recovery must require the trailer to be detached")
	assert(not main_script.can_start_crane_recovery(5000, 5000, false, false, false), "Recovery must require a confirmed rollover")
	assert(not main_script.can_start_crane_recovery(5000, 5000, false, true, true), "Duplicate recovery must be rejected")
	assert(not main_script.can_start_crane_recovery(5000, -1, false, true, false), "Negative recovery fees must be rejected")
	print("CRASH_RECOVERY_TESTS_DEFINED: recovery fee, rollover, trailer and duplicate guards")
	quit(0)
