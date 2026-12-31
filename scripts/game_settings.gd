extends Node

const SETTINGS_PATH := "user://indian_truck_settings.cfg"
var graphics_quality := "HIGH"
var target_fps := 60
var master_volume := 0.8
var ui_scale := 1.0
var saved_control_actions: Dictionary = {}

func _ready() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK:
		graphics_quality = str(config.get_value("graphics", "quality", graphics_quality)).strip_edges().to_upper()
		target_fps = int(config.get_value("performance", "target_fps", target_fps))
		master_volume = float(config.get_value("audio", "master_volume", master_volume))
		ui_scale = float(config.get_value("accessibility", "ui_scale", ui_scale))
		for action_name in config.get_section_keys("controls"):
			if not InputMap.has_action(action_name):
				InputMap.add_action(action_name)
			saved_control_actions[action_name] = true
			var event_data = config.get_value("controls", action_name, [])
			if event_data is Array:
				InputMap.action_erase_events(action_name)
				for item in event_data:
					if item is Dictionary and not item.is_empty():
						var restored_event := InputEvent.from_dict(item)
						if restored_event != null:
							InputMap.action_add_event(action_name, restored_event)
	if graphics_quality not in ["LOW", "MEDIUM", "HIGH", "ULTRA"]:
		graphics_quality = "HIGH"
	if target_fps not in [30, 60]:
		target_fps = 60
	master_volume = clampf(master_volume, 0.0, 1.0)
	ui_scale = clampf(ui_scale, 0.85, 1.35)
	_apply_master_volume()
	Engine.max_fps = target_fps

func set_graphics_quality(value: String) -> void:
	var normalized := value.strip_edges().to_upper()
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

func apply_ui_scale(root: Control) -> void:
	if is_instance_valid(root):
		root.scale = Vector2.ONE * ui_scale

func set_input_binding(action_name: String, event: InputEvent) -> bool:
	var action := action_name.strip_edges()
	if action.is_empty() or not InputMap.has_action(action) or event == null:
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
			environment.ambient_light_energy = 0.70
			environment.fog_density = 0.0018
			sun.directional_shadow_max_distance = 95.0
			viewport.scaling_3d_scale = 0.90
			viewport.msaa_3d = Viewport.MSAA_4X
			viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA

func _save() -> void:
	var config := ConfigFile.new()
	config.set_value("graphics", "quality", graphics_quality)
	config.set_value("performance", "target_fps", target_fps)
	config.set_value("audio", "master_volume", master_volume)
	config.set_value("accessibility", "ui_scale", ui_scale)
	for action_name in InputMap.get_actions():
		var events := InputMap.action_get_events(action_name)
		var event_data: Array[Dictionary] = []
		for event in events:
			event_data.append(event.to_dict())
		config.set_value("controls", action_name, event_data)
	config.save(SETTINGS_PATH)
