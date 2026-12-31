extends SceneTree

func _initialize() -> void:
	var settings_script = load("res://scripts/game_settings.gd")
	assert(settings_script != null, "Game settings script must load")
	var settings = settings_script.new()
	settings.graphics_quality = "HIGH"
	settings.set_graphics_quality(" ultra ")
	assert(settings.graphics_quality == "ULTRA", "Quality names must normalize case and whitespace")
	settings.set_graphics_quality("UNSUPPORTED")
	assert(settings.graphics_quality == "ULTRA", "Unsupported quality values must be ignored")
	settings.set_graphics_quality("LOW")
	assert(settings.graphics_quality == "LOW", "Supported quality values must be accepted")
	assert(settings.quality_int(10, 20, 30, 40) == 10, "LOW quality budget must be selected")
	settings.set_graphics_quality("MEDIUM")
	assert(settings.quality_int(10, 20, 30, 40) == 20, "MEDIUM quality budget must be selected")
	settings.set_graphics_quality("HIGH")
	assert(settings.quality_int(10, 20, 30, 40) == 30, "HIGH quality budget must be selected")
	settings.set_graphics_quality("ULTRA")
	assert(settings.quality_int(10, 20, 30, 40) == 40, "ULTRA quality budget must be selected")
	settings.target_fps = 60
	settings.set_target_fps(45)
	assert(settings.target_fps == 60, "Unsupported frame-rate caps must be ignored")
	settings.set_target_fps(30)
	assert(settings.target_fps == 30, "30 FPS cap must be accepted")
	settings.set_target_fps(60)
	assert(settings.target_fps == 60, "60 FPS cap must be accepted")
	settings.saved_control_actions["accelerate"] = true
	assert(settings.has_saved_input_binding("accelerate"), "Saved remapped actions must be detectable before scene input defaults are added")
	assert(not settings.has_saved_input_binding("brake"), "Actions without saved bindings must still receive project defaults")
	settings.saved_control_actions.clear()
	assert(not settings.has_saved_input_binding("accelerate"), "Resetting saved binding state must allow project defaults again")
	print("GAME_SETTINGS_TESTS_PASSED: quality normalization, invalid preset rejection and FPS cap validation")
	quit(0)
