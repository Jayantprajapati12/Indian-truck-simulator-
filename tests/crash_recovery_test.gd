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
	var recovery_pose: Dictionary = main_script.calculate_crane_recovery_pose(Vector3(12.0, 3.0, -8.0), 1.2, 0.65)
	assert(bool(recovery_pose.get("valid", false)), "Finite recovery pose must be accepted")
	assert((recovery_pose.position as Vector3).is_equal_approx(Vector3(12.0, 3.65, -8.0)), "Recovery must place the truck above its original ground position")
	assert((recovery_pose.rotation as Vector3).is_equal_approx(Vector3(0.0, 1.2, 0.0)), "Recovery must preserve truck heading while restoring upright orientation")
	var bounded_pose: Dictionary = main_script.calculate_crane_recovery_pose(Vector3.ZERO, 0.0, 100.0)
	assert(is_equal_approx((bounded_pose.position as Vector3).y, 2.0), "Recovery lift height must be bounded")
	var invalid_pose: Dictionary = main_script.calculate_crane_recovery_pose(Vector3(NAN, 0.0, 0.0), 0.0)
	assert(not bool(invalid_pose.get("valid", true)), "Non-finite recovery coordinates must be rejected")

	print("CRASH_RECOVERY_TESTS_DEFINED: recovery fee, rollover, trailer and duplicate guards")
	quit(0)
