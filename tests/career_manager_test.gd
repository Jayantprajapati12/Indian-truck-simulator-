extends SceneTree

func _initialize() -> void:
	var manager_script = load("res://scripts/career_manager.gd")
	assert(manager_script != null, "Career manager script must load")
	var manager = manager_script.new()
	manager._build_job_templates()

	var profiles: Dictionary = manager.TRUCK_PROFILES
	assert(profiles.size() == 15, "Expected 15 truck profiles")
	var counts := {"A": 0, "B": 0, "C": 0, "D": 0}
	for profile in profiles.values():
		var category := str(profile.get("category", ""))
		assert(counts.has(category), "Unknown truck category: " + category)
		counts[category] += 1
	assert(counts["A"] == 4 and counts["B"] == 4 and counts["C"] == 4 and counts["D"] == 3, "Truck categories must be balanced 4/4/4/3")
	assert(manager.job_templates.size() >= 100, "Expected at least 100 cargo-route templates")

	var available_text: String = manager.get_board_text()
	assert(not available_text.contains("₹"), "Available job must not reveal payout")
	assert(not available_text.to_lower().contains("fuel budget"), "Available job must not reveal fuel budget")
	assert(not available_text.to_lower().contains("expected balance"), "Available job must not reveal profit preview")

	manager.active_trip = {
		"job_id": "TEST-0001",
		"from": "Bhopal",
		"to": "Indore",
		"category": "A",
		"cargo": "Electrical goods",
		"weight_kg": 3000.0,
		"progress_km": 20.0,
		"distance_km": 200.0,
		"payout": 999999,
		"fuel_budget": 888888,
		"driver_rent": 777777
	}
	var active_text: String = manager.get_board_text()
	assert(not active_text.contains("₹"), "Active job must not reveal financial values before completion")
	assert(not active_text.to_lower().contains("gross"), "Active job must not reveal gross payout")
	assert(not active_text.to_lower().contains("fuel budget"), "Active job must not reveal fuel budget")

	print("CAREER_TESTS_PASSED: 15 trucks, balanced classes, 100+ jobs, hidden pre-delivery finances")
	quit(0)
