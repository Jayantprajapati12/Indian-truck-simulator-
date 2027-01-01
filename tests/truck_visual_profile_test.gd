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

	var truck_script := load("res://scripts/truck_controller.gd")
	assert(truck_script != null, "Truck controller script must load")
	var truck = truck_script.new()
	root.add_child(truck)
	await process_frame

	var cabin := truck.get_node_or_null("Cabin") as MeshInstance3D
	var details := truck.get_node_or_null("VisualDetails") as Node3D
	assert(cabin != null and cabin.mesh != null, "Truck cabin mesh must be generated")
	assert(details != null, "Truck exterior detail hierarchy must be generated")
	for detail_name in [
		"FrontWindscreen", "FrontGrille", "HeadlampLens_-1.0",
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
	print("TRUCK_VISUAL_PROFILE_TESTS_PASSED: PBR maps, cabin detail, regional styling and axle profile")
	quit(0)
