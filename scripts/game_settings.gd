extends Node

const SETTINGS_PATH := "user://indian_truck_settings.cfg"
var graphics_quality := "HIGH"
var target_fps := 60
var master_volume := 0.8
var ui_scale := 1.0
var saved_control_actions: Dictionary = {}
var last_save_succeeded := true

const VALID_QUALITY_PRESETS := ["LOW", "MEDIUM", "HIGH", "ULTRA"]
const VALID_FPS_TARGETS := [30, 60]
const MAX_RESTORED_BINDINGS_PER_ACTION := 8
const MAX_STORED_BINDING_ENTRIES_TO_SCAN := 64
const MAX_ENCODED_BINDING_LENGTH := 4096

func _ready() -> void:
	_ensure_gameplay_input_actions()
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK:
		graphics_quality = _sanitize_quality(config.get_value("graphics", "quality", graphics_quality))
		target_fps = _sanitize_fps(config.get_value("performance", "target_fps", target_fps))
		master_volume = _sanitize_float(config.get_value("audio", "master_volume", master_volume), 0.8, 0.0, 1.0)
		ui_scale = _sanitize_float(config.get_value("accessibility", "ui_scale", ui_scale), 1.0, 0.85, 1.35)
		_restore_input_bindings(config)
	_apply_master_volume()
	Engine.max_fps = target_fps

func _ensure_gameplay_input_actions() -> void:
	# Touch controls and saved bindings call these actions at runtime. Defining
	# them centrally prevents missing-action errors in fresh installs and tests.
	for action_name in [
		"accelerate", "brake", "steer_left", "steer_right", "handbrake",
		"interact", "exit_vehicle", "refuel", "engine_toggle", "cycle_horn",
		"toggle_hazards", "toggle_day_night", "toggle_headlights",
		"cycle_weather", "toggle_camera"
	]:
		if not InputMap.has_action(action_name):
			InputMap.add_action(action_name)

func set_graphics_quality(value: String) -> void:
	var normalized: String = value.strip_edges().to_upper()
	if normalized not in ["LOW", "MEDIUM", "HIGH", "ULTRA"]:
		return
	graphics_quality = normalized
	_save()

func set_target_fps(value: int) -> void:
	if value not in [30, 60]:
		return
	target_fps = value
	Engine.max_fps = target_fps
	_save()

func set_master_volume(value: float) -> void:
	if not is_finite(value):
		return
	master_volume = clampf(value, 0.0, 1.0)
	_apply_master_volume()
	_save()

func set_ui_scale(value: float) -> void:
	if not is_finite(value):
		return
	ui_scale = clampf(value, 0.85, 1.35)
	_save()

func reset_all_settings() -> void:
	graphics_quality = "HIGH"
	target_fps = 60
	master_volume = 0.8
	ui_scale = 1.0
	InputMap.load_from_project_settings()
	saved_control_actions.clear()
	_apply_master_volume()
	Engine.max_fps = target_fps
	_save()

func _sanitize_quality(value: Variant) -> String:
	if not value is String:
		return "HIGH"
	var normalized: String = value.strip_edges().to_upper()
	return normalized if normalized in VALID_QUALITY_PRESETS else "HIGH"

func _sanitize_fps(value: Variant) -> int:
	if typeof(value) != TYPE_INT:
		return 60
	var candidate := int(value)
	return candidate if candidate in VALID_FPS_TARGETS else 60

func _sanitize_float(value: Variant, fallback: float, minimum: float, maximum: float) -> float:
	if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT:
		return fallback
	var candidate := float(value)
	if not is_finite(candidate):
		return fallback
	return clampf(candidate, minimum, maximum)

func _is_supported_binding_event(event: InputEvent) -> bool:
	return event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion or event is InputEventMouseButton

func apply_ui_scale(root: Control) -> void:
	if is_instance_valid(root):
		root.scale = Vector2.ONE * ui_scale

func set_input_binding(action_name: String, event: InputEvent) -> bool:
	var action := action_name.strip_edges()
	if action.is_empty() or not InputMap.has_action(action) or not _is_supported_binding_event(event):
		return false
	InputMap.action_erase_events(action)
	InputMap.action_add_event(action, event)
	saved_control_actions[action] = true
	_save()
	return true

func reset_all_input_bindings() -> void:
	InputMap.load_from_project_settings()
	saved_control_actions.clear()
	_save()

func has_saved_input_binding(action_name: String) -> bool:
	return saved_control_actions.has(action_name)

