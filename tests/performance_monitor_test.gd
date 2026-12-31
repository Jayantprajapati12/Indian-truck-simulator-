extends SceneTree

func _initialize() -> void:
	var main_script = load("res://scripts/main.gd")
	assert(main_script != null, "Main script must load for performance monitor checks")
	var normal_readout: String = main_script.format_performance_readout(59.6, 16.7, 2.1, 850.0)
	assert(normal_readout.contains("FPS: 60"), "FPS must be rounded for a readable display")
	assert(normal_readout.contains("FRAME: 16.7 ms"), "Frame processing time must be shown in milliseconds")
	assert(normal_readout.contains("PHYSICS: 2.1 ms"), "Physics processing time must be shown")
	assert(normal_readout.contains("DRAW OBJECTS: 850"), "Render object count must be shown")
	assert(normal_readout.contains("PHONE TEMP: Android sensor unavailable"), "Monitor must not pretend to read Android temperature")
	var invalid_readout: String = main_script.format_performance_readout(NAN, INF, -1.0, NAN)
	assert(invalid_readout.contains("FPS: 0"), "Invalid FPS must fall back safely")
	assert(invalid_readout.contains("FRAME: 0.0 ms"), "Invalid frame time must fall back safely")
	assert(invalid_readout.contains("PHYSICS: 0.0 ms"), "Negative physics time must be clamped")
	assert(invalid_readout.contains("DRAW OBJECTS: 0"), "Invalid render object count must fall back safely")
	print("PERFORMANCE_MONITOR_TESTS_DEFINED: FPS, frame time, physics time, render count and invalid telemetry")
	quit(0)
