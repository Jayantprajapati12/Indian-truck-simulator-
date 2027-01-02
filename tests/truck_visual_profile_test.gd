extends SceneTree

const TEXTURE_PATHS := [
	"res://assets/textures/truck/paint_albedo.svg",
	"res://assets/textures/truck/paint_normal.svg",
	"res://assets/textures/truck/paint_roughness.svg"
]

func _initialize() -> void:
	for texture_path in TEXTURE_PATHS:
		assert(ResourceLoader.exists(texture_path), "Truck PBR texture resource must exist: " + texture_path)
		var texture := load(texture_path) as Texture2D
		assert(texture != null, "Truck PBR texture must load as Texture2D: " + texture_path)
		assert(texture.get_width() >= 2048 and texture.get_height() >= 2048, "Truck PBR textures must retain the 2048px source resolution")

	var paint_shader := load("res://shaders/truck_paint.gdshader") as Shader
	assert(paint_shader != null, "Truck paint shader must load")

	var truck_scene := load("res://scenes/truck.tscn") as PackedScene
	assert(truck_scene != null, "Truck scene must load")
	var truck := truck_scene.instantiate() as TruckController
	assert(truck != null, "Truck scene must instantiate the real truck controller and chassis nodes")
	assert(is_equal_approx(float(truck.max_forward_speed_kmh), 120.0), "Unprofiled truck must respect the 120 km/h minimum forward speed")
	root.add_child(truck)
	await process_frame

	var cabin := truck.get_node_or_null("Cabin") as MeshInstance3D
	var details := truck.get_node_or_null("VisualDetails") as Node3D
	assert(cabin != null and cabin.mesh != null, "Truck cabin mesh must be generated")
	var cabin_mesh := cabin.mesh as ArrayMesh
	assert(cabin_mesh != null and cabin_mesh.get_surface_count() > 0, "Truck cab must use a generated triangle mesh")
	var cabin_vertices: PackedVector3Array = cabin_mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	assert(cabin_vertices.size() >= 3000, "Truck cab must retain refined 13-section, 48-segment geometry")
	assert(details != null, "Truck exterior detail hierarchy must be generated")
	for detail_name in [
		"FrontWindscreen", "FrontGrille", "HeadlampLens_-1",
		"LeftMirrorGlass", "RightMirrorGlass"
	]:
		assert(details.get_node_or_null(NodePath(detail_name)) != null, "Truck exterior detail must exist: " + detail_name)
	assert(truck.get_node_or_null("CabinInterior/SteeringWheel") != null, "Cabin steering wheel must be generated")
	assert(truck.get_node_or_null("CabinInterior/InstrumentReadout") != null, "Cabin instrument readout must be generated")

	var paint := cabin.material_override as ShaderMaterial
	assert(paint != null and paint.shader == paint_shader, "Cabin must use the shared PBR truck paint shader")
	assert(bool(paint.get_shader_parameter("use_texture_maps")), "PBR texture maps must be enabled on the live cabin")
	for parameter_name in ["albedo_texture", "normal_texture", "roughness_texture"]:
		var texture := paint.get_shader_parameter(parameter_name) as Texture2D
		assert(texture != null, "PBR shader texture parameter must be connected: " + parameter_name)

	truck.apply_truck_profile({
		"name":"Volvo FH16 750",
		"region":"Europe",
		"axles":3,
		"torque_nm":3550.0,
		"power_kw":552.0,
		"max_speed_kmh":220.0
	})
	var european_style := details.get_node_or_null("EuropeanCabStyling") as Node3D
	assert(european_style != null and european_style.visible, "European truck profile must activate European cab styling")
	assert(details.get_node_or_null("ProfileBadge") is Label3D, "Selected truck profile must display its catalogue badge")
	assert(is_equal_approx(float(truck.max_forward_speed_kmh), 220.0), "Truck profile speed must remain within the 120–220 km/h catalogue range")
	truck.apply_truck_profile({"name":"Below Range Check", "region":"India", "axles":2, "max_speed_kmh":85.0})
	assert(is_equal_approx(float(truck.max_forward_speed_kmh), 120.0), "Truck profile speeds below the supported minimum must clamp to 120 km/h")
	truck.apply_truck_profile({"name":"Above Range Check", "region":"Europe", "axles":2, "max_speed_kmh":260.0})
	assert(is_equal_approx(float(truck.max_forward_speed_kmh), 220.0), "Truck profile speeds above the supported maximum must clamp to 220 km/h")
	truck.apply_truck_profile({"name":"Zero Speed Check", "region":"India", "axles":2, "max_speed_kmh":0.0})
	assert(is_equal_approx(float(truck.max_forward_speed_kmh), 120.0), "Zero-speed profile data must clamp to the supported 120 km/h minimum")
	truck.apply_truck_profile({"name":"Negative Speed Check", "region":"India", "axles":2, "max_speed_kmh":-40.0})
	assert(is_equal_approx(float(truck.max_forward_speed_kmh), 120.0), "Negative profile speed data must clamp to the supported 120 km/h minimum")
	truck.apply_truck_profile({"name":"Restore Fleet Check", "region":"Europe", "axles":3, "torque_nm":3550.0, "power_kw":552.0, "max_speed_kmh":220.0})
	assert(truck.get_node_or_null("ExtraAxle1_Left") is VehicleWheel3D, "Three-axle profile must add the third axle")

	truck.apply_truck_profile({
		"name":"Tata 4018 Haulage",
		"region":"India",
		"axles":2,
		"torque_nm":1250.0,
		"power_kw":210.0,
		"max_speed_kmh":140.0
	})
	assert(not european_style.visible, "Indian truck profile must hide European-only cab styling")
	assert(is_equal_approx(float(truck.max_forward_speed_kmh), 140.0), "Indian profile speed must be applied")

	# A rapid four-axle -> two-axle change must detach obsolete wheel nodes
	# immediately, without waiting for the frame-end queue_free cleanup.
	truck.apply_truck_profile({
		"name":"Four Axle Cleanup Check",
		"region":"India",
		"axles":4,
		"torque_nm":1800.0,
		"power_kw":280.0,
		"max_speed_kmh":130.0
	})
	truck.apply_truck_profile({
		"name":"Two Axle Cleanup Check",
		"region":"India",
		"axles":2,
		"torque_nm":900.0,
		"power_kw":150.0,
		"max_speed_kmh":130.0
	})
	var stale_extra_axles := 0
	for child in truck.get_children():
		if child is VehicleWheel3D and str(child.name).begins_with("ExtraAxle"):
			stale_extra_axles += 1
	assert(stale_extra_axles == 0, "Rapid profile changes must detach obsolete axle nodes immediately")

	# Exercise every catalogue profile, not only the two representative examples.
	var career_script := load("res://scripts/career_manager.gd")
	assert(career_script != null, "Career manager must load for fleet profile coverage")
	var profiles: Dictionary = career_script.TRUCK_PROFILES
	assert(profiles.size() == 20, "Fleet regression must cover all 20 truck profiles")
	var generated_asset_profiles := {
		"starter_truck":"indian_haulage_truck.glb",
		"ashok_8x4":"indian_heavy_8x4.glb",
		"ashok_leyland_3520":"indian_rigid_4x2.glb",
		"bharat_6x2":"indian_longhaul_6x4.glb"
	}
	for asset_profile_id in generated_asset_profiles:
		var asset_profile: Dictionary = profiles[asset_profile_id]
		assert(str(asset_profile.get("visual_asset_key", "")) == str(generated_asset_profiles[asset_profile_id]), "Truck profile must map to its validated GLB asset: " + str(asset_profile_id))
	# Verify the real profile application path switches the loaded GLB, not just the loader helper.
	var visual_loader := truck.get_node_or_null("GeneratedVisualLoader") as GeneratedVehicleVisualLoader
	assert(visual_loader != null, "Truck scene must expose its generated visual loader")
	for asset_profile_id in generated_asset_profiles:
		var selected_profile: Dictionary = profiles[asset_profile_id]
		var expected_model_path := "res://assets/models/generated/" + str(generated_asset_profiles[asset_profile_id])
		truck.apply_truck_profile(selected_profile)
		await process_frame
		await process_frame
		assert(visual_loader.model_path == expected_model_path, "Selecting a mapped truck must request its own GLB: " + str(asset_profile_id))
		assert(visual_loader.loaded_model != null, "Selecting a mapped truck must load its GLB: " + str(asset_profile_id))
		assert(visual_loader.load_error.is_empty(), "Mapped truck GLB must load without errors: " + str(asset_profile_id))
	# Profiles without a real asset must unload the previous GLB and restore the procedural fallback.
	truck.apply_truck_profile(profiles["eicher_pro"])
	await process_frame
	await process_frame
	assert(visual_loader.model_path.is_empty(), "Unmapped truck profiles must select the procedural fallback")
	assert(visual_loader.loaded_model == null, "Unmapped truck profiles must unload the previous GLB")
	assert(cabin.visible, "Unmapped truck profile must restore the procedural cabin")
	assert((truck.get_node_or_null("Chassis") as MeshInstance3D).visible, "Unmapped truck profile must restore the procedural chassis")
	var indian_count := 0
	var european_count := 0
	for profile_id in profiles:
		var profile: Dictionary = profiles[profile_id]
		var region := str(profile.get("region", ""))
		var axles := int(profile.get("axles", 0))
		assert(region in ["India", "Europe"], "Every truck must declare a supported region: " + str(profile_id))
		assert(axles >= 2 and axles <= 4, "Every truck must have two to four axles: " + str(profile_id))
		truck.apply_truck_profile(profile)
		await process_frame
		assert(is_equal_approx(float(truck.max_forward_speed_kmh), clampf(float(profile.get("max_speed_kmh", 120.0)), 120.0, 220.0)), "Catalogue speed must be applied within the configured limit: " + str(profile_id))
		assert(is_equal_approx(float(truck.peak_torque_nm), float(profile.get("torque_nm", 0.0))), "Catalogue torque must be applied: " + str(profile_id))
		assert(european_style.visible == (region == "Europe"), "Regional cab treatment must match catalogue region: " + str(profile_id))
		var livery := details.get_node_or_null("TruckLiveryDesign") as Node3D
		assert(livery != null, "Every catalogue truck must receive a livery group: " + str(profile_id))
		var slogan := livery.get_node_or_null("TruckSlogan_Left") as Label3D
		assert(slogan != null and not slogan.text.strip_edges().is_empty(), "Every catalogue truck must receive a visible slogan: " + str(profile_id))
		var extra_axle_count := 0
		for child in truck.get_children():
			if child is VehicleWheel3D and str(child.name).begins_with("ExtraAxle"):
				extra_axle_count += 1
		assert(extra_axle_count == (axles - 2) * 2, "Visual/physics axle count must match truck profile: " + str(profile_id))
		if region == "India":
			indian_count += 1
		else:
			european_count += 1
	assert(indian_count == 12 and european_count == 8, "Fleet mix must remain 12 Indian and 8 European trucks")
	print("TRUCK_VISUAL_PROFILE_TESTS_PASSED: PBR maps, cabin detail, all 20 regional profiles, slogans, speed, torque and axles")
	quit(0)
