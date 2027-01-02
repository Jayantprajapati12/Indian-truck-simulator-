extends SceneTree

func _initialize() -> void:
	var manager_script = load("res://scripts/career_manager.gd")
	if manager_script == null:
		push_error("Career manager script must load")
		quit(1)
		return
	var manager = manager_script.new()
	root.add_child(manager)
	assert(manager.CAREER_SAVE_VERSION == 2, "Career saves must declare the current schema version")
	assert(manager.is_supported_career_save_version(1), "Legacy career save version must remain supported")
	assert(manager.is_supported_career_save_version(2), "Current career save version must be supported")
	assert(not manager.is_supported_career_save_version(3), "Unknown future career save version must be rejected")
	assert(not manager.is_supported_career_save_version(0), "Invalid career save version must be rejected")
	manager._build_job_templates()

	var ledger_limit_case: Dictionary = manager.calculate_ledger_result(1999999990, 1999999990, 1999999990, 500, 100)
	assert(ledger_limit_case.balance == 2000000000, "Ledger balance must saturate instead of overflowing")
	assert(ledger_limit_case.total_revenue == 2000000000, "Ledger revenue must saturate instead of overflowing")
	assert(ledger_limit_case.total_expenses == 2000000000, "Ledger expenses must saturate instead of overflowing")
	var negative_net_case: Dictionary = manager.calculate_ledger_result(1000, 500, 200, 100, 450)
	assert(negative_net_case.balance == 650 and negative_net_case.net == -350, "Operating losses must be reflected consistently in balance")
	var negative_balance_case: Dictionary = manager.calculate_ledger_result(100, 0, 0, 0, 250)
	assert(negative_balance_case.balance == -150, "Ledger must preserve a legitimate negative operating balance")

	var profiles: Dictionary = manager.TRUCK_PROFILES
	assert(profiles.size() == 20, "Expected 12 Indian and 8 European truck profiles")
	var counts := {"A": 0, "B": 0, "C": 0, "D": 0}
	for profile in profiles.values():
		var category := str(profile.get("category", ""))
		assert(counts.has(category), "Unknown truck category: " + category)
		counts[category] += 1
	assert(counts["A"] == 5 and counts["B"] == 8 and counts["C"] == 3 and counts["D"] == 4, "Truck categories must match the 20-profile fleet")
	assert(manager.job_templates.size() >= 100, "Expected at least 100 cargo-route templates")
	var expected_cargo := [
		["Bricks", 14000.0], ["Cement bags", 12000.0], ["20-foot container", 22000.0],
		["Fruit crates", 6000.0], ["Furniture", 4000.0], ["Wheat", 10000.0],
		["Industrial machinery", 10000.0], ["Rice bags", 8000.0], ["Sand and aggregate", 16000.0],
		["Steel coils", 18000.0], ["Timber", 9000.0], ["Vegetable crates", 5000.0]
	]
	assert(manager.CARGO_TYPES == expected_cargo, "Offline cargo catalogue must match all 12 Supabase cargo types and masses")
	assert(manager.job_templates.size() == manager.ROUTES.size() * expected_cargo.size(), "Offline job templates must cover every route/cargo combination")
	assert(manager.MIN_TRIP_DURATION_SECONDS == 900.0, "Every delivery must require at least 15 minutes")
	assert(not manager.is_trip_duration_met(899.9), "A delivery must not finish before 15 minutes")
	assert(manager.is_trip_duration_met(900.0), "A short delivery may finish once 15 minutes have elapsed")
	var short_duration: float = manager.calculate_trip_duration_seconds(34.0, 6500)
	var long_duration: float = manager.calculate_trip_duration_seconds(70.0, 18000)
	assert(short_duration >= 900.0 and long_duration > short_duration, "Longer, higher-paying deliveries must require more active driving time")
	for template in manager.job_templates:
		assert(float(template.get("distance_km", 0.0)) >= 32.0, "Each generated gameplay route must have a meaningful minimum distance")
	var chhindwara_routes := 0
	for route in manager.ROUTES:
		if str(route[0]) == "Chhindwara" or str(route[1]) == "Chhindwara":
			chhindwara_routes += 1
	assert(chhindwara_routes >= 5, "Career board must include real Madhya Pradesh routes from Chhindwara")

	# Cloud mission payouts must survive the conversion from remote catalogue to job-board offer.
	var remote_rows := [{
		"id":"mission_test_reward",
		"reward":12345,
		"cargo_catalog":{"name":"Cement bags","mass_kg":1000},
		"routes":{"name":"Test route","origin":"Bhopal","destination":"Indore","distance_km":100}
	}]
	assert(manager.apply_remote_mission_catalog(remote_rows), "Valid remote missions must replace the local delivery catalogue")
	var remote_offers: Array[Dictionary] = manager.get_available_jobs(1)
	assert(remote_offers.size() == 1, "One remote mission must create one eligible offer for the starter truck")
	assert(int(remote_offers[0].get("payout", 0)) == 12345, "Job board must preserve the reward set by Supabase instead of recalculating it")
	assert(int(remote_offers[0].get("trip_duration_seconds", 0)) == int(manager.calculate_trip_duration_seconds(100.0, 12345)), "Remote trip duration must use the preserved mission reward")
	assert(manager.TRAILER_PROFILES.size() == 5, "Career catalogue must expose all five Supabase trailer types")
	var remote_trailer_rows := [
		{"id":"cargo_3axle","trailer_type":"box","tare_mass_kg":6200,"max_payload_kg":25000,"axle_count":3},
		{"id":"container_3axle","trailer_type":"container","tare_mass_kg":6500,"max_payload_kg":26000,"axle_count":3},
		{"id":"flatbed_2axle","trailer_type":"flatbed","tare_mass_kg":5500,"max_payload_kg":18000,"axle_count":2},
		{"id":"lowbed_4axle","trailer_type":"lowbed","tare_mass_kg":9000,"max_payload_kg":32000,"axle_count":4},
		{"id":"tanker_3axle","trailer_type":"tanker","tare_mass_kg":7000,"max_payload_kg":24000,"axle_count":3}
	]
	assert(manager.apply_remote_trailer_catalog(remote_trailer_rows), "Complete validated Supabase trailer catalogue must be accepted")
	assert(manager.get_trailer_profile_for_cargo("20-foot container").catalog_id == "container_3axle", "Remote container profile must preserve the Supabase catalogue ID")
	assert(is_equal_approx(float(manager.get_trailer_profile_for_cargo("Sand and aggregate").max_payload_kg), 32000.0), "Remote lowbed profile must supply its live payload limit")
	var invalid_trailer_rows := remote_trailer_rows.duplicate(true)
	invalid_trailer_rows[1]["id"] = "unexpected_container"
	assert(not manager.apply_remote_trailer_catalog(invalid_trailer_rows), "Mismatched catalogue IDs must reject the entire remote trailer catalogue")
	assert(manager.get_trailer_profile_for_cargo("20-foot container").catalog_id == "container_3axle", "Invalid remote data must not replace the last valid trailer catalogue")
	assert(manager.get_trailer_profile_for_cargo("20-foot container").trailer_type == "container", "Container cargo must select a container trailer")
	assert(manager.get_trailer_profile_for_cargo("Steel coils").trailer_type == "flatbed", "Steel coils must select a flatbed trailer")
	assert(manager.get_trailer_profile_for_cargo("Sand and aggregate").trailer_type == "lowbed", "Aggregate cargo must select a lowbed trailer")
	assert(manager.get_trailer_profile_for_cargo("Liquid fuel").trailer_type == "tanker", "Liquid cargo must select a tanker trailer")
	assert(manager.get_trailer_profile_for_cargo("Cement bags").trailer_type == "box", "General pallet cargo must use the box trailer")
	manager.active_trip = {"cargo":"20-foot container"}
	manager.ensure_active_trip_trailer_profile()
	assert(manager.active_trip.get("trailer_catalog_id", "") == "container_3axle" and int(manager.active_trip.get("trailer_axle_count", 0)) == 3, "Legacy active deliveries must be upgraded with validated trailer catalogue metadata")
	manager.active_trip.clear()
	manager._build_job_templates()

	var offers: Array[Dictionary] = manager.get_available_jobs(8)
	assert(offers.size() == 8, "Delivery board must show eight capacity-matched offers")
	var seen_ids := {}
	for offer in offers:
		var offer_id := str(offer.get("job_id", ""))
		assert(not seen_ids.has(offer_id), "Delivery offer IDs must be unique")
		seen_ids[offer_id] = true
		assert(float(offer.get("weight_kg", 0.0)) <= manager.get_selected_capacity_kg(), "Offer must fit selected truck capacity")
		assert(not str(offer).contains("₹"), "Offer data must not expose formatted financial previews")
	assert(not manager.accept_job("MP-9999"), "Unknown or unavailable contract must not be accepted")
	assert(manager.accept_job(str(offers[3].get("job_id", ""))), "A selected visible offer must be accepted")
	assert(str(manager.active_trip.get("job_id", "")) == str(offers[3].get("job_id", "")), "The selected offer, not the first offer, must become active")
	assert(manager.active_trip.has("trailer_type"), "Accepted delivery must persist its selected trailer type")
	assert(manager.active_trip.has("trailer_catalog_id"), "Accepted delivery must persist the matching trailer catalogue ID")
	assert(float(manager.active_trip.get("minimum_duration_seconds", 0.0)) == float(offers[3].get("trip_duration_seconds", 0.0)), "Accepted trip must store its distance and payout-based duration")
	assert(int(manager.active_trip.get("road_profile_seed", -1)) >= 0, "Accepted trip must store a route-specific road profile seed")
	manager.record_trip_time(600.0)
	assert(is_equal_approx(float(manager.active_trip.get("elapsed_seconds", 0.0)), 600.0), "Active trip time must be tracked")
	assert(not manager.can_complete_trip(), "A trip must not complete before its required elapsed time")
	manager.active_trip.clear()
	manager.rented_driver.clear()

	manager.balance = 1000000
	assert(not manager.buy_truck("unknown_truck", 0), "Unknown truck IDs must not be purchasable")
	assert(not manager.buy_truck("bharat_6x2", 0), "A caller must not be able to bypass the listed truck price")
	assert(not manager.buy_truck("bharat_6x2", 650001), "Incorrect purchase prices must be rejected")
	assert(manager.buy_truck("bharat_6x2", 650000), "A valid owned-fleet purchase must succeed")
	assert(manager.selected_truck == "bharat_6x2", "A purchased truck must become selected")
	assert(manager.selected_horn_id == "punjabi_dual", "Each truck must activate its own default cabin horn")
	assert(manager.balance == 350000, "The exact listed truck price must be deducted")
	assert(not manager.buy_truck("bharat_6x2", 650000), "Duplicate truck purchases must be rejected")

	assert(not manager.select_horn("maharaja"), "Unowned premium horns must not be selectable")
	assert(not manager.buy_horn("maharaja", 1), "Horn prices must be validated against the catalogue")
	assert(not manager.buy_horn("unknown_horn", 0), "Unknown horns must not be purchasable")
	assert(manager.buy_horn("rajasthani", 2500), "A premium horn must be purchasable at its listed price")
	assert(manager.owned_accessories.has("horn_rajasthani"), "Purchased horn ownership must be recorded")
	assert(manager.select_horn("rajasthani"), "An owned premium horn must be selectable")
	assert(manager.selected_horn_id == "rajasthani", "Selected horn ID must update")
	assert(not manager.select_horn("unknown_horn"), "Unknown horn IDs must be rejected")
	assert(manager.balance == 347500, "Premium horn purchase must deduct the exact listed price")
	assert(manager.equipped_horn_ids.size() == 5, "Driver must carry exactly five horn slots")
	assert(manager.equipped_horn_ids[manager.active_horn_slot] == "rajasthani", "Fitted horn must occupy an active slot")
	assert(not manager.equip_horn_to_slot(1, "rajasthani"), "The same horn must not be fitted into two slots")
	assert(manager.buy_horn("haryana", 3000), "A second premium horn must be purchasable into the owned bucket")
	assert(manager.get_owned_horn_ids().has("haryana"), "Purchased horns must appear in the owned horn bucket")
	assert(manager.equip_horn_to_slot(1, "haryana"), "Owned horns must be editable into a selected slot")
	assert(manager.set_active_horn_slot(1), "Driver must be able to switch to another fitted horn slot")
	assert(manager.select_truck("starter_truck"), "An owned truck can be selected again")
	assert(manager.selected_horn_id == "indian_classic", "Switching trucks must load that truck’s independent horn loadout")
	assert(manager.select_truck("bharat_6x2"), "The second owned truck can be reselected")
	assert(manager.selected_horn_id == "haryana", "A truck must restore its previously edited active horn")
	assert(manager.selected_horn_id == "haryana", "Active horn slot must update the selected horn")
	assert(not manager.equip_horn_to_slot(5, "haryana"), "A sixth horn slot must not be allowed")

	manager.hired_drivers = [
		{"name":"Assigned Driver", "salary_per_trip":1800, "status":"available", "owned":true}
	] as Array[Dictionary]
	manager.rented_driver = {"name":"Assigned Driver", "rent":1800, "category":"B", "owned":true, "status":"assigned"}
	assert(not manager.dismiss_driver(0), "A driver assigned to the current delivery must not be dismissible")
	manager.rented_driver.clear()
	manager.hired_drivers = [
		{"name":"Company Driver 01", "salary_per_trip":1800, "status":"available", "owned":true},
		{"name":"Company Driver 03", "salary_per_trip":1800, "status":"available", "owned":true}
	] as Array[Dictionary]
	manager.balance = 100000
	assert(manager.hire_default_driver(), "Default driver hiring should succeed when funds and slots are available")
	assert(str(manager.hired_drivers[2].get("name", "")) == "Company Driver 02", "Default driver hiring must fill the first unused name without duplicates")
	manager.hired_drivers.clear()

	manager.rented_driver.clear()
	assert(not manager.rent_driver("", "B"), "Rental driver names must not be empty")
	assert(not manager.rent_driver("   ", "B"), "Whitespace-only rental driver names must be rejected")
	assert(not manager.rent_driver("x".repeat(49), "B"), "Overlong rental driver names must be rejected")
	assert(manager.rent_driver("  Test Rental Driver  ", "B"), "Valid rental driver names must be accepted")
	assert(str(manager.rented_driver.get("name", "")) == "Test Rental Driver", "Rental driver names must be trimmed")
	manager.rented_driver.clear()

	var valid_dispatch := {
		"driver_name": "Test Driver",
		"truck_id": "bharat_6x2",
		"route": "Bhopal → Indore",
		"distance_km": 195.0,
		"gross": 40000,
		"fuel_cost": 3900,
		"driver_cost": 1800,
		"finish_at": Time.get_unix_time_from_system() + 18000.0,
		"duration_hours": 5.0
	}
	assert(manager.is_valid_dispatch_record(valid_dispatch, true), "Complete dispatch record should be accepted")
	assert(not manager.is_valid_dispatch_record(valid_dispatch, false), "Dispatch for an unowned truck must be rejected")
	var invalid_dispatch := valid_dispatch.duplicate(true)
	invalid_dispatch["finish_at"] = INF
	assert(not manager.is_valid_dispatch_record(invalid_dispatch, true), "Non-finite dispatch timestamps must be rejected")
	invalid_dispatch = valid_dispatch.duplicate(true)
	invalid_dispatch["driver_cost"] = -1
	assert(not manager.is_valid_dispatch_record(invalid_dispatch, true), "Negative dispatch costs must be rejected")
	invalid_dispatch = valid_dispatch.duplicate(true)
	invalid_dispatch["gross"] = 100000001
	assert(not manager.is_valid_dispatch_record(invalid_dispatch, true), "Unbounded dispatch payouts must be rejected")

	invalid_dispatch = valid_dispatch.duplicate(true)
	invalid_dispatch["distance_km"] = 5001.0
	assert(not manager.is_valid_dispatch_record(invalid_dispatch, true), "Unreasonable dispatch distances must be rejected")
	invalid_dispatch = valid_dispatch.duplicate(true)
	invalid_dispatch["duration_hours"] = 169.0
	assert(not manager.is_valid_dispatch_record(invalid_dispatch, true), "Unreasonable dispatch durations must be rejected")
	invalid_dispatch = valid_dispatch.duplicate(true)
	invalid_dispatch["finish_at"] = Time.get_unix_time_from_system() + 604801.0
	assert(not manager.is_valid_dispatch_record(invalid_dispatch, true), "Dispatches scheduled more than seven days ahead must be rejected")
	invalid_dispatch = valid_dispatch.duplicate(true)
	invalid_dispatch["driver_cost"] = 100001
	assert(not manager.is_valid_dispatch_record(invalid_dispatch, true), "Unbounded driver costs must be rejected")
	invalid_dispatch = valid_dispatch.duplicate(true)
	invalid_dispatch["distance_km"] = "not-a-number"
	assert(not manager.is_valid_dispatch_record(invalid_dispatch, true), "Non-numeric dispatch fields must be rejected")

	manager.balance = 9999999999
	manager.completed_trips = -10
	manager.total_revenue = 9999999999
	manager.lifetime_distance_km = INF
	manager.owned_trucks = ["starter_truck", "unknown_truck", "starter_truck"] as Array[String]
	manager.hired_drivers = [
		{"name":"Driver One", "salary_per_trip":1800, "status":"available"},
		{"name":"driver one", "salary_per_trip":1800, "status":"available"},
		{"name":"Invalid Salary", "salary_per_trip":INF, "status":"available"}
	] as Array[Dictionary]
	manager.active_trip = {"distance_km":INF, "progress_km":0.0, "payout":1000, "fuel_budget":500}
	manager._sanitize_career_state()
	assert(manager.balance == 2000000000, "Career balance must be clamped")
	assert(manager.completed_trips == 0, "Negative completed-trip totals must be rejected")
	assert(manager.total_revenue == 2000000000, "Career revenue must be clamped")
	assert(manager.lifetime_distance_km == 0.0, "Non-finite career distance must reset")
	assert(manager.owned_trucks == ["starter_truck"], "Unknown and duplicate owned trucks must be removed")
	assert(manager.hired_drivers.size() == 1, "Duplicate names and invalid driver salaries must be removed")
	manager.rented_driver = {"name":"Owned Test Driver", "rent":1800, "category":"B", "owned":true, "status":"assigned"}
	manager._sanitize_career_state()
	assert(typeof(manager.rented_driver.get("owned", false)) == TYPE_BOOL and manager.rented_driver.get("owned", false), "Rental sanitation must preserve owned-driver identity")
	assert(str(manager.rented_driver.get("status", "")) == "assigned", "Rental sanitation must preserve assigned status")
	manager.rented_driver["owned"] = "yes"
	manager._sanitize_career_state()
	assert(manager.rented_driver.is_empty(), "Invalid rental ownership types must be rejected")
	manager.rented_driver.clear()
	assert(manager.active_trip.is_empty(), "Malformed active trips must be cleared")

	manager.active_trip = {"distance_km":200.0, "progress_km":20.0, "weight_kg":3000.0, "payout":1000, "fuel_budget":500}
	manager._sanitize_career_state()
	assert(manager.active_trip.is_empty(), "Active trips missing display-critical route fields must be cleared")
	manager.active_trip = {
		"job_id":"TEST-0002", "route":"Bhopal → Indore", "from":"Bhopal", "to":"Indore",
		"cargo":"Electrical goods", "category":"Z", "distance_km":200.0, "progress_km":20.0,
		"weight_kg":3000.0, "payout":1000, "fuel_budget":500
	}
	manager._sanitize_career_state()
	assert(manager.active_trip.is_empty(), "Unknown active-trip truck categories must be cleared")

	manager.owned_trucks.append("bharat_6x2")
	manager.owned_trucks.append("ashok_8x4")
	var duplicate_dispatch := valid_dispatch.duplicate(true)
	var same_truck_dispatch := valid_dispatch.duplicate(true)
	same_truck_dispatch["driver_name"] = "Other Driver"
	var same_driver_dispatch := valid_dispatch.duplicate(true)
	same_driver_dispatch["truck_id"] = "ashok_8x4"
	manager.driver_dispatches = [duplicate_dispatch, same_truck_dispatch, same_driver_dispatch] as Array[Dictionary]
	manager._sanitize_driver_dispatches()
	assert(manager.driver_dispatches.size() == 1, "Saved dispatches must not assign one truck or driver more than once")
	manager.hired_drivers = [
		{"name":"Test Driver", "salary_per_trip":1800, "status":"available", "owned":true},
		{"name":"Orphan Driver", "salary_per_trip":1800, "status":"on trip", "owned":true}
	] as Array[Dictionary]
	manager.driver_dispatches = [valid_dispatch.duplicate(true)] as Array[Dictionary]
	manager._sanitize_driver_dispatches()
	assert(str(manager.hired_drivers[0].get("status", "")) == "on trip", "A driver with a valid remote dispatch must remain busy")
	assert(str(manager.hired_drivers[1].get("status", "")) == "available", "A driver without an active trip must not remain stuck on trip")
	manager.driver_dispatches.clear()
	manager._sanitize_driver_dispatches()
	assert(str(manager.hired_drivers[0].get("status", "")) == "available", "A driver must become available after its dispatch record is removed")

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

	manager.driver_dispatches.clear()
	manager.owned_trucks = ["starter_truck", "bharat_6x2"] as Array[String]
	manager.selected_truck = "starter_truck"
	manager.balance = 10000
	var resale_value: int = manager.sell_truck("bharat_6x2")
	assert(resale_value == 357500, "Truck resale must return 55 percent of catalogue price")
	assert(not manager.owned_trucks.has("bharat_6x2"), "Sold truck must be removed from ownership")
	assert(manager.balance == 367500, "Truck resale proceeds must be credited")
	assert(manager.sell_truck("starter_truck") == 0, "Starter truck cannot be sold")
	manager.owned_trucks = ["starter_truck"] as Array[String]
	manager.balance = 250000

	print("CAREER_TESTS_PASSED: 25 trucks, balanced classes, 100+ templates, eight selectable capacity-matched offers, hidden pre-delivery finances")
	quit(0)