func _apply_master_volume() -> void:
	var master_bus := AudioServer.get_bus_index("Master")
	if master_bus >= 0:
		AudioServer.set_bus_volume_db(master_bus, linear_to_db(maxf(master_volume, 0.001)))
		AudioServer.set_bus_mute(master_bus, master_volume <= 0.001)

func quality_int(low_value: int, medium_value: int, high_value: int, ultra_value: int) -> int:
	match graphics_quality:
		"LOW":
			return low_value
		"MEDIUM":
			return medium_value
		"ULTRA":
			return ultra_value
		_:
			return high_value

func apply_graphics(environment: Environment, sun: DirectionalLight3D, viewport: Viewport) -> void:
	# Render scale is a real GPU workload control, unlike changing the UI viewport size.
	# Keep the default HIGH preset slightly below native 3D resolution for mobile headroom.
	match graphics_quality:
		"LOW":
			sun.shadow_enabled = false
			environment.glow_enabled = false
			environment.ambient_light_energy = 0.58
			environment.fog_density = 0.00125
			sun.directional_shadow_max_distance = 35.0
			viewport.scaling_3d_scale = 0.72
			viewport.msaa_3d = Viewport.MSAA_DISABLED
			viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		"MEDIUM":
			sun.shadow_enabled = true
			sun.shadow_blur = 1.6
			environment.glow_enabled = false
			environment.ambient_light_energy = 0.64
			environment.fog_density = 0.0015
			sun.directional_shadow_max_distance = 65.0
			viewport.scaling_3d_scale = 0.82
			viewport.msaa_3d = Viewport.MSAA_2X
			viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		"ULTRA":
			sun.shadow_enabled = true
			sun.shadow_blur = 1.0
			sun.directional_shadow_max_distance = 150.0
			environment.glow_enabled = true
			environment.glow_intensity = 0.42
			environment.glow_strength = 0.68
			environment.ambient_light_energy = 0.82
			environment.fog_density = 0.0018
			viewport.scaling_3d_scale = 1.0
			viewport.msaa_3d = Viewport.MSAA_4X
			viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
		_:
			sun.shadow_enabled = true
			sun.shadow_blur = 1.2
			environment.glow_enabled = true
			environment.glow_intensity = 0.32
			environment.glow_strength = 0.55
			environment.ambient_light_energy = 0.74
			environment.fog_density = 0.0018
			sun.directional_shadow_max_distance = 120.0
			viewport.scaling_3d_scale = 0.90
			viewport.msaa_3d = Viewport.MSAA_4X
			viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA

func _save() -> void:
	var config := ConfigFile.new()
	config.set_value("graphics", "quality", graphics_quality)
	config.set_value("performance", "target_fps", target_fps)
	config.set_value("audio", "master_volume", master_volume)
	config.set_value("accessibility", "ui_scale", ui_scale)
	for action_name in saved_control_actions.keys():
		if not InputMap.has_action(str(action_name)):
			continue
		var events := InputMap.action_get_events(str(action_name))
		var event_data: Array[String] = []
		for event in events:
			if _is_supported_binding_event(event):
				event_data.append(Marshalls.raw_to_base64(var_to_bytes_with_objects(event)))
		config.set_value("controls", str(action_name), event_data)
	last_save_succeeded = config.save(SETTINGS_PATH) == OK

func _restore_input_bindings(config: ConfigFile) -> void:
	if not config.has_section("controls"):
		return
	for action_name in config.get_section_keys("controls"):
		var action := str(action_name)
		if not InputMap.has_action(action):
			continue
		var stored_events: Variant = config.get_value("controls", action, [])
		if not stored_events is Array:
			continue
		var restored_events: Array[InputEvent] = []
		var scanned_entries := 0
		for encoded_event in stored_events:
			if restored_events.size() >= MAX_RESTORED_BINDINGS_PER_ACTION:
				break
			if scanned_entries >= MAX_STORED_BINDING_ENTRIES_TO_SCAN:
				break
			scanned_entries += 1
			if not encoded_event is String or encoded_event.length() > MAX_ENCODED_BINDING_LENGTH:
				continue
			var decoded_bytes := Marshalls.base64_to_raw(encoded_event)
			if decoded_bytes.is_empty():
				continue
			var decoded: Variant = bytes_to_var_with_objects(decoded_bytes)
			if decoded is InputEvent and _is_supported_binding_event(decoded):
				restored_events.append(decoded)
		if restored_events.is_empty():
			continue
		InputMap.action_erase_events(action)
		for event in restored_events:
			InputMap.action_add_event(action, event)
		saved_control_actions[action] = true
