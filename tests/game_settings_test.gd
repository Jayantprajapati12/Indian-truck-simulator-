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
	var environment := Environment.new()
	var sun := DirectionalLight3D.new()
	var viewport := SubViewport.new()
	settings.set_graphics_quality("LOW")
	settings.apply_graphics(environment, sun, viewport)
	assert(is_equal_approx(viewport.scaling_3d_scale, 0.72), "LOW preset must use 72 percent 3D render scale")
	assert(viewport.msaa_3d == Viewport.MSAA_DISABLED, "LOW preset must disable MSAA for mobile GPU headroom")
	settings.set_graphics_quality("MEDIUM")
	settings.apply_graphics(environment, sun, viewport)
	assert(is_equal_approx(viewport.scaling_3d_scale, 0.82), "MEDIUM preset must use 82 percent 3D render scale")
	assert(viewport.msaa_3d == Viewport.MSAA_2X, "MEDIUM preset must enable 2x MSAA")
	settings.set_graphics_quality("HIGH")
	settings.apply_graphics(environment, sun, viewport)
	assert(is_equal_approx(viewport.scaling_3d_scale, 0.90), "HIGH preset must use 90 percent 3D render scale")
	assert(viewport.msaa_3d == Viewport.MSAA_4X, "HIGH preset must enable 4x MSAA")
	assert(sun.shadow_enabled, "HIGH preset must enable directional shadows")
	assert(sun.directional_shadow_max_distance >= 120.0, "HIGH preset must retain detailed distant shadows")
	settings.set_graphics_quality("ULTRA")
	settings.apply_graphics(environment, sun, viewport)
	assert(is_equal_approx(viewport.scaling_3d_scale, 1.0), "ULTRA preset must render at native 3D resolution")
	assert(viewport.msaa_3d == Viewport.MSAA_4X, "ULTRA preset must enable 4x MSAA")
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
	settings._ensure_gameplay_input_actions()
	var binding_config := ConfigFile.new()
	var oversized_bindings: Array[String] = []
	for key_index in range(12):
		var key_event := InputEventKey.new()
		key_event.keycode = KEY_A + key_index
		oversized_bindings.append(Marshalls.raw_to_base64(var_to_bytes_with_objects(key_event)))
	binding_config.set_value("controls", "accelerate", oversized_bindings)
	settings._restore_input_bindings(binding_config)
	assert(InputMap.action_get_events("accelerate").size() == settings.MAX_RESTORED_BINDINGS_PER_ACTION, "Restoring input settings must cap each action at eight bindings")
	var malformed_config := ConfigFile.new()
	var malformed_entries: Array[String] = []
	for entry_index in range(settings.MAX_STORED_BINDING_ENTRIES_TO_SCAN + 20):
		malformed_entries.append("")
	var late_valid_event := InputEventKey.new()
	late_valid_event.keycode = KEY_Z
	malformed_entries.append(Marshalls.raw_to_base64(var_to_bytes_with_objects(late_valid_event)))
	malformed_config.set_value("controls", "test_restore_action", malformed_entries)
	InputMap.load_from_project_settings()
	InputMap.add_action("test_restore_action")
	settings.saved_control_actions.clear()
	var default_accelerate := InputEventKey.new()
	default_accelerate.keycode = KEY_UP
	InputMap.action_add_event("test_restore_action", default_accelerate)
	settings._restore_input_bindings(malformed_config)
	assert(not settings.has_saved_input_binding("test_restore_action"), "Restore must stop scanning after the bounded number of malformed entries")
	var preserved_events := InputMap.action_get_events("test_restore_action")
	var default_binding_preserved := false
	for preserved_event in preserved_events:
		if preserved_event is InputEventKey and (preserved_event as InputEventKey).keycode == KEY_UP:
			default_binding_preserved = true
	assert(default_binding_preserved, "Malformed saved bindings must preserve existing project default controls")
	var long_entry_config := ConfigFile.new()
	long_entry_config.set_value("controls", "test_restore_action", ["x".repeat(settings.MAX_ENCODED_BINDING_LENGTH + 1), Marshalls.raw_to_base64(var_to_bytes_with_objects(late_valid_event))])
	settings._restore_input_bindings(long_entry_config)
	assert(settings.has_saved_input_binding("test_restore_action"), "Oversized entries must be skipped without blocking later valid bindings")
	assert(InputMap.action_get_events("test_restore_action").size() == 1, "Valid binding after an oversized entry must restore cleanly")
	InputMap.erase_action("test_restore_action")
	InputMap.load_from_project_settings()
	# Release standalone test objects before SceneTree exits. SubViewport owns
	# renderer viewport/texture RIDs, while these Nodes are not tree-managed.
	viewport.free()
	sun.free()
	settings.free()
	environment = null
	print("GAME_SETTINGS_TESTS_PASSED: graphics profiles, FPS validation and bounded input restore")
	quit(0)
