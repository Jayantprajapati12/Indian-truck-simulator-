extends Node

const SETTINGS_PATH := "user://indian_truck_settings.cfg"
var graphics_quality := "HIGH"
var target_fps := 60

func _ready() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK:
		graphics_quality = str(config.get_value("graphics", "quality", graphics_quality)).strip_edges().to_upper()
		target_fps = int(config.get_value("performance", "target_fps", target_fps))
	if graphics_quality not in ["LOW", "MEDIUM", "HIGH", "ULTRA"]:
		graphics_quality = "HIGH"
	if target_fps not in [30, 60]:
		target_fps = 60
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
	config.save(SETTINGS_PATH)
