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
	assert(audio_script.get_horn_mode_name_for_index(0) == "Single-tone", "First horn style label")
	assert(audio_script.get_horn_mode_name_for_index(1) == "Dual-tone", "Second horn style label")
	assert(audio_script.get_horn_mode_name_for_index(2) == "Air-horn", "Third horn style label")
	assert(audio_script.get_horn_mode_name_for_index(3) == "Single-tone", "Horn selection wraps safely")
	print("WEATHER_HORN_TESTS_PASSED: five weather states and three horn modes")
	quit(0)
