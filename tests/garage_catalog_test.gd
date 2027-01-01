extends SceneTree

func _initialize() -> void:
	var audio_script = load("res://scripts/truck_audio.gd")
	var menu_script = load("res://scripts/menu.gd")
	var world_script = load("res://scripts/world_streamer.gd")
	var career_script = load("res://scripts/career_manager.gd")
	var truck_script = load("res://scripts/truck_controller.gd")
	assert(audio_script != null and menu_script != null and world_script != null and career_script != null and truck_script != null, "Garage catalog dependencies must load")

	var horns: Array[Dictionary] = audio_script.get_horn_catalog()
	assert(horns.size() == 25, "Garage must expose exactly 25 horn options")
	var free_horns := 0
	var paid_horns := 0
	var horn_ids := {}
	for horn in horns:
		var horn_id := str(horn.get("id", ""))
		var price := int(horn.get("price", -1))
		assert(not horn_id.is_empty() and not horn_ids.has(horn_id), "Horn IDs must be unique and non-empty")
		assert(price >= 0, "Horn prices must not be negative")
		horn_ids[horn_id] = true
		if price == 0:
			free_horns += 1
		else:
			paid_horns += 1
	assert(free_horns == 5 and paid_horns == 20, "Horn collection must contain five free and twenty paid options")
	var career_horn_prices: Dictionary = career_script.HORN_PRICES
	assert(career_horn_prices.size() == 25, "Career manager must validate all 25 horn IDs")
	for horn in horns:
		assert(career_horn_prices.has(str(horn.id)), "Career manager must recognize every horn in the Garage")
		assert(int(career_horn_prices[ str(horn.id) ]) == int(horn.price), "Career and Garage horn prices must match")

	var profiles: Dictionary = career_script.TRUCK_PROFILES
	assert(profiles.size() == 20, "Fleet must include twenty detailed truck profiles")
	var india_count := 0
	var europe_count := 0
	var default_horns := {}
	var career_horn_ids: Dictionary = career_script.HORN_PRICES
	for profile in profiles.values():
		var default_horn := str(profile.get("default_horn_id", ""))
		assert(not default_horn.is_empty() and career_horn_ids.has(default_horn), "Every truck must define a valid cabin horn")
		assert(not default_horns.has(default_horn), "Every truck must have a distinct default horn")
		default_horns[default_horn] = true
		if str(profile.get("region", "")) == "India":
			india_count += 1
		elif str(profile.get("region", "")) == "Europe":
			europe_count += 1
	assert(india_count == 12 and europe_count == 8, "Fleet must include 12 Indian and 8 European trucks")
	var style_indices := {}
	for profile in profiles.values():
		var model_name := str(profile.get("name", ""))
		var style_index: int = truck_script.get_catalogue_model_style_index(model_name)
		assert(style_index >= 0 and style_index < 20, "Every garage truck must map to a supported 3D cab style: " + model_name)
		assert(not style_indices.has(style_index), "Every truck must use a distinct cab proportion/fascia style")
		style_indices[style_index] = model_name
	assert(style_indices.size() == 20, "All twenty truck profiles must have independent visual style indices")

	var indian_appearance_counts: Vector2i = truck_script.get_appearance_option_counts("India")
	var european_appearance_counts: Vector2i = truck_script.get_appearance_option_counts("Europe")
	assert(indian_appearance_counts == Vector2i(6, 5), "Indian trucks must expose six paint colours and five original desi liveries")
	assert(european_appearance_counts == Vector2i(6, 5), "European trucks must expose six paint colours and five region-specific liveries")
	var indian_livery_summary: String = truck_script.get_appearance_summary({"region":"India", "appearance":{"paint_index":1, "design_index":0}})
	assert(indian_livery_summary.contains("Peacock Teal") and indian_livery_summary.contains("Malwa Express") and indian_livery_summary.contains("रास्ता लंबा"), "Indian paint selection must pair the chosen colour with the Hindi livery slogan")
	var european_livery_summary: String = truck_script.get_appearance_summary({"region":"Europe", "appearance":{"paint_index":2, "design_index":1}})
	assert(european_livery_summary.contains("Nordic White") and european_livery_summary.contains("Alpine Line") and european_livery_summary.contains("PRECISION IN MOTION"), "European paint selection must use independent colour and livery names")
	assert(indian_livery_summary != european_livery_summary, "Indian and European designs must not collapse into one shared livery")

	var accessories: Array[Dictionary] = menu_script.get_accessory_catalog()
	assert(accessories.size() == 20, "Garage must expose exactly 20 accessories")
	var accessory_ids := {}
	for accessory in accessories:
		var accessory_id := str(accessory.get("id", ""))
		var price := int(accessory.get("price", -1))
		assert(not accessory_id.is_empty() and not accessory_ids.has(accessory_id), "Accessory IDs must be unique and non-empty")
		assert(price > 0, "Every accessory must have a positive purchase price")
		accessory_ids[accessory_id] = true

	assert(is_equal_approx(world_script.get_rough_road_tile_center_x(7.5, 0), -3.125), "Narrow road pothole tiles must start at the left road edge")
	assert(is_equal_approx(world_script.get_rough_road_tile_center_x(7.5, 5), 3.125), "Narrow road pothole tiles must end at the right road edge")
	assert(is_equal_approx(world_script.get_rough_road_tile_center_x(15.0, 0), -6.25), "Wide road pothole tiles must use the full road width")
	assert(is_equal_approx(world_script.get_rough_road_tile_center_x(15.0, 5), 6.25), "Wide road pothole tiles must remain centered")
	assert(is_equal_approx(world_script.get_rough_road_tile_center_x(7.5, -1), 0.0), "Invalid road tile indices must be rejected")

	print("GARAGE_CATALOG_TESTS_PASSED: 20 truck profiles, region-specific paint and slogans, per-truck horns, 5 free horns, 20 premium horns, 20 accessories, road-width alignment")
	quit(0)
