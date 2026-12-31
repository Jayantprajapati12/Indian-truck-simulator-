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
	assert(is_equal_approx(main_script.get_water_spray_surface_factor("Flooded road"), 1.0), "Flooded roads must generate the strongest water spray")
	assert(main_script.get_water_spray_surface_factor("Puddle water") < main_script.get_water_spray_surface_factor("River ford water"), "Shallow puddles must generate less spray than river fords")
	var world_script = load("res://scripts/world_streamer.gd")
	assert(world_script != null, "World streamer script must load for water contact checks")
	assert(is_equal_approx(world_script.get_water_sensor_height(0.08), 0.16), "Rain puddle sensor must cover only a shallow water band")
	assert(is_equal_approx(world_script.get_water_sensor_height(0.28), 0.36), "River ford sensor must reflect its deeper water band")
	assert(is_equal_approx(world_script.get_water_sensor_height(NAN), 0.12), "Invalid water depth must fall back to a minimal safe contact band")
	assert(is_equal_approx(world_script.get_water_sensor_height(4.0), 0.73), "Water contact band must clamp unrealistic depth inputs")
	assert(main_script.calculate_water_spray_strength(35.0, 1.0, 1.0) > main_script.calculate_water_spray_strength(8.0, 1.0, 1.0), "Tyre spray must intensify with speed")
	assert(main_script.calculate_water_spray_strength(35.0, 0.2, 1.0) < main_script.calculate_water_spray_strength(35.0, 1.0, 1.0), "Rain wetness must scale tyre spray")
	assert(is_equal_approx(main_script.calculate_water_spray_strength(35.0, 1.0, 0.0), 0.0), "Dry asphalt must not generate water spray")
	assert(main_script.calculate_water_spray_strength(35.0, 0.2, 0.65) < main_script.calculate_water_spray_strength(35.0, 0.75, 0.65), "Mud splash strength must increase with surface wetness and accumulated contamination")
	assert(main_script.get_dust_surface_factor("Kachha dirt") > main_script.get_dust_surface_factor("Loose gravel"), "Dry dirt must create more dust than loose gravel")
	assert(main_script.calculate_dust_strength(45.0, 0.0, 1.0) > main_script.calculate_dust_strength(45.0, 0.8, 1.0), "Wet weather must suppress off-road dust")
	assert(is_equal_approx(main_script.calculate_dust_strength(2.0, 0.0, 1.0), 0.0), "Stationary or very slow trucks must not create a dust trail")
	assert(is_equal_approx(main_script.calculate_dust_strength(45.0, NAN, INF), 0.0), "Invalid dust inputs must safely produce no dust")
	assert(main_script.calculate_mud_accumulation(0.0, 1.0, 35.0, "Wet mud", false) > main_script.calculate_mud_accumulation(0.0, 1.0, 35.0, "Kachha dirt", false), "Wet mud must accumulate faster than dry dirt")
	assert(main_script.calculate_mud_accumulation(0.0, 1.0, 35.0, "Kachha dirt", false) > main_script.calculate_mud_accumulation(0.0, 1.0, 35.0, "Loose gravel", false), "Dry dirt must accumulate more mud than loose gravel")
	assert(main_script.calculate_mud_accumulation(0.5, 1.0, 35.0, "Asphalt", true) < 0.5, "Rain on clean asphalt must wash accumulated mud away")
	assert(is_equal_approx(main_script.calculate_mud_accumulation(0.5, NAN, INF, "Wet mud", false), 0.5), "Invalid mud update inputs must not corrupt accumulated contamination")
	assert(is_equal_approx(main_script.calculate_mud_visual_alpha(0.5, 0.46), 0.23), "Body mud opacity must scale with contamination and coverage")
	assert(main_script.calculate_mud_visual_alpha(0.5, 0.78) > main_script.calculate_mud_visual_alpha(0.5, 0.46), "Tyre mud must remain more visible than body mud")
	assert(is_equal_approx(main_script.calculate_mud_visual_alpha(2.0, 1.5), 1.0), "Mud visual opacity inputs must be clamped")
	assert(is_equal_approx(main_script.calculate_mud_visual_alpha(NAN, INF), 0.0), "Invalid mud visual opacity inputs must safely become transparent")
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
