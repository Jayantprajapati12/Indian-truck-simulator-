extends SceneTree

func _initialize() -> void:
	var save_script = load("res://scripts/game_save.gd")
	assert(save_script != null, "Game save script must load")
	var save = save_script.new()

	assert(is_equal_approx(save._safe_number(42.5, 0.0, 0.0, 100.0), 42.5), "Valid numeric values must be preserved")
	assert(is_equal_approx(save._safe_number(INF, 7.0, 0.0, 100.0), 7.0), "Infinite values must use the fallback")
	assert(is_equal_approx(save._safe_number(NAN, 9.0, 0.0, 100.0), 9.0), "NaN values must use the fallback")
	assert(is_equal_approx(save._safe_number(150.0, 0.0, 0.0, 100.0), 100.0), "Values above the maximum must be clamped")

	var safe_position: Vector3 = save._safe_vector3(Vector3(12.0, -4.0, 8.0), Vector3.ZERO, 100.0)
	assert(safe_position == Vector3(12.0, -4.0, 8.0), "Valid saved positions must be preserved")
	assert(save._safe_vector3(Vector3(INF, 0.0, 0.0), Vector3.ZERO, 100.0) == Vector3.ZERO, "Non-finite positions must be rejected")
	assert(save._safe_vector3(Vector3(500.0, 0.0, 0.0), Vector3.ZERO, 100.0).x == 100.0, "Extreme positions must be bounded")

	assert(save._is_supported_save_version(1), "Legacy version 1 saves must remain readable")
	assert(save._is_supported_save_version(save.SAVE_VERSION), "Current save version must be supported")
	assert(not save._is_supported_save_version(save.SAVE_VERSION + 1), "Future save versions must be rejected")
	assert(not save._is_supported_save_version(0), "Invalid save versions must be rejected")
	assert(not save._is_supported_save_version("3"), "Non-integer save versions must be rejected")
	assert(save._safe_integer(25, 7, 0, 100) == 25, "Valid integer values must be preserved")
	assert(save._safe_integer("25", 7, 0, 100) == 7, "String values must not be coerced into integers")
	assert(save._safe_integer(250, 7, 0, 100) == 100, "Integer values must be clamped")
	assert(save._safe_boolean(true, false), "Valid boolean values must be preserved")
	assert(not save._safe_boolean("true", false), "String values must not be coerced into booleans")
	assert(save._safe_boolean(1, true), "Malformed boolean values must use their fallback")

	var save_config := ConfigFile.new()
	save_config.set_value("meta", "save_version", save.SAVE_VERSION + 1)
	save_config.set_value("career", "money", 12345)
	assert(save_config.save(save.SAVE_PATH) == OK, "Future-version fixture must be writable")
	save.money = 777
	assert(not save.load_game(), "Future-version save files must be rejected")
	assert(save.money == 777, "Rejected save files must not partially overwrite current state")

	var legacy_config := ConfigFile.new()
	legacy_config.set_value("career", "money", 12345)
	assert(legacy_config.save(save.SAVE_PATH) == OK, "Legacy save fixture must be writable")
	assert(save.load_game(), "Legacy saves without version metadata must remain readable")
	assert(save.money == 12345, "Legacy save values must be loaded")

	var malformed_config := ConfigFile.new()
	malformed_config.set_value("meta", "save_version", save.SAVE_VERSION)
	malformed_config.set_value("career", "money", "not-a-number")
	malformed_config.set_value("resume", "valid", "yes")
	malformed_config.set_value("vehicle", "engine_running", 1)
	malformed_config.set_value("vehicle", "saved_gear", "six")
	assert(malformed_config.save(save.SAVE_PATH) == OK, "Malformed-value fixture must be writable")
	save.money = 777
	save.engine_running = false
	save.saved_gear = 4
	assert(save.load_game(), "Supported save with malformed fields should still load safely")
	assert(save.money == 777, "Malformed money must preserve the current safe fallback")
	assert(not save.resume_valid, "Malformed resume flag must use false fallback")
	assert(not save.engine_running, "Malformed engine flag must preserve the current safe fallback")
	assert(save.saved_gear == 4, "Malformed saved gear must preserve the current safe fallback")

	var trucks: Array[String] = save._sanitize_owned_trucks(["starter_truck", "", "starter_truck", "heavy_truck", 12])
	assert(trucks == ["starter_truck", "heavy_truck"], "Owned truck IDs must be cleaned and de-duplicated")
	assert(save._sanitize_owned_trucks([]) == ["starter_truck"], "The starter truck must remain available")

	save.money = 9999999999
	save.fuel_litres = 999.0
	save.saved_gear = 99
	save.saved_weather_state = "INVALID"
	assert(save.save_game(), "Sanitized offline save must be writable")
	assert(save.money == 2000000000, "Saved money must be capped")
	assert(is_equal_approx(save.fuel_litres, 280.0), "Saved fuel must be capped")
	assert(save.saved_gear == 12, "Saved gear must be capped")
	assert(save.saved_weather_state == "CLEAR", "Invalid weather must reset to CLEAR")

	save.money = 654321
	var expected_owned_trucks: Array[String] = ["starter_truck", "heavy_truck"]
	save.owned_trucks = expected_owned_trucks
	save.resume_position = Vector3(12.0, 3.0, -48.0)
	save.resume_rotation = Vector3(0.0, 1.2, 0.0)
	var cloud_payload: Dictionary = save.get_cloud_save_data()
	save.money = 1
	save.resume_position = Vector3.ZERO
	assert(save.apply_cloud_save_data(cloud_payload), "Valid cloud save payload must be accepted")
	assert(save.money == 654321, "Cloud save must restore career money")
	assert(save.owned_trucks == ["starter_truck", "heavy_truck"], "Cloud save must restore sanitized owned truck IDs")
	assert(save.resume_position.is_equal_approx(Vector3(12.0, 3.0, -48.0)), "Cloud save must restore resume position")
	var invalid_cloud_payload := cloud_payload.duplicate(true)
	invalid_cloud_payload["version"] = save.SAVE_VERSION + 1
	assert(not save.apply_cloud_save_data(invalid_cloud_payload), "Future cloud save versions must be rejected")
	save.money = 444
	var string_cloud_version := cloud_payload.duplicate(true)
	string_cloud_version["version"] = str(save.SAVE_VERSION)
	assert(not save.apply_cloud_save_data(string_cloud_version), "String cloud save versions must be rejected without coercion")
	assert(save.money == 444, "Rejected string cloud version must not overwrite game state")
	var float_cloud_version := cloud_payload.duplicate(true)
	float_cloud_version["version"] = float(save.SAVE_VERSION)
	assert(not save.apply_cloud_save_data(float_cloud_version), "Float cloud save versions must be rejected without coercion")
	assert(save.money == 444, "Rejected float cloud version must not overwrite game state")
	var invalid_career_payload := cloud_payload.duplicate(true)
	invalid_career_payload["career_data"]["version"] = Career.CAREER_SAVE_VERSION + 1
	assert(not save.apply_cloud_save_data(invalid_career_payload), "Cloud save with an unsupported career payload must be rejected")
	var string_career_version := cloud_payload.duplicate(true)
	string_career_version["career_data"]["version"] = str(Career.CAREER_SAVE_VERSION)
	assert(not save.apply_cloud_save_data(string_career_version), "String career save versions must be rejected without coercion")
	assert(save.money == 444, "Rejected cloud career payload must not partially overwrite the game save")
	# The save object is a standalone Node in this test; free it before exit so
	# the headless runner does not report a leaked ObjectDB/resource reference.
	save.free()
	print("GAME_SAVE_TESTS_PASSED: numeric bounds, local save safety and cloud save round-trip validation")
	quit(0)
