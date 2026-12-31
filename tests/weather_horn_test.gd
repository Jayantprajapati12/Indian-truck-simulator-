extends SceneTree

func _initialize() -> void:
	var main_script = load("res://scripts/main.gd")
	var audio_script = load("res://scripts/truck_audio.gd")
	assert(main_script != null, "Main scene script must load")
	assert(audio_script != null, "Truck audio script must load")
	assert(main_script.get_next_weather_state("CLEAR") == "RAIN", "Clear weather cycles to drizzle")
	assert(main_script.get_next_weather_state("RAIN") == "FOG", "Rain cycles to fog")
	assert(main_script.get_next_weather_state("FOG") == "COLD", "Fog cycles to cold weather")
	assert(main_script.get_next_weather_state("COLD") == "SNOW", "Cold weather cycles to snowfall")
	assert(main_script.get_next_weather_state("SNOW") == "CLEAR", "Snow cycles back to clear weather")
	assert(is_equal_approx(main_script.weather_transition_step(0.0, 1.0, 1.0, 42.0), 1.0 / 42.0), "Weather must transition gradually instead of snapping instantly")
	assert(is_equal_approx(main_script.weather_transition_step(0.5, 0.0, 21.0, 42.0), 0.0), "Weather transition must reach its target over the configured duration")
	assert(audio_script.get_horn_mode_name_for_index(0) == "Indian Classic Truck", "First horn style label")
	assert(audio_script.get_horn_mode_name_for_index(1) == "Punjabi Dual Tone", "Second horn style label")
	assert(audio_script.get_horn_mode_name_for_index(2) == "Desi Air Blast", "Third horn style label")
	assert(audio_script.get_horn_mode_name_for_index(3) == "Temple Bell Style", "Second Indian horn label")
	var horn_catalog: Array = audio_script.get_horn_catalog()
	assert(horn_catalog.size() == 25, "Horn catalogue must contain five free and twenty premium horns")
	var free_count := 0
	var paid_count := 0
	for horn in horn_catalog:
		if int(horn.get("price", -1)) == 0:
			free_count += 1
		else:
			paid_count += 1
	assert(free_count == 5 and paid_count == 20, "Horn catalogue must split into five free and twenty paid horns")
	print("WEATHER_HORN_TESTS_PASSED: five weather states and twenty-five Indian horn styles")
	quit(0)
