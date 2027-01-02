extends VehicleBody3D
class_name TruckController

@export_group("Engine and transmission")
@export var peak_torque_nm := 1250.0
@export var idle_rpm := 650.0
@export var redline_rpm := 2300.0
@export var upshift_rpm := 1950.0
@export var downshift_rpm := 950.0
@export var gear_ratios: Array[float] = [3.8, 2.45, 1.62, 1.18, 0.88, 0.68]
@export var final_drive_ratio := 4.1
@export var drivetrain_efficiency := 0.86
@export var wheel_radius_m := 0.48
@export var max_forward_speed_kmh := 120.0
@export var max_reverse_speed_kmh := 16.0
@export_group("Road handling")
@export var road_friction_slip := 2.8
@export var surface_response := 4.0
@export_group("Brakes and steering")
@export var service_brake_power := 210.0
@export var reverse_torque_nm := 650.0
@export var max_steering_angle := 0.42
@export var steering_response := 2.8
@export var high_speed_steering_factor := 0.42
@export var aerodynamic_drag_area_m2 := 5.8
@export var rolling_resistance_coefficient := 0.012
@export var lateral_stability_strength := 1.35
@export var abs_enabled := true
@export_group("Mass and condition")
@export var base_mass_kg := 7200.0
@export var cargo_mass_kg := 0.0
var towed_mass_kg := 0.0
@export var fuel_litres := 280.0
@export var tank_capacity_litres := 280.0

var current_speed_kmh := 0.0
var engine_rpm := 650.0
var current_gear := 1
var fuel_used_litres := 0.0
var engine_wear := 0.0
var brake_wear := 0.0
var brake_temperature_c := 35.0
var tyre_wear := 0.0
var tyre_quality_multiplier := 1.0
var oil_condition := 100.0
var transmission_condition := 100.0
var suspension_condition := 100.0
var odometer_km := 0.0
var indicator_left := false
var indicator_right := false
var hazards_enabled := false
var _indicator_turn_started := false
var engine_running := true
var controls_enabled := true
var reverse_selected := false
var manual_transmission := false
var road_surface_name := "Asphalt"
var mud_contamination := 0.0
var target_friction_slip := 2.8
var target_suspension_scale := 1.0
var weather_friction_multiplier := 1.0
var _wheel_nodes: Array[VehicleWheel3D] = []
var _extra_axles: Array[VehicleWheel3D] = []
var engine_power_kw := 210.0
var punctured_wheels: Array[String] = []
var _rough_surface_distance_m := 0.0
var _active_surface_contacts: Dictionary = {}
var _surface_contact_sequence := 0
var collision_damage := 0.0
var traffic_signal_brake_input := 0.0
var cruise_control_enabled := false
var cruise_target_speed_kmh := 0.0
var _puncture_rng := RandomNumberGenerator.new()
var cabin_steering_wheel: MeshInstance3D

const TRUCK_PAINT_SHADER := preload("res://shaders/truck_paint.gdshader")
const TRUCK_PAINT_ALBEDO := preload("res://assets/textures/truck/paint_albedo.svg")
const TRUCK_PAINT_NORMAL := preload("res://assets/textures/truck/paint_normal.svg")
const TRUCK_PAINT_ROUGHNESS := preload("res://assets/textures/truck/paint_roughness.svg")

# Region-specific paint choices and original liveries. Indices are saved per owned truck.
const INDIAN_PAINT_SCHEMES := [
	{"name":"Malwa Saffron", "color":Color(0.88, 0.31, 0.055)},
	{"name":"Peacock Teal", "color":Color(0.025, 0.36, 0.39)},
	{"name":"Royal Indigo", "color":Color(0.13, 0.19, 0.56)},
	{"name":"Forest Green", "color":Color(0.075, 0.31, 0.17)},
	{"name":"Ivory Pearl", "color":Color(0.82, 0.78, 0.66)},
	{"name":"Crimson Maroon", "color":Color(0.50, 0.035, 0.075)}
]
const EUROPEAN_PAINT_SCHEMES := [
	{"name":"Glacier Blue", "color":Color(0.075, 0.34, 0.62)},
	{"name":"Arctic Silver", "color":Color(0.55, 0.64, 0.72)},
	{"name":"Nordic White", "color":Color(0.84, 0.87, 0.90)},
	{"name":"Racing Red", "color":Color(0.66, 0.025, 0.045)},
	{"name":"Graphite Black", "color":Color(0.085, 0.105, 0.13)},
	{"name":"Alpine Green", "color":Color(0.055, 0.30, 0.25)}
]
const INDIAN_LIVERY_DESIGNS := [
	{"name":"Malwa Express", "slogan":"रास्ता लंबा, हौसला ऊँचा", "accent":Color(0.98, 0.70, 0.12), "stripe":Color(0.96, 0.91, 0.76)},
	{"name":"Desi Dharti", "slogan":"मिट्टी की खुशबू, मंज़िल की धुन", "accent":Color(0.92, 0.88, 0.70), "stripe":Color(0.20, 0.58, 0.32)},
	{"name":"Rajputana Leher", "slogan":"चलते पहिए, ऊँचे इरादे", "accent":Color(0.96, 0.47, 0.10), "stripe":Color(0.10, 0.55, 0.62)},
	{"name":"Punjab Power", "slogan":"मेहनत मेरी पहचान", "accent":Color(0.96, 0.86, 0.58), "stripe":Color(0.70, 0.055, 0.045)},
	{"name":"Apna Safar", "slogan":"अपना सफ़र, अपनी शान", "accent":Color(0.14, 0.52, 0.28), "stripe":Color(0.98, 0.72, 0.12)}
]
const EUROPEAN_LIVERY_DESIGNS := [
	{"name":"Nordic Stripe", "slogan":"BUILT FOR THE LONG HAUL", "accent":Color(0.82, 0.90, 0.98), "stripe":Color(0.035, 0.12, 0.22)},
	{"name":"Alpine Line", "slogan":"PRECISION IN MOTION", "accent":Color(0.94, 0.96, 0.98), "stripe":Color(0.08, 0.43, 0.62)},
	{"name":"Racing Grid", "slogan":"POWER MEETS CONTROL", "accent":Color(0.98, 0.86, 0.72), "stripe":Color(0.13, 0.14, 0.17)},
	{"name":"Midnight Tourer", "slogan":"MILES AHEAD", "accent":Color(0.68, 0.82, 0.94), "stripe":Color(0.36, 0.40, 0.46)},
	{"name":"Silver Arrow", "slogan":"ENGINEERED TO ENDURE", "accent":Color(0.98, 0.98, 0.98), "stripe":Color(0.70, 0.08, 0.055)}
]

static func _resolve_truck_appearance(profile: Dictionary) -> Dictionary:
	var is_european := str(profile.get("region", "India")) == "Europe"
	var paint_options: Array = EUROPEAN_PAINT_SCHEMES if is_european else INDIAN_PAINT_SCHEMES
	var design_options: Array = EUROPEAN_LIVERY_DESIGNS if is_european else INDIAN_LIVERY_DESIGNS
	var appearance_value: Variant = profile.get("appearance", {})
	var appearance: Dictionary = appearance_value if appearance_value is Dictionary else {}
	var paint_index := clampi(int(appearance.get("paint_index", 0)), 0, paint_options.size() - 1)
	var design_index := clampi(int(appearance.get("design_index", 0)), 0, design_options.size() - 1)
	var result: Dictionary = paint_options[paint_index].duplicate(true)
	result["paint_name"] = str(paint_options[paint_index].get("name", "Paint"))
	result["paint_color"] = paint_options[paint_index].get("color", Color.WHITE)
	var design: Dictionary = design_options[design_index]
	result["design_name"] = str(design.get("name", "Livery"))
	result["slogan"] = str(design.get("slogan", ""))
	result["accent"] = design.get("accent", Color.WHITE)
	result["stripe"] = design.get("stripe", Color.BLACK)
	result["paint_index"] = paint_index
	result["design_index"] = design_index
	result["region"] = "Europe" if is_european else "India"
	return result


static func get_appearance_option_counts(region: String) -> Vector2i:
	return Vector2i(EUROPEAN_PAINT_SCHEMES.size(), EUROPEAN_LIVERY_DESIGNS.size()) if region == "Europe" else Vector2i(INDIAN_PAINT_SCHEMES.size(), INDIAN_LIVERY_DESIGNS.size())


static func get_appearance_summary(profile: Dictionary) -> String:
	var appearance := _resolve_truck_appearance(profile)
	return "%s paint • %s design\n%s" % [str(appearance.get("paint_name", "Paint")), str(appearance.get("design_name", "Livery")), str(appearance.get("slogan", ""))]

const TRUCK_MODEL_NAMES := [
	"Tata 4018 Haulage", "BharatBenz 4228T", "Ashok Leyland 4825",
	"Eicher Pro 6048", "Volvo FH16 750", "Scania S770", "MAN TGX 18.640",
	"Mercedes-Benz Actros", "DAF XF 530", "Iveco S-Way", "Tata Signa 5530.S",
	"Eicher Pro 6035", "Tata Prima 5530.S", "Tata LPT 1918", "Ashok Leyland 3520",
	"Ashok Leyland 5525", "BharatBenz 5528TT", "Mahindra Blazo X 49",
	"Mercedes-Benz Arocs", "MAN TGS TGX 6x4"
]

static func get_catalogue_model_style_index(profile_name: String) -> int:
	return TRUCK_MODEL_NAMES.find(profile_name)

func _ready() -> void:
	gear_ratios = sanitize_gear_ratios(gear_ratios)
	current_gear = clamp_gear_index(current_gear, gear_ratios.size())
	add_to_group("player_truck")
	contact_monitor = true
	max_contacts_reported = 8
	_puncture_rng.randomize()
	var initial_mass := sanitize_vehicle_mass(base_mass_kg, cargo_mass_kg)
	base_mass_kg = initial_mass.x
	cargo_mass_kg = initial_mass.y
	mass = initial_mass.x + initial_mass.y
	for wheel_path in ["FrontLeftWheel", "FrontRightWheel", "RearLeftWheel", "RearRightWheel"]:
		var wheel := get_node_or_null(NodePath(wheel_path)) as VehicleWheel3D
		if wheel != null:
			_wheel_nodes.append(wheel)
			var wheel_name := str(wheel.name)
			var puncture_factor := 0.24 if wheel_name in punctured_wheels else 1.0
			wheel.wheel_friction_slip = road_friction_slip * puncture_factor
	_apply_rounded_body_meshes()
	_build_truck_detail_meshes()
	_apply_procedural_pbr_paint()
	_rebuild_suspension_hardware()

# Procedural 3D detail pass. These are real MeshInstance3D objects, not 2D sprites.
# Keep the geometry deliberately lightweight for Android; replace with authored
# high-detail GLB assets as those become available.
 
# Applies a reusable mobile-friendly PBR paint shader to the truck's painted panels.
# Authored image texture maps can replace this procedural material later without
# changing the truck scene hierarchy.
func _apply_procedural_pbr_paint() -> void:
	var paint := ShaderMaterial.new()
	paint.shader = TRUCK_PAINT_SHADER
	paint.set_shader_parameter("paint_color", Color(0.72, 0.08, 0.035, 1.0))
	paint.set_shader_parameter("metallic", 0.72)
	paint.set_shader_parameter("roughness", 0.28)
	paint.set_shader_parameter("clearcoat", 0.65)
	paint.set_shader_parameter("flake_scale", 180.0)
	paint.set_shader_parameter("flake_strength", 0.035)
	paint.set_shader_parameter("dirt_amount", 0.06)
	paint.set_shader_parameter("dirt_scale", 13.0)
	# Load authored PBR maps only as a complete set.
	paint.set_shader_parameter("albedo_texture", TRUCK_PAINT_ALBEDO)
	paint.set_shader_parameter("normal_texture", TRUCK_PAINT_NORMAL)
	paint.set_shader_parameter("roughness_texture", TRUCK_PAINT_ROUGHNESS)
	paint.set_shader_parameter("texture_uv_scale", Vector2(3.0, 2.0))
	paint.set_shader_parameter("normal_map_strength", 0.72)
	paint.set_shader_parameter("use_texture_maps", true)
	for node_path in ["Cabin", "Chassis"]:
		var panel := get_node_or_null(NodePath(node_path)) as MeshInstance3D
		if panel != null:
			panel.material_override = paint
	var details := get_node_or_null("VisualDetails") as Node3D
	if details != null:
		for panel_name in ["FrontBumper", "FrontGrille"]:
			var panel := details.get_node_or_null(NodePath(panel_name)) as MeshInstance3D
			if panel != null and panel_name == "FrontBumper":
				panel.material_override = paint

func _make_rounded_box_mesh(box_size: Vector3, bevel_radius: float, subdivisions: int = 8) -> ArrayMesh:
	var half_size := box_size * 0.5
	var radius := clampf(bevel_radius, 0.01, minf(half_size.x, minf(half_size.y, half_size.z)) * 0.45)
	var inner := half_size - Vector3.ONE * radius
	var normals: Array[Vector3] = [
		Vector3.RIGHT, Vector3.LEFT, Vector3.UP,
		Vector3.DOWN, Vector3.FORWARD, Vector3.BACK
	]
	var u_axes: Array[Vector3] = [
		Vector3.FORWARD, Vector3.BACK, Vector3.RIGHT,
		Vector3.RIGHT, Vector3.RIGHT, Vector3.LEFT
	]
	var v_axes: Array[Vector3] = [
		Vector3.UP, Vector3.UP, Vector3.FORWARD,
		Vector3.BACK, Vector3.UP, Vector3.UP
	]
	var face_sizes: Array[Vector2] = [
		Vector2(box_size.z, box_size.y), Vector2(box_size.z, box_size.y),
		Vector2(box_size.x, box_size.z), Vector2(box_size.x, box_size.z),
		Vector2(box_size.x, box_size.y), Vector2(box_size.x, box_size.y)
	]
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for face_index in range(normals.size()):
		var face_normal := normals[face_index]
		var u_axis := u_axes[face_index]
		var v_axis := v_axes[face_index]
		var face_size := face_sizes[face_index]
		var grid: Array[Vector3] = []
		var grid_normals: Array[Vector3] = []
		for y in range(subdivisions + 1):
			for x in range(subdivisions + 1):
				var uv := Vector2(float(x) / float(subdivisions), float(y) / float(subdivisions))
				var face_extent := half_size.x * absf(face_normal.x) + half_size.y * absf(face_normal.y) + half_size.z * absf(face_normal.z)
				var raw := face_normal * face_extent + u_axis * ((uv.x - 0.5) * face_size.x) + v_axis * ((uv.y - 0.5) * face_size.y)
				var clamped := Vector3(
					clampf(raw.x, -inner.x, inner.x),
					clampf(raw.y, -inner.y, inner.y),
					clampf(raw.z, -inner.z, inner.z)
				)
				var outward := raw - clamped
				var normal := outward.normalized() if outward.length_squared() > 0.000001 else face_normal
				grid.append(clamped + normal * radius)
				grid_normals.append(normal)
		for y in range(subdivisions):
			for x in range(subdivisions):
				var i0 := y * (subdivisions + 1) + x
				var i1 := i0 + 1
				var i2 := i0 + subdivisions + 2
				var i3 := i0 + subdivisions + 1
				for vertex_index in [i0, i1, i2, i0, i2, i3]:
					var local_x: int = vertex_index % (subdivisions + 1)
					var local_y := int(vertex_index / (subdivisions + 1))
					surface.set_normal(grid_normals[vertex_index])
					surface.set_uv(Vector2(float(local_x) / float(subdivisions), float(local_y) / float(subdivisions)))
					surface.add_vertex(grid[vertex_index])
	var rounded_mesh := surface.commit() as ArrayMesh
	return rounded_mesh

func _make_tapered_cab_mesh(profile: Dictionary = {}) -> ArrayMesh:
	# Super-elliptic cross sections provide distinct Indian bonnet-cab and
	# European flat-front cab silhouettes while remaining mobile-friendly.
	var rings: Array[Dictionary]
	if str(profile.get("region", "India")) == "Europe":
		rings = [
			{"z": -0.875, "width": 0.94, "bottom": -0.76, "top": 0.72},
			{"z": -0.72, "width": 0.98, "bottom": -0.76, "top": 0.775},
			{"z": -0.48, "width": 0.99, "bottom": -0.76, "top": 0.80},
			{"z": 0.62, "width": 0.99, "bottom": -0.76, "top": 0.80},
			{"z": 0.875, "width": 0.94, "bottom": -0.76, "top": 0.72}
		]
	else:
		rings = [
			{"z": -0.875, "width": 0.76, "bottom": -0.76, "top": 0.48},
			{"z": -0.72, "width": 0.91, "bottom": -0.76, "top": 0.70},
			{"z": -0.48, "width": 0.98, "bottom": -0.76, "top": 0.775},
			{"z": 0.62, "width": 0.98, "bottom": -0.76, "top": 0.775},
			{"z": 0.875, "width": 0.90, "bottom": -0.76, "top": 0.68}
		]
	# Each catalogue entry receives a repeatable cab proportion signature.
	# These are procedural visual variants, not substitutes for authored OEM models.
	var style_index := get_catalogue_model_style_index(str(profile.get("name", "")))
	if style_index < 0:
		style_index = 0
	# Distinct proportion sets give each catalogue entry a visibly different
	# cab width, roof height and nose/rear taper instead of a tiny hash offset.
	# These are still procedural variants; authored OEM meshes remain a separate task.
	var width_scales := [0.96, 1.02, 1.00, 0.94, 1.04, 1.03, 1.01, 1.02, 0.99, 1.00, 1.05, 0.95, 1.04, 0.92, 0.98, 1.03, 1.01, 1.05, 1.04, 1.02]
	var height_scales := [0.94, 0.98, 0.96, 0.92, 1.04, 1.06, 1.02, 1.00, 0.99, 1.01, 0.97, 0.93, 1.03, 0.90, 0.95, 0.99, 0.96, 1.00, 1.03, 1.01]
	var nose_scales := [0.82, 0.96, 0.90, 0.84, 1.00, 1.02, 0.98, 0.97, 0.95, 0.99, 0.88, 0.86, 0.91, 0.80, 0.87, 0.93, 0.89, 0.96, 1.01, 0.98]
	var style_phase := float(style_index) / 19.0
	var width_scale: float = width_scales[style_index]
	var height_scale: float = height_scales[style_index]
	var nose_scale: float = nose_scales[style_index]
	for ring_index in range(rings.size()):
		var ring: Dictionary = rings[ring_index]
		var end_ring := ring_index == 0 or ring_index == rings.size() - 1
		var ring_width := float(ring["width"]) * width_scale
		if end_ring:
			ring_width *= nose_scale
		ring["width"] = clampf(ring_width, 0.66, 1.08)
		var bottom := float(ring["bottom"])
		var top := float(ring["top"])
		ring["bottom"] = bottom * height_scale
		ring["top"] = top * height_scale + (style_phase - 0.5) * 0.035
		# Selected European entries get a longer, flatter front profile.
		if str(profile.get("region", "India")) == "Europe" and ring_index == 0:
			ring["z"] = float(ring["z"]) - 0.04 * nose_scale
		rings[ring_index] = ring

	# Interpolate each authored cab station into three longitudinal steps. The
	# silhouette stays controlled by the original proportions but avoids broad,
	# visibly flat panels between the five source cross-sections.
	var refined_rings: Array[Dictionary] = []
	const RING_SUBDIVISIONS := 3
	for ring_index in range(rings.size() - 1):
		var start_ring: Dictionary = rings[ring_index]
		var end_ring: Dictionary = rings[ring_index + 1]
		for subdivision in range(RING_SUBDIVISIONS):
			var blend := float(subdivision) / float(RING_SUBDIVISIONS)
			refined_rings.append({
				"z": lerpf(float(start_ring["z"]), float(end_ring["z"]), blend),
				"width": lerpf(float(start_ring["width"]), float(end_ring["width"]), blend),
				"bottom": lerpf(float(start_ring["bottom"]), float(end_ring["bottom"]), blend),
				"top": lerpf(float(start_ring["top"]), float(end_ring["top"]), blend)
			})
	refined_rings.append(rings[rings.size() - 1])
	rings = refined_rings

	const SEGMENTS := 48
	const EXPONENT := 3.2
	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()
	for ring_index in range(rings.size()):
		var ring: Dictionary = rings[ring_index]
		var half_height := (float(ring.top) - float(ring.bottom)) * 0.5
		var centre_y := (float(ring.top) + float(ring.bottom)) * 0.5
		for segment in range(SEGMENTS):
			var angle := TAU * float(segment) / float(SEGMENTS)
			var cosine := cos(angle)
			var sine := sin(angle)
			var x := signf(cosine) * pow(absf(cosine), 2.0 / EXPONENT) * float(ring.width)
			var y := centre_y + signf(sine) * pow(absf(sine), 2.0 / EXPONENT) * half_height
			vertices.append(Vector3(x, y, float(ring.z)))
	for ring_index in range(rings.size() - 1):
		for segment in range(SEGMENTS):
			var next_segment := (segment + 1) % SEGMENTS
			var a := ring_index * SEGMENTS + segment
			var b := ring_index * SEGMENTS + next_segment
			var c := (ring_index + 1) * SEGMENTS + next_segment
			var d := (ring_index + 1) * SEGMENTS + segment
			indices.append_array(PackedInt32Array([a, b, c, a, c, d]))
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in indices:
		var ring_index := int(index / SEGMENTS)
		var segment_index := index % SEGMENTS
		surface.set_uv(Vector2(float(segment_index) / float(SEGMENTS), float(ring_index) / float(rings.size() - 1)))
		surface.add_vertex(vertices[index])
	surface.generate_normals()
	return surface.commit() as ArrayMesh

func _rebuild_suspension_hardware() -> void:
	var previous := get_node_or_null("SuspensionHardware")
	if previous != null:
		previous.name = "RetiredSuspensionHardware"
		previous.queue_free()
	var hardware := Node3D.new()
	hardware.name = "SuspensionHardware"
	add_child(hardware)
	var steel := _visual_material(Color(0.16, 0.18, 0.20), 0.72, 0.68)
	var spring_steel := _visual_material(Color(0.38, 0.42, 0.45), 0.34, 0.82)
	for wheel in _wheel_nodes:
		if wheel.position.x > 0.0:
			continue
		var axle_z := wheel.position.z
		for side in [-1.0, 1.0]:
			var leaf := BoxMesh.new()
			leaf.size = Vector3(0.13, 0.085, 1.58 if axle_z > 0.0 else 1.20)
			var leaf_node := MeshInstance3D.new()
			leaf_node.name = "LeafSpring_%s_%s" % [str(side), str(axle_z)]
			leaf_node.mesh = leaf
			leaf_node.position = Vector3(side * 0.78, 0.31, axle_z)
			leaf_node.material_override = steel
			hardware.add_child(leaf_node)
			var shock_mesh := CylinderMesh.new()
			shock_mesh.top_radius = 0.065
			shock_mesh.bottom_radius = 0.085
			shock_mesh.height = 0.48
			shock_mesh.radial_segments = 12
			var shock := MeshInstance3D.new()
			shock.name = "SuspensionDamper_%s_%s" % [str(side), str(axle_z)]
			shock.mesh = shock_mesh
			shock.position = Vector3(side * 0.72, 0.62, axle_z)
			shock.material_override = spring_steel
			hardware.add_child(shock)
			var coil_mesh := TorusMesh.new()
			coil_mesh.inner_radius = 0.085
			coil_mesh.outer_radius = 0.13
			coil_mesh.rings = 8
			coil_mesh.ring_segments = 8
			var coil := MeshInstance3D.new()
			coil.name = "SuspensionCoil_%s_%s" % [str(side), str(axle_z)]
			coil.mesh = coil_mesh
			coil.rotation.x = PI * 0.5
			coil.position = Vector3(side * 0.72, 0.62, axle_z)
			coil.material_override = spring_steel
			hardware.add_child(coil)

func _apply_rounded_body_meshes() -> void:
	var cabin := get_node_or_null("Cabin") as MeshInstance3D
	if cabin != null:
		cabin.mesh = _make_tapered_cab_mesh()
	var chassis := get_node_or_null("Chassis") as MeshInstance3D
	if chassis != null:
		chassis.mesh = _make_rounded_box_mesh(Vector3(2.15, 0.65, 4.5), 0.055, 6)

func _add_fender_arch(parent: Node3D, arch_name: String, side: float, wheel_z: float, material: Material) -> void:
	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()
	const SEGMENTS := 20
	var centre_y := 0.48
	var inner_radius := 0.55
	var outer_radius := 0.70
	for segment in range(SEGMENTS + 1):
		var angle := PI * float(segment) / float(SEGMENTS)
		for radius in [inner_radius, outer_radius]:
			var y: float = centre_y + sin(angle) * radius
			var z: float = wheel_z + cos(angle) * radius
			vertices.append(Vector3(side * 1.075, y, z))
	for segment in range(SEGMENTS):
		var a := segment * 2
		var b := a + 1
		var c := a + 3
		var d := a + 2
		indices.append_array(PackedInt32Array([a, b, c, a, c, d]))
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in indices:
		surface.add_vertex(vertices[index])
	surface.generate_normals()
	var arch := MeshInstance3D.new()
	arch.name = arch_name
	arch.mesh = surface.commit()
	arch.material_override = material
	parent.add_child(arch)

func _build_truck_detail_meshes() -> void:
	if get_node_or_null("VisualDetails") != null:
		return
	var details := Node3D.new()
	details.name = "VisualDetails"
	add_child(details)

	var glass := _visual_material(Color(0.055, 0.13, 0.17, 0.82), 0.16, 0.18, true)
	var dark_metal := _visual_material(Color(0.075, 0.085, 0.09), 0.72, 0.72)
	var chrome := _visual_material(Color(0.52, 0.57, 0.60), 0.24, 0.82)
	var rubber := _visual_material(Color(0.035, 0.038, 0.04), 0.96, 0.0)
	var lamp := _visual_material(Color(0.88, 0.91, 0.78), 0.18, 0.05)
	var mirror_shell := _visual_material(Color(0.035, 0.042, 0.048), 0.42, 0.62)
	var mirror_surface := _visual_material(Color(0.34, 0.39, 0.42), 0.12, 0.88)
	lamp.emission_enabled = true
	lamp.emission = Color(0.82, 0.86, 0.68)
	lamp.emission_energy_multiplier = 0.55
	var signal_mat := _visual_material(Color(1.0, 0.30, 0.035), 0.3, 0.05)
	var red_mat := _visual_material(Color(0.72, 0.025, 0.018), 0.28, 0.05)

	# Windscreen, side glazing and rear cab glass.
	_add_visual_box(details, "FrontWindscreen", Vector3(0, 2.22, -1.965), Vector3(1.72, 0.76, 0.075), glass, Vector3(-0.16, 0, 0))
	_add_visual_box(details, "LeftSideGlass", Vector3(-1.015, 2.20, -1.02), Vector3(0.065, 0.70, 1.20), glass)
	_add_visual_box(details, "RightSideGlass", Vector3(1.015, 2.20, -1.02), Vector3(0.065, 0.70, 1.20), glass)
	_add_visual_box(details, "RearCabGlass", Vector3(0, 2.20, -0.16), Vector3(1.55, 0.62, 0.06), glass)

	# Windscreen framing and split glass panels add depth to the cab front.
	_add_visual_box(details, "WindscreenUpperSeal", Vector3(0.0, 2.605, -1.975), Vector3(1.78, 0.055, 0.055), dark_metal)
	_add_visual_box(details, "WindscreenLowerSeal", Vector3(0.0, 1.835, -1.975), Vector3(1.78, 0.055, 0.055), dark_metal)
	_add_visual_box(details, "WindscreenCentreDivider", Vector3(0.0, 2.22, -2.012), Vector3(0.045, 0.72, 0.045), dark_metal)
	for side in [-1.0, 1.0]:
		_add_visual_box(details, "WindscreenSidePillar_%s" % str(side), Vector3(side * 0.89, 2.22, -1.91), Vector3(0.075, 0.80, 0.11), chrome, Vector3(-0.16, 0.0, side * -0.08))
		_add_visual_box(details, "SideWindowLowerSeal_%s" % str(side), Vector3(side * 1.052, 1.835, -1.02), Vector3(0.055, 0.045, 1.22), dark_metal)
		_add_visual_box(details, "SideWindowFrontPillar_%s" % str(side), Vector3(side * 1.05, 2.20, -1.62), Vector3(0.055, 0.72, 0.08), chrome)
		_add_visual_box(details, "SideWindowRearPillar_%s" % str(side), Vector3(side * 1.05, 2.20, -0.43), Vector3(0.055, 0.72, 0.08), chrome)

	# Front fascia, grille slats, bumper and lighting.
	_add_visual_box(details, "FrontGrille", Vector3(0, 1.08, -1.965), Vector3(1.02, 0.48, 0.07), dark_metal)
	for slat in range(5):
		_add_visual_box(details, "GrilleSlat_%d" % slat, Vector3(0, 0.91 + slat * 0.085, -2.012), Vector3(0.94, 0.025, 0.025), chrome)
	_add_visual_box(details, "FrontBumper", Vector3(0, 0.72, -2.12), Vector3(2.22, 0.22, 0.20), chrome)

	_add_visual_box(details, "GrilleUpperTrim", Vector3(0.0, 1.345, -2.02), Vector3(1.12, 0.045, 0.035), chrome)
	_add_visual_box(details, "GrilleLowerTrim", Vector3(0.0, 0.815, -2.02), Vector3(1.12, 0.045, 0.035), chrome)
	for side in [-1.0, 1.0]:
		_add_visual_box(details, "GrilleSideTrim_%s" % str(side), Vector3(side * 0.54, 1.08, -2.02), Vector3(0.045, 0.55, 0.035), chrome)
		_add_visual_box(details, "HeadlampHousing_%s" % str(side), Vector3(side * 0.79, 1.23, -2.055), Vector3(0.40, 0.29, 0.07), dark_metal)
		_add_visual_box(details, "HeadlampLens_%s" % str(side), Vector3(side * 0.79, 1.23, -2.10), Vector3(0.32, 0.21, 0.035), lamp)
		_add_visual_box(details, "BumperEndCap_%s" % str(side), Vector3(side * 1.12, 0.72, -2.12), Vector3(0.18, 0.25, 0.23), dark_metal)
		_add_visual_box(details, "BumperCornerMarker_%s" % str(side), Vector3(side * 1.20, 0.76, -2.245), Vector3(0.08, 0.10, 0.025), signal_mat)
	for side in [-1.0, 1.0]:
		_add_visual_box(details, "Headlamp_%s" % str(side), Vector3(side * 0.78, 1.22, -2.015), Vector3(0.36, 0.25, 0.075), lamp)
		_add_visual_box(details, "Indicator_%s" % str(side), Vector3(side * 0.98, 0.99, -2.02), Vector3(0.16, 0.10, 0.06), signal_mat)
		_add_visual_box(details, "CabStep_%s" % str(side), Vector3(side * 1.12, 0.54, -0.70), Vector3(0.22, 0.12, 0.76), dark_metal)
		_add_visual_box(details, "FuelTank_%s" % str(side), Vector3(side * 0.91, 0.49, 0.42), Vector3(0.25, 0.48, 1.05), chrome)
		_add_visual_box(details, "RearLamp_%s" % str(side), Vector3(side * 0.91, 0.82, 2.23), Vector3(0.15, 0.32, 0.08), red_mat)

	# Door seams/handles and exhaust stack.
	for side in [-1.0, 1.0]:
		_add_visual_box(details, "DoorHandle_%s" % str(side), Vector3(side * 1.025, 1.73, -0.48), Vector3(0.035, 0.055, 0.20), chrome)
		_add_visual_box(details, "DoorFrontSeam_%s" % str(side), Vector3(side * 1.04, 1.30, -1.42), Vector3(0.035, 0.90, 0.035), dark_metal)
		_add_visual_box(details, "DoorRearSeam_%s" % str(side), Vector3(side * 1.04, 1.30, -0.24), Vector3(0.035, 0.90, 0.035), dark_metal)
		_add_visual_box(details, "CabLowerSill_%s" % str(side), Vector3(side * 1.04, 0.78, -0.78), Vector3(0.10, 0.09, 1.45), chrome)
		_add_visual_box(details, "ExhaustStack_%s" % str(side), Vector3(side * 0.88, 1.66, 0.72), Vector3(0.12, 1.45, 0.12), dark_metal)
		_add_visual_box(details, "ExhaustTip_%s" % str(side), Vector3(side * 0.88, 2.40, 0.72), Vector3(0.16, 0.12, 0.16), chrome)

	# Make the existing mirror placeholders visible and add reflective faces.
	for mirror_name in ["LeftMirror", "RightMirror"]:
		var mirror := get_node_or_null(mirror_name) as MeshInstance3D
		if mirror != null:
			mirror.visible = true
			mirror.material_override = dark_metal
	var left_mirror := get_node_or_null("LeftMirror") as MeshInstance3D
	var right_mirror := get_node_or_null("RightMirror") as MeshInstance3D
	if left_mirror != null:
		_add_visual_box(details, "LeftMirrorHousing", Vector3(-1.25, 2.05, -1.65), Vector3(0.13, 0.40, 0.34), mirror_shell)
		_add_visual_box(details, "LeftMirrorGlass", Vector3(-1.322, 2.05, -1.65), Vector3(0.025, 0.31, 0.25), mirror_surface, Vector3(0.0, 0.0, -0.08))
		_add_visual_box(details, "LeftConvexMirrorHousing", Vector3(-1.25, 1.78, -1.64), Vector3(0.11, 0.18, 0.24), mirror_shell)
		_add_visual_box(details, "LeftConvexMirrorGlass", Vector3(-1.312, 1.78, -1.64), Vector3(0.022, 0.12, 0.17), mirror_surface)
	if right_mirror != null:
		_add_visual_box(details, "RightMirrorHousing", Vector3(1.25, 2.05, -1.65), Vector3(0.13, 0.40, 0.34), mirror_shell)
		_add_visual_box(details, "RightMirrorGlass", Vector3(1.322, 2.05, -1.65), Vector3(0.025, 0.31, 0.25), mirror_surface, Vector3(0.0, 0.0, 0.08))
		_add_visual_box(details, "RightConvexMirrorHousing", Vector3(1.25, 1.78, -1.64), Vector3(0.11, 0.18, 0.24), mirror_shell)
		_add_visual_box(details, "RightConvexMirrorGlass", Vector3(1.312, 1.78, -1.64), Vector3(0.022, 0.12, 0.17), mirror_surface)
	# A small interior rear-view mirror sits below the upper windscreen frame.
	_add_visual_box(details, "InteriorRearViewMirrorMount", Vector3(0.0, 2.53, -1.72), Vector3(0.045, 0.10, 0.08), mirror_shell)
	_add_visual_box(details, "InteriorRearViewMirrorHousing", Vector3(0.0, 2.46, -1.68), Vector3(0.34, 0.10, 0.055), mirror_shell)
	_add_visual_box(details, "InteriorRearViewMirrorGlass", Vector3(0.0, 2.46, -1.645), Vector3(0.27, 0.065, 0.018), mirror_surface)

	# Mirror support arms and windscreen wiper hardware.
	for side in [-1.0, 1.0]:
		_add_visual_box(details, "MirrorSupportArm_%s" % str(side), Vector3(side * 1.16, 1.93, -1.63), Vector3(0.055, 0.055, 0.55), chrome, Vector3(0.0, side * 0.18, -0.12))
		_add_visual_box(details, "FuelTankStrap_%s" % str(side), Vector3(side * 1.045, 0.49, 0.42), Vector3(0.035, 0.50, 0.09), dark_metal)
		for step_index in range(4):
			_add_visual_box(details, "CabStepGrip_%s_%d" % [str(side), step_index], Vector3(side * 1.235, 0.49, -1.00 + float(step_index) * 0.19), Vector3(0.025, 0.025, 0.12), chrome)
	# Animated wiper arms and blades are created by the main weather controller.
	# Indian heavy-truck cab accents: sun visor, roof marker bar, grille badge and door panel seams.
	_add_visual_box(details, "CabSunVisor", Vector3(0.0, 2.59, -1.88), Vector3(1.92, 0.12, 0.34), dark_metal, Vector3(-0.08, 0.0, 0.0))
	_add_visual_box(details, "CabRoofMarkerBar", Vector3(0.0, 2.57, -1.70), Vector3(1.48, 0.07, 0.08), chrome)
	_add_visual_box(details, "GrilleCentreBadge", Vector3(0.0, 1.12, -2.055), Vector3(0.20, 0.20, 0.045), signal_mat)
	for side in [-1.0, 1.0]:
		_add_visual_box(details, "DoorLowerPanel_%s" % str(side), Vector3(side * 1.035, 1.04, -0.60), Vector3(0.045, 0.42, 1.12), dark_metal)
		_add_visual_box(details, "CabWindowDivider_%s" % str(side), Vector3(side * 1.055, 2.20, -1.02), Vector3(0.045, 0.72, 0.055), chrome)
		_add_visual_box(details, "CabCornerGrabHandle_%s" % str(side), Vector3(side * 1.075, 1.82, -1.63), Vector3(0.05, 0.32, 0.07), chrome)
	_build_cabin_interior()

	# Extra exterior details: wheel-arch guards, frame rails, roof markers and rear chassis.
	for side in [-1.0, 1.0]:
		_add_visual_box(details, "ChassisSideRail_%s" % str(side), Vector3(side * 1.04, 0.48, 0.12), Vector3(0.12, 0.20, 3.65), dark_metal)
		_add_visual_box(details, "FrontWheelMudguard_%s" % str(side), Vector3(side * 1.04, 0.88, -1.55), Vector3(0.16, 0.12, 1.20), dark_metal)
		_add_visual_box(details, "RearWheelMudguard_%s" % str(side), Vector3(side * 1.04, 0.88, 1.55), Vector3(0.16, 0.12, 1.20), dark_metal)
		_add_visual_box(details, "RearSplashFlap_%s" % str(side), Vector3(side * 1.02, 0.36, 2.35), Vector3(0.48, 0.62, 0.07), rubber)
		_add_visual_box(details, "CabRoofMarker_%s" % str(side), Vector3(side * 0.72, 2.58, -1.72), Vector3(0.18, 0.10, 0.08), signal_mat)
		_add_visual_box(details, "SideReflector_%s" % str(side), Vector3(side * 1.12, 0.86, 0.98), Vector3(0.045, 0.12, 0.24), signal_mat)
	_add_visual_box(details, "RearChassisCrossMember", Vector3(0.0, 0.47, 2.24), Vector3(2.0, 0.20, 0.16), dark_metal)
	_add_visual_box(details, "RearTowPlate", Vector3(0.0, 0.39, 2.36), Vector3(0.72, 0.12, 0.12), chrome)
	_add_visual_box(details, "RoofVisor", Vector3(0.0, 2.54, -1.96), Vector3(1.88, 0.12, 0.20), dark_metal)
	# Metallic hubs follow each wheel's suspension and rotation.
	for wheel_path in ["FrontLeftWheel", "FrontRightWheel", "RearLeftWheel", "RearRightWheel"]:
		var wheel := get_node_or_null(NodePath(wheel_path)) as VehicleWheel3D
		if wheel != null:
			_add_wheel_hub(wheel, chrome, dark_metal)
			_add_tyre_tread_blocks(wheel, rubber)
			_add_tyre_sidewall_details(wheel, rubber, chrome)
			var side := -1.0 if wheel.position.x < 0.0 else 1.0
			if wheel.position.z > 0.0:
				_add_visual_rear_dual_tyre(wheel, rubber, chrome, side)
			_add_fender_arch(details, "WheelArch_%s" % wheel.name, side, wheel.position.z, dark_metal)

func _build_cabin_interior() -> void:
	if get_node_or_null("CabinInterior") != null:
		return
	var interior := Node3D.new()
	interior.name = "CabinInterior"
	add_child(interior)
	var dash_material := _visual_material(Color(0.055, 0.065, 0.07), 0.78, 0.12)
	var trim_material := _visual_material(Color(0.20, 0.22, 0.23), 0.48, 0.42)
	var seat_material := _visual_material(Color(0.095, 0.105, 0.11), 0.92, 0.0)
	var display_material := _visual_material(Color(0.025, 0.11, 0.13), 0.3, 0.08)
	_add_visual_box(interior, "Dashboard", Vector3(0.0, 1.34, -1.48), Vector3(1.82, 0.34, 0.48), dash_material)
	_add_visual_box(interior, "InstrumentHood", Vector3(-0.48, 1.57, -1.27), Vector3(0.76, 0.16, 0.30), dash_material)
	_add_visual_box(interior, "CentreConsole", Vector3(0.52, 1.12, -0.92), Vector3(0.48, 0.30, 0.72), trim_material)
	_add_visual_box(interior, "InstrumentDisplay", Vector3(-0.48, 1.49, -1.105), Vector3(0.55, 0.12, 0.025), display_material)
	_add_visual_box(interior, "CentreDisplay", Vector3(0.52, 1.47, -1.24), Vector3(0.28, 0.19, 0.025), display_material)
	var readout := Label3D.new()
	readout.name = "InstrumentReadout"
	readout.position = Vector3(-0.48, 1.50, -1.085)
	readout.rotation.x = deg_to_rad(-8.0)
	readout.pixel_size = 0.0018
	readout.font_size = 30
	readout.outline_size = 3
	readout.modulate = Color(0.35, 0.95, 0.82)
	readout.text = "000 km/h  |  0000 RPM"
	interior.add_child(readout)
	var steering_wheel := MeshInstance3D.new()
	steering_wheel.name = "SteeringWheel"
	cabin_steering_wheel = steering_wheel
	var steering_ring := TorusMesh.new()
	steering_ring.inner_radius = 0.235
	steering_ring.outer_radius = 0.285
	steering_ring.rings = 10
	steering_ring.ring_segments = 24
	steering_wheel.mesh = steering_ring
	steering_wheel.position = Vector3(-0.48, 1.48, -0.96)
	steering_wheel.material_override = trim_material
	interior.add_child(steering_wheel)
	for spoke_index in range(3):
		var spoke_angle := TAU * float(spoke_index) / 3.0 - PI * 0.5
		var spoke := MeshInstance3D.new()
		spoke.name = "SteeringWheelSpoke_%d" % spoke_index
		var spoke_mesh := BoxMesh.new()
		spoke_mesh.size = Vector3(0.045, 0.245, 0.055)
		spoke.mesh = spoke_mesh
		spoke.position = Vector3(cos(spoke_angle) * 0.125, sin(spoke_angle) * 0.125, 0.0)
		spoke.rotation.z = spoke_angle + PI * 0.5
		spoke.material_override = trim_material
		steering_wheel.add_child(spoke)
	var wheel_hub := MeshInstance3D.new()
	wheel_hub.name = "SteeringWheelCentreHub"
	var wheel_hub_mesh := CylinderMesh.new()
	wheel_hub_mesh.top_radius = 0.075
	wheel_hub_mesh.bottom_radius = 0.075
	wheel_hub_mesh.height = 0.07
	wheel_hub.mesh = wheel_hub_mesh
	wheel_hub.rotation.x = PI * 0.5
	wheel_hub.material_override = dash_material
	steering_wheel.add_child(wheel_hub)
	# Separate analogue dials give the driver a readable instrument cluster.
	for gauge_index in range(3):
		var gauge := MeshInstance3D.new()
		gauge.name = "InstrumentGauge_%d" % gauge_index
		var gauge_mesh := CylinderMesh.new()
		gauge_mesh.top_radius = 0.105 if gauge_index < 2 else 0.075
		gauge_mesh.bottom_radius = gauge_mesh.top_radius
		gauge_mesh.height = 0.025
		gauge_mesh.radial_segments = 24
		gauge.mesh = gauge_mesh
		gauge.position = Vector3(-0.78 + float(gauge_index) * 0.30, 1.52, -1.095)
		gauge.rotation.x = PI * 0.5
		gauge.material_override = display_material
		interior.add_child(gauge)
		var gauge_ring := MeshInstance3D.new()
		gauge_ring.name = "InstrumentGaugeRing_%d" % gauge_index
		var ring_mesh := TorusMesh.new()
		ring_mesh.inner_radius = 0.09 if gauge_index < 2 else 0.06
		ring_mesh.outer_radius = 0.115 if gauge_index < 2 else 0.085
		gauge_ring.mesh = ring_mesh
		gauge_ring.position = gauge.position + Vector3(0.0, 0.0, 0.018)
		gauge_ring.material_override = trim_material
		interior.add_child(gauge_ring)
	var steering_column := MeshInstance3D.new()
	steering_column.name = "SteeringColumn"
	var column_mesh := CylinderMesh.new()
	column_mesh.top_radius = 0.055
	column_mesh.bottom_radius = 0.075
	column_mesh.height = 0.48
	steering_column.mesh = column_mesh
	steering_column.position = Vector3(-0.48, 1.35, -0.82)
	steering_column.rotation.x = PI * 0.5
	steering_column.material_override = trim_material
	interior.add_child(steering_column)
	for seat_side in [-1.0, 1.0]:
		var seat_x: float = seat_side * 0.52
		_add_visual_box(interior, "SeatBase_%s" % str(seat_side), Vector3(seat_x, 0.96, -0.02), Vector3(0.58, 0.18, 0.72), seat_material)
		_add_visual_box(interior, "SeatBack_%s" % str(seat_side), Vector3(seat_x, 1.34, 0.28), Vector3(0.58, 0.72, 0.18), seat_material, Vector3(-0.12, 0.0, 0.0))
	var gear_lever := MeshInstance3D.new()
	gear_lever.name = "GearLever"
	var lever_mesh := CylinderMesh.new()
	lever_mesh.top_radius = 0.035
	lever_mesh.bottom_radius = 0.045
	lever_mesh.height = 0.38
	gear_lever.mesh = lever_mesh
	gear_lever.position = Vector3(0.35, 1.25, -0.55)
	gear_lever.material_override = trim_material
	interior.add_child(gear_lever)
	_add_visual_box(interior, "DoorTrimLeft", Vector3(-0.94, 1.25, -0.65), Vector3(0.10, 0.48, 1.25), dash_material)
	_add_visual_box(interior, "DoorTrimRight", Vector3(0.94, 1.25, -0.65), Vector3(0.10, 0.48, 1.25), dash_material)

	# Driver controls: pedal faces, stalks, handbrake and a detailed gear knob.
	var pedal_material := _visual_material(Color(0.12, 0.13, 0.14), 0.52, 0.35)
	for pedal_index in range(3):
		var pedal := MeshInstance3D.new()
		pedal.name = "DriverPedal_%d" % pedal_index
		var pedal_mesh := BoxMesh.new()
		pedal_mesh.size = Vector3(0.12 if pedal_index == 1 else 0.10, 0.20, 0.035)
		pedal.mesh = pedal_mesh
		pedal.position = Vector3(-0.88 + float(pedal_index) * 0.18, 0.91, -1.12)
		pedal.rotation.x = deg_to_rad(-18.0)
		pedal.material_override = pedal_material
		interior.add_child(pedal)
		_add_visual_box(interior, "PedalGrip_%d" % pedal_index, pedal.position + Vector3(0.0, 0.0, -0.022), Vector3(0.075, 0.025, 0.012), trim_material)
	var gear_knob := MeshInstance3D.new()
	gear_knob.name = "GearLeverKnob"
	var knob_mesh := SphereMesh.new()
	knob_mesh.radius = 0.075
	knob_mesh.height = 0.14
	knob_mesh.radial_segments = 16
	gear_knob.mesh = knob_mesh
	gear_knob.position = Vector3(0.35, 1.47, -0.55)
	gear_knob.material_override = seat_material
	interior.add_child(gear_knob)
	var handbrake := MeshInstance3D.new()
	handbrake.name = "ParkingBrakeLever"
	var handbrake_mesh := CylinderMesh.new()
	handbrake_mesh.top_radius = 0.025
	handbrake_mesh.bottom_radius = 0.035
	handbrake_mesh.height = 0.32
	handbrake.mesh = handbrake_mesh
	handbrake.position = Vector3(0.05, 1.20, -0.48)
	handbrake.rotation.z = deg_to_rad(-18.0)
	handbrake.material_override = trim_material
	interior.add_child(handbrake)
	# HVAC vents, rotary knobs and switch banks on the centre dashboard.
	for vent_index in range(3):
		var vent_x := 0.18 + float(vent_index) * 0.22
		_add_visual_box(interior, "DashboardAirVent_%d" % vent_index, Vector3(vent_x, 1.49, -1.215), Vector3(0.15, 0.075, 0.025), trim_material)
		for slat_index in range(3):
			_add_visual_box(interior, "DashboardVentSlat_%d_%d" % [vent_index, slat_index], Vector3(vent_x, 1.465 + float(slat_index) * 0.022, -1.232), Vector3(0.12, 0.008, 0.008), dash_material)
	for knob_index in range(3):
		var control_knob := MeshInstance3D.new()
		control_knob.name = "DashboardControlKnob_%d" % knob_index
		var control_mesh := CylinderMesh.new()
		control_mesh.top_radius = 0.035
		control_mesh.bottom_radius = 0.035
		control_mesh.height = 0.035
		control_mesh.radial_segments = 12
		control_knob.mesh = control_mesh
		control_knob.rotation.x = PI * 0.5
		control_knob.position = Vector3(0.30 + float(knob_index) * 0.16, 1.30, -1.235)
		control_knob.material_override = trim_material
		interior.add_child(control_knob)
	for switch_index in range(5):
		_add_visual_box(interior, "DashboardSwitch_%d" % switch_index, Vector3(0.18 + float(switch_index) * 0.12, 1.20, -1.235), Vector3(0.065, 0.045, 0.025), trim_material)
	# Seat headrests and side bolsters make the two cab seats less block-like.
	for seat_side in [-1.0, 1.0]:
		var seat_x: float = seat_side * 0.52
		var seat_suffix := "%.1f" % seat_side
		_add_visual_box(interior, "SeatHeadrest_%s" % seat_suffix, Vector3(seat_x, 1.78, 0.32), Vector3(0.34, 0.22, 0.15), seat_material)
		_add_visual_box(interior, "SeatLeftBolster_%s" % seat_suffix, Vector3(seat_x - 0.25, 1.36, 0.28), Vector3(0.09, 0.52, 0.20), seat_material, Vector3(-0.12, 0.0, 0.0))
		_add_visual_box(interior, "SeatRightBolster_%s" % seat_suffix, Vector3(seat_x + 0.25, 1.36, 0.28), Vector3(0.09, 0.52, 0.20), seat_material, Vector3(-0.12, 0.0, 0.0))
		_add_visual_box(interior, "SeatBelt_%s" % seat_suffix, Vector3(seat_x + 0.18, 1.35, 0.15), Vector3(0.035, 0.58, 0.025), trim_material, Vector3(-0.10, 0.0, 0.0))
	# Transparent side and rear cab glazing: the driver can glance toward
	# either side window and see traffic approaching from behind.
	var cab_glass := StandardMaterial3D.new()
	cab_glass.albedo_color = Color(0.30, 0.48, 0.58, 0.16)
	cab_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cab_glass.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	cab_glass.roughness = 0.12
	cab_glass.metallic = 0.18
	cab_glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	for glass_side in [-1.0, 1.0]:
		var side_glass := MeshInstance3D.new()
		side_glass.name = "CabSideWindow_%s" % str(glass_side)
		var side_glass_mesh := BoxMesh.new()
		side_glass_mesh.size = Vector3(0.025, 0.56, 1.18)
		side_glass.mesh = side_glass_mesh
		side_glass.position = Vector3(glass_side * 0.985, 1.78, -0.62)
		side_glass.material_override = cab_glass
		interior.add_child(side_glass)
	var rear_glass := MeshInstance3D.new()
	rear_glass.name = "CabRearWindow"
	var rear_glass_mesh := BoxMesh.new()
	rear_glass_mesh.size = Vector3(1.70, 0.58, 0.025)
	rear_glass.mesh = rear_glass_mesh
	rear_glass.position = Vector3(0.0, 1.78, 0.62)
	rear_glass.material_override = cab_glass
	interior.add_child(rear_glass)
	# Door pulls and manual window crank details.
	for side in [-1.0, 1.0]:
		_add_visual_box(interior, "InteriorDoorPull_%s" % str(side), Vector3(side * 0.90, 1.39, -0.50), Vector3(0.06, 0.045, 0.28), trim_material)
		_add_visual_box(interior, "WindowCrankArm_%s" % str(side), Vector3(side * 0.88, 1.25, -0.32), Vector3(0.025, 0.16, 0.025), trim_material)
		_add_visual_box(interior, "WindowCrankHandle_%s" % str(side), Vector3(side * 0.88, 1.34, -0.32), Vector3(0.10, 0.025, 0.035), trim_material)
	# Gauge needles and small warning lamps add scale to the instrument binnacle.
	for gauge_index in range(3):
		var needle := MeshInstance3D.new()
		needle.name = "InstrumentGaugeNeedle_%d" % gauge_index
		var needle_mesh := BoxMesh.new()
		needle_mesh.size = Vector3(0.012, 0.075, 0.012)
		needle.mesh = needle_mesh
		needle.position = Vector3(-0.78 + float(gauge_index) * 0.30, 1.52, -1.075)
		needle.rotation.z = deg_to_rad(-28.0 + float(gauge_index) * 18.0)
		needle.material_override = trim_material
		interior.add_child(needle)
	for warning_index in range(4):
		var warning_lamp := MeshInstance3D.new()
		warning_lamp.name = "InstrumentWarningLamp_%d" % warning_index
		var warning_mesh := SphereMesh.new()
		warning_mesh.radius = 0.018
		warning_mesh.height = 0.036
		warning_mesh.radial_segments = 8
		warning_lamp.mesh = warning_mesh
		warning_lamp.position = Vector3(-0.66 + float(warning_index) * 0.12, 1.42, -1.075)
		warning_lamp.material_override = display_material
		interior.add_child(warning_lamp)

func _add_wheel_hub(wheel: VehicleWheel3D, hub_material: Material, inset_material: Material) -> void:
	var hub := MeshInstance3D.new()
	hub.name = "MetalWheelHub"
	var hub_mesh := CylinderMesh.new()
	hub_mesh.top_radius = 0.22
	hub_mesh.bottom_radius = 0.22
	hub_mesh.height = 0.055
	hub_mesh.radial_segments = 16
	hub.mesh = hub_mesh
	hub.rotation.z = PI * 0.5
	hub.position.x = -0.17 if wheel.position.x < 0.0 else 0.17
	hub.material_override = hub_material
	wheel.add_child(hub)
	var inset := MeshInstance3D.new()
	inset.name = "HubInset"
	var inset_mesh := CylinderMesh.new()
	inset_mesh.top_radius = 0.105
	inset_mesh.bottom_radius = 0.105
	inset_mesh.height = 0.065
	inset_mesh.radial_segments = 12
	inset.mesh = inset_mesh
	inset.rotation.z = PI * 0.5
	inset.position.x = -0.205 if wheel.position.x < 0.0 else 0.205
	inset.material_override = inset_material
	wheel.add_child(inset)
	var outer_ring := MeshInstance3D.new()
	outer_ring.name = "WheelHubOuterRing"
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.145
	ring_mesh.outer_radius = 0.175
	ring_mesh.rings = 8
	ring_mesh.ring_segments = 20
	outer_ring.mesh = ring_mesh
	outer_ring.rotation.y = PI * 0.5
	outer_ring.position.x = -0.212 if wheel.position.x < 0.0 else 0.212
	outer_ring.material_override = inset_material
	wheel.add_child(outer_ring)
	for bolt_index in range(8):
		var angle := float(bolt_index) * TAU / 8.0
		var bolt := MeshInstance3D.new()
		bolt.name = "WheelLugBolt_%d" % bolt_index
		var bolt_mesh := SphereMesh.new()
		bolt_mesh.radius = 0.027
		bolt_mesh.height = 0.054
		bolt_mesh.radial_segments = 8
		bolt.mesh = bolt_mesh
		bolt.position = Vector3(-0.22 if wheel.position.x < 0.0 else 0.22, cos(angle) * 0.17, sin(angle) * 0.17)
		bolt.material_override = hub_material
		wheel.add_child(bolt)

func _add_tyre_tread_blocks(wheel: VehicleWheel3D, rubber_material: Material, centre_x := 0.0, name_prefix := "TyreTread") -> void:
	# Three staggered tread rows are batched into one MultiMesh per tyre to
	# retain radial detail without hundreds of individual mobile draw calls.
	var tread_mesh := BoxMesh.new()
	tread_mesh.size = Vector3(0.068, 0.105, 0.105)
	var tread_batch := MultiMesh.new()
	tread_batch.transform_format = MultiMesh.TRANSFORM_3D
	tread_batch.mesh = tread_mesh
	tread_batch.instance_count = 72
	var instance_index := 0
	for row_index in range(3):
		var row_x := centre_x + (float(row_index) - 1.0) * 0.075
		for tread_index in range(24):
			var angle := (float(tread_index) + (0.5 if row_index % 2 == 1 else 0.0)) * TAU / 24.0
			var at := Vector3(row_x, cos(angle) * 0.472, sin(angle) * 0.472)
			var tread_transform := Transform3D(Basis(Vector3.RIGHT, -angle), at)
			tread_batch.set_instance_transform(instance_index, tread_transform)
			instance_index += 1
	var tread_instance := MultiMeshInstance3D.new()
	tread_instance.name = "%s_Batched" % name_prefix
	tread_instance.multimesh = tread_batch
	tread_instance.material_override = rubber_material
	wheel.add_child(tread_instance)

func _add_tyre_sidewall_details(wheel: VehicleWheel3D, rubber_material: Material, rim_material: Material) -> void:
	# Raised bead rings and a recessed rim face give the tyre a readable side profile.
	for side in [-1.0, 1.0]:
		var bead := MeshInstance3D.new()
		bead.name = "TyreBeadRing_%s" % str(side)
		var bead_mesh := TorusMesh.new()
		bead_mesh.inner_radius = 0.365
		bead_mesh.outer_radius = 0.382
		bead_mesh.rings = 8
		bead_mesh.ring_segments = 32
		bead.mesh = bead_mesh
		bead.rotation.y = PI * 0.5
		bead.position.x = side * 0.153
		bead.material_override = rubber_material
		wheel.add_child(bead)
		var rim_lip := MeshInstance3D.new()
		rim_lip.name = "RimOuterLip_%s" % str(side)
		var rim_mesh := TorusMesh.new()
		rim_mesh.inner_radius = 0.285
		rim_mesh.outer_radius = 0.305
		rim_mesh.rings = 8
		rim_mesh.ring_segments = 32
		rim_lip.mesh = rim_mesh
		rim_lip.rotation.y = PI * 0.5
		rim_lip.position.x = side * 0.166
		rim_lip.material_override = rim_material
		wheel.add_child(rim_lip)
		for vent_index in range(8):
			var angle := float(vent_index) * TAU / 8.0
			var vent := MeshInstance3D.new()
			vent.name = "RimVent_%s_%d" % [str(side), vent_index]
			var vent_mesh := CylinderMesh.new()
			vent_mesh.top_radius = 0.027
			vent_mesh.bottom_radius = 0.027
			vent_mesh.height = 0.012
			vent_mesh.radial_segments = 8
			vent.mesh = vent_mesh
			vent.rotation.z = PI * 0.5
			vent.position = Vector3(side * 0.169, cos(angle) * 0.245, sin(angle) * 0.245)
			vent.material_override = rubber_material
			wheel.add_child(vent)

func _add_visual_rear_dual_tyre(wheel: VehicleWheel3D, rubber_material: Material, rim_material: Material, side: float) -> void:
	# Rear heavy-truck axles use a second visual tyre on each side.
	# Physics remains on the existing VehicleWheel3D contact patch.
	var tyre := MeshInstance3D.new()
	tyre.name = "OuterDualTyre"
	var tyre_mesh := CylinderMesh.new()
	tyre_mesh.top_radius = 0.465
	tyre_mesh.bottom_radius = 0.465
	tyre_mesh.height = 0.18
	tyre_mesh.radial_segments = 48
	tyre_mesh.rings = 4
	tyre.mesh = tyre_mesh
	tyre.rotation.z = PI * 0.5
	tyre.position.x = side * 0.34
	tyre.material_override = rubber_material
	wheel.add_child(tyre)
	_add_tyre_tread_blocks(wheel, rubber_material, side * 0.34, "OuterDualTread")
	var rim := MeshInstance3D.new()
	rim.name = "OuterDualRim"
	var rim_mesh := CylinderMesh.new()
	rim_mesh.top_radius = 0.265
	rim_mesh.bottom_radius = 0.265
	rim_mesh.height = 0.045
	rim_mesh.radial_segments = 32
	rim.mesh = rim_mesh
	rim.rotation.z = PI * 0.5
	rim.position.x = side * 0.445
	rim.material_override = rim_material
	wheel.add_child(rim)
	var rim_ring := MeshInstance3D.new()
	rim_ring.name = "OuterDualRimRing"
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.245
	ring_mesh.outer_radius = 0.265
	ring_mesh.rings = 8
	ring_mesh.ring_segments = 32
	rim_ring.mesh = ring_mesh
	rim_ring.rotation.y = PI * 0.5
	rim_ring.position.x = side * 0.47
	rim_ring.material_override = rim_material
	wheel.add_child(rim_ring)
	for bolt_index in range(8):
		var angle := float(bolt_index) * TAU / 8.0
		var bolt := MeshInstance3D.new()
		bolt.name = "OuterDualLug_%d" % bolt_index
		var bolt_mesh := SphereMesh.new()
		bolt_mesh.radius = 0.024
		bolt_mesh.height = 0.048
		bolt_mesh.radial_segments = 8
		bolt.mesh = bolt_mesh
		bolt.position = Vector3(side * 0.475, cos(angle) * 0.205, sin(angle) * 0.205)
		bolt.material_override = rim_material
		wheel.add_child(bolt)

func _add_visual_box(parent: Node3D, node_name: String, at: Vector3, dimensions: Vector3, material: Material, angle := Vector3.ZERO) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	var box := BoxMesh.new()
	box.size = dimensions
	instance.mesh = box
	instance.position = at
	instance.rotation = angle
	instance.material_override = material
	parent.add_child(instance)
	return instance

func _visual_material(color: Color, roughness_value: float, metallic_value: float, is_transparent := false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness_value
	material.metallic = metallic_value
	if is_transparent:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material

func _physics_process(delta: float) -> void:
	_update_surface_response(delta)
	var throttle := Input.get_action_strength("accelerate") if controls_enabled else 0.0
	var brake_input := Input.get_action_strength("brake") if controls_enabled else 0.0
	traffic_signal_brake_input = _get_traffic_signal_brake_input() if controls_enabled else 0.0
	if controls_enabled:
		brake_input = maxf(brake_input, traffic_signal_brake_input)
	var steering_input := Input.get_axis("steer_left", "steer_right") if controls_enabled else 0.0
	var signed_speed := linear_velocity.dot(-global_transform.basis.z)
	var speed_steering_limit := calculate_speed_scaled_steering_limit(max_steering_angle, signed_speed, high_speed_steering_factor)
	steering = move_toward(steering, steering_input * speed_steering_limit, steering_response * delta)
	if is_instance_valid(cabin_steering_wheel):
		cabin_steering_wheel.rotation.z = -steering * 2.6
	_update_indicator_auto_cancel(delta)
	current_speed_kmh = signed_speed * 3.6

	# Heavy-vehicle road loads: aerodynamic drag and rolling resistance scale with speed and mass.
	var horizontal_velocity := Vector3(linear_velocity.x, 0.0, linear_velocity.z)
	var horizontal_speed := horizontal_velocity.length()
	if horizontal_speed > 0.05:
		var travel_direction := horizontal_velocity / horizontal_speed
		var aero_force := calculate_aerodynamic_drag_force(horizontal_speed, aerodynamic_drag_area_m2)
		var rolling_force := calculate_rolling_resistance_force(mass, rolling_resistance_coefficient)
		apply_central_force(-travel_direction * (aero_force + rolling_force))
		# Damp sideways drift in proportion to available tyre grip; wet/rough surfaces remain less stable.
		var local_velocity := global_transform.basis.inverse() * linear_velocity
		var grip_scale := clampf(road_friction_slip / 2.8, 0.18, 1.15) * weather_friction_multiplier
		var lateral_acceleration := clampf(local_velocity.x * lateral_stability_strength, -5.0, 5.0) * grip_scale
		apply_central_force(-global_transform.basis.x * mass * lateral_acceleration)
	if cruise_control_enabled:
		if not controls_enabled or reverse_selected or not engine_running or fuel_litres <= 0.0 or brake_input > 0.05 or throttle > 0.05:
			cruise_control_enabled = false
		else:
			var speed_error := cruise_target_speed_kmh - current_speed_kmh
			throttle = clampf(speed_error * 0.055, 0.0, 0.62)
			if speed_error < -3.0:
				brake_input = clampf(-speed_error * 0.035, 0.0, 0.22)
	var forward_grade := (-global_transform.basis.z).y
	var uphill_grade := maxf(0.0, forward_grade)
	var downhill_grade := maxf(0.0, -forward_grade)
	if not manual_transmission:
		_update_transmission(absf(signed_speed))
		# Heavy diesel trucks select a lower gear on sustained climbs. Gravity already
		# acts on the rigid body; this changes the transmission response, not gravity.
		if should_downshift_for_grade(uphill_grade, throttle, current_gear):
			var climb_load := uphill_grade * (1.0 + (cargo_mass_kg + towed_mass_kg) / maxf(base_mass_kg, 1.0))
			if climb_load > 0.12 and engine_rpm < upshift_rpm * 0.92:
				current_gear = maxi(1, current_gear - 1)
				_update_transmission(absf(signed_speed))
	else:
		_update_manual_rpm(absf(signed_speed))
	# Incline increases engine load and fuel demand; downhill engine braking is stronger.
	var grade_load_factor := calculate_grade_load_factor(uphill_grade, (cargo_mass_kg + towed_mass_kg) / maxf(base_mass_kg, 1.0))
	engine_force = 0.0
	brake = 0.0
	# Diesel engine braking: lower gears provide stronger retarding force when the throttle is released.
	if engine_running and throttle <= 0.01 and absf(signed_speed) > 1.0 and not reverse_selected:
		var engine_brake_ratio := gear_ratios[current_gear - 1] * final_drive_ratio
		var engine_brake_force := minf(peak_torque_nm * (0.16 + downhill_grade * 0.32) * engine_brake_ratio * drivetrain_efficiency / wheel_radius_m, mass * (1.0 + downhill_grade * 1.8))
		var travel_direction := -global_transform.basis.z * signf(signed_speed)
		apply_central_force(-travel_direction * engine_brake_force)

	_update_puncture_risk(delta, absf(signed_speed))
	brake_temperature_c = update_brake_temperature(brake_temperature_c, brake_input, absf(signed_speed), delta)
	if brake_input > 0.0:
		var abs_scale := 1.0
		if abs_enabled and not (controls_enabled and Input.is_action_pressed("handbrake")) and absf(signed_speed) > 2.0:
			abs_scale = calculate_abs_brake_scale(_get_worst_wheel_skid_info())
		brake = service_brake_power * (1.0 - brake_wear * 0.004) * calculate_brake_fade_factor(brake_temperature_c) * brake_input * abs_scale
		if absf(current_speed_kmh) > 5.0:
			brake_wear = minf(100.0, brake_wear + delta * 0.002 * brake_input)
	elif engine_running and fuel_litres > 0.0 and throttle > 0.0:
		var desired_sign := -1.0 if reverse_selected else 1.0
		if signed_speed * desired_sign < -0.6:
			brake = service_brake_power * 0.8 * throttle
		elif absf(signed_speed) < (max_reverse_speed_kmh if reverse_selected else max_forward_speed_kmh) / 3.6:
			var torque := reverse_torque_nm if reverse_selected else _torque_at_rpm(engine_rpm)
			var angular_speed := maxf(engine_rpm * TAU / 60.0, 1.0)
			if not reverse_selected:
				torque = minf(torque, engine_power_kw * 1000.0 / angular_speed)
			var ratio := gear_ratios[current_gear - 1] if not reverse_selected else 1.0
			var transmission_factor := 0.65 + transmission_condition * 0.0035
			var wheel_force := torque * ratio * final_drive_ratio * drivetrain_efficiency * transmission_factor / wheel_radius_m
			engine_force = wheel_force * throttle * desired_sign

	# Shallow-water resistance: flooded sections slow the heavy truck progressively.
	# This is a stable arcade approximation, not a full fluid/ buoyancy solver.
	var water_drag_factor := get_water_drag_factor(road_surface_name)
	if water_drag_factor > 0.0:
		var water_velocity := Vector3(linear_velocity.x, 0.0, linear_velocity.z)
		var water_resistance := calculate_water_resistance_acceleration(water_velocity.length(), water_drag_factor)
		if water_velocity.length_squared() > 0.0001:
			apply_central_force(-water_velocity.normalized() * mass * water_resistance)

	if controls_enabled and Input.is_action_pressed("handbrake"):
		brake = maxf(brake, service_brake_power * 1.8)
		if absf(current_speed_kmh) > 5.0:
			brake_wear = minf(100.0, brake_wear + delta * 0.003)

	if not punctured_wheels.is_empty():
		engine_force *= maxf(0.42, 1.0 - float(punctured_wheels.size()) * 0.16)
	if throttle > 0.75 and engine_rpm > upshift_rpm:
		engine_wear = minf(100.0, engine_wear + delta * 0.0008)
	if engine_running and throttle > 0.0 and fuel_litres > 0.0:
		var load_factor := (1.0 + (cargo_mass_kg + towed_mass_kg) / maxf(base_mass_kg, 1.0)) * grade_load_factor
		var maintenance_penalty := 1.0 + engine_wear * 0.006 + (100.0 - oil_condition) * 0.004 + tyre_wear * 0.004
		var consumed := calculate_fuel_consumption_litres(engine_running, throttle, engine_rpm, redline_rpm, load_factor, maintenance_penalty, delta)
		fuel_litres = maxf(0.0, fuel_litres - consumed)
		fuel_used_litres += consumed
		if fuel_litres <= 0.0:
			engine_running = false

static func calculate_fuel_consumption_litres(is_engine_running: bool, throttle_input: float, rpm: float, max_rpm: float, load_factor: float, maintenance_penalty: float, delta: float) -> float:
	if not is_engine_running:
		return 0.0
	var safe_throttle := clampf(throttle_input, 0.0, 1.0) if is_finite(throttle_input) else 0.0
	var safe_rpm := maxf(rpm, 0.0) if is_finite(rpm) else 0.0
	var safe_redline := maxf(max_rpm, 1.0) if is_finite(max_rpm) else 1.0
	var safe_load := clampf(load_factor, 0.0, 20.0) if is_finite(load_factor) else 1.0
	var safe_maintenance := clampf(maintenance_penalty, 0.0, 10.0) if is_finite(maintenance_penalty) else 1.0
	var safe_delta := clampf(delta, 0.0, 0.25) if is_finite(delta) else 0.0
	return 0.00042 * safe_throttle * safe_load * (0.7 + safe_rpm / safe_redline) * safe_maintenance * safe_delta

static func calculate_brake_fade_factor(temperature_c: float) -> float:
	var safe_temperature := clampf(temperature_c, -40.0, 900.0) if is_finite(temperature_c) else 35.0
	if safe_temperature <= 260.0:
		return 1.0
	return lerpf(1.0, 0.55, clampf((safe_temperature - 260.0) / 390.0, 0.0, 1.0))

static func update_brake_temperature(temperature_c: float, brake_input: float, speed_mps: float, delta: float, ambient_c: float = 25.0) -> float:
	var safe_delta := clampf(delta, 0.0, 0.25) if is_finite(delta) else 0.0
	var safe_temperature := clampf(temperature_c, -40.0, 900.0) if is_finite(temperature_c) else 35.0
	var safe_input := clampf(brake_input, 0.0, 1.0) if is_finite(brake_input) else 0.0
	var safe_speed := clampf(absf(speed_mps), 0.0, 80.0) if is_finite(speed_mps) else 0.0
	var safe_ambient := clampf(ambient_c, -30.0, 55.0) if is_finite(ambient_c) else 25.0
	var heat_gain := safe_input * safe_speed * 0.045
	var airflow_cooling := (safe_temperature - safe_ambient) * (0.006 + safe_speed * 0.00012)
	return clampf(safe_temperature + (heat_gain - airflow_cooling) * safe_delta, safe_ambient, 900.0)

func _get_worst_wheel_skid_info() -> float:
	var worst_skid_info := 1.0
	var grounded_wheels := 0
	for wheel in _wheel_nodes:
		if wheel.is_in_contact():
			grounded_wheels += 1
			worst_skid_info = minf(worst_skid_info, wheel.get_skidinfo())
	if grounded_wheels == 0:
		return 1.0
	return worst_skid_info

static func calculate_abs_brake_scale(skid_info: float, lock_threshold: float = 0.55) -> float:
	var safe_skid := clampf(skid_info, 0.0, 1.0) if is_finite(skid_info) else 1.0
	var safe_threshold := clampf(lock_threshold, 0.1, 0.95) if is_finite(lock_threshold) else 0.55
	if safe_skid >= safe_threshold:
		return 1.0
	return lerpf(0.35, 1.0, safe_skid / safe_threshold)

static func calculate_speed_scaled_steering_limit(max_angle: float, speed_mps: float, high_speed_factor: float) -> float:
	var safe_angle := maxf(max_angle, 0.0) if is_finite(max_angle) else 0.0
	var safe_factor := clampf(high_speed_factor, 0.0, 1.0) if is_finite(high_speed_factor) else 0.42
	var speed_ratio := clampf(absf(speed_mps) / 27.78, 0.0, 1.0) if is_finite(speed_mps) else 0.0
	return safe_angle * lerpf(1.0, safe_factor, speed_ratio)

static func calculate_aerodynamic_drag_force(speed_mps: float, drag_area_m2: float, air_density: float = 1.225) -> float:
	var safe_speed := absf(speed_mps) if is_finite(speed_mps) else 0.0
	var safe_area := maxf(drag_area_m2, 0.0) if is_finite(drag_area_m2) else 0.0
	var safe_density := maxf(air_density, 0.0) if is_finite(air_density) else 1.225
	return 0.5 * safe_density * safe_area * safe_speed * safe_speed

static func calculate_rolling_resistance_force(vehicle_mass_kg: float, coefficient: float, gravity: float = 9.81) -> float:
	var safe_mass := maxf(vehicle_mass_kg, 0.0) if is_finite(vehicle_mass_kg) else 0.0
	var safe_coefficient := maxf(coefficient, 0.0) if is_finite(coefficient) else 0.0
	var safe_gravity := maxf(gravity, 0.0) if is_finite(gravity) else 9.81
	return safe_mass * safe_gravity * safe_coefficient

func _update_manual_rpm(speed_mps: float) -> void:
	if gear_ratios.is_empty():
		current_gear = 1
		engine_rpm = idle_rpm
		return
	current_gear = clamp_gear_index(current_gear, gear_ratios.size())
	var wheel_rps := speed_mps / (TAU * wheel_radius_m)
	var ratio := gear_ratios[current_gear - 1] * final_drive_ratio
	engine_rpm = clampf(maxf(idle_rpm, wheel_rps * 60.0 * ratio), idle_rpm, redline_rpm)

func toggle_cruise_control() -> bool:
	if cruise_control_enabled:
		cruise_control_enabled = false
		return false
	if not engine_running or fuel_litres <= 0.0 or reverse_selected or absf(current_speed_kmh) < 20.0:
		return false
	cruise_target_speed_kmh = clampf(current_speed_kmh, 25.0, max_forward_speed_kmh)
	cruise_control_enabled = true
	return true

func shift_up() -> void:
	if manual_transmission and not gear_ratios.is_empty():
		current_gear = clamp_gear_index(current_gear + 1, gear_ratios.size())

func shift_down() -> void:
	if manual_transmission and not gear_ratios.is_empty():
		current_gear = clamp_gear_index(current_gear - 1, gear_ratios.size())

func toggle_direction() -> void:
	if absf(current_speed_kmh) < 2.0:
		reverse_selected = not reverse_selected

func toggle_transmission_mode() -> void:
	manual_transmission = not manual_transmission
	current_gear = 1

func _update_transmission(speed_mps: float) -> void:
	if gear_ratios.is_empty():
		current_gear = 1
		engine_rpm = idle_rpm
		return
	current_gear = clamp_gear_index(current_gear, gear_ratios.size())
	var wheel_rps := speed_mps / (TAU * wheel_radius_m)
	var ratio := gear_ratios[current_gear - 1] * final_drive_ratio
	engine_rpm = maxf(idle_rpm, wheel_rps * 60.0 * ratio)
	if current_gear < gear_ratios.size() and engine_rpm > upshift_rpm:
		current_gear += 1
	elif current_gear > 1 and engine_rpm < downshift_rpm:
		current_gear -= 1
	ratio = gear_ratios[current_gear - 1] * final_drive_ratio
	engine_rpm = clampf(maxf(idle_rpm, wheel_rps * 60.0 * ratio), idle_rpm, redline_rpm)

static func clamp_gear_index(gear: int, gear_count: int) -> int:
	if gear_count <= 0:
		return 1
	return clampi(gear, 1, gear_count)

static func sanitize_gear_ratios(values: Array[float]) -> Array[float]:
	if values.is_empty():
		return [3.8, 2.45, 1.62, 1.18, 0.88, 0.68]
	var sanitized: Array[float] = []
	for ratio in values:
		sanitized.append(ratio if is_finite(ratio) and ratio > 0.0 else 1.0)
	return sanitized

func _torque_at_rpm(rpm: float) -> float:
	var normalized := clampf((rpm - idle_rpm) / maxf(redline_rpm - idle_rpm, 1.0), 0.0, 1.0)
	var curve := diesel_torque_multiplier(normalized)
	return peak_torque_nm * curve * (1.0 - engine_wear * 0.003) * (0.75 + oil_condition * 0.0025)

static func diesel_torque_multiplier(normalized_rpm: float) -> float:
	var rpm_fraction := clampf(normalized_rpm, 0.0, 1.0) if is_finite(normalized_rpm) else 0.0
	return 0.72 + 0.28 * smoothstep(0.0, 0.22, rpm_fraction) - 0.22 * smoothstep(0.62, 1.0, rpm_fraction)

func set_towed_mass(value_kg: float) -> void:
	towed_mass_kg = clampf(value_kg, 0.0, 100000.0) if is_finite(value_kg) else 0.0

static func sanitize_vehicle_mass(base_value_kg: float, cargo_value_kg: float) -> Vector2:
	var safe_base := clampf(base_value_kg, 2500.0, 30000.0) if is_finite(base_value_kg) else 7200.0
	var safe_cargo := clampf(cargo_value_kg, 0.0, 40000.0) if is_finite(cargo_value_kg) else 0.0
	return Vector2(safe_base, safe_cargo)

static func calculate_vehicle_mass_kg(base_value_kg: float, cargo_value_kg: float) -> float:
	var safe_mass := sanitize_vehicle_mass(base_value_kg, cargo_value_kg)
	return safe_mass.x + safe_mass.y

func set_cargo_mass(value_kg: float) -> void:
	var safe_mass := sanitize_vehicle_mass(base_mass_kg, value_kg)
	base_mass_kg = safe_mass.x
	cargo_mass_kg = safe_mass.y
	mass = safe_mass.x + safe_mass.y
	center_of_mass = Vector3(0.0, -0.18 if cargo_mass_kg > 0.0 else 0.0, 0.0)

func refuel(litres: float) -> float:
	var added := minf(maxf(litres, 0.0), tank_capacity_litres - fuel_litres)
	fuel_litres += added
	if fuel_litres > 0.0:
		engine_running = true
	return added

func _get_traffic_signal_brake_input() -> float:
	var forward := -global_transform.basis.z
	var best_brake := 0.0
	for signal_node in get_tree().get_nodes_in_group("traffic_signals"):
		if not is_instance_valid(signal_node) or not (signal_node is Node3D):
			continue
		var direction: Vector3 = signal_node.get("controlled_direction")
		if direction.length_squared() < 0.5 or forward.dot(direction.normalized()) < 0.85:
			continue
		var offset: Vector3 = (signal_node as Node3D).global_position - global_position
		var distance := offset.dot(forward)
		if distance <= 0.0 or distance > 42.0 or absf(offset.x) > 8.0:
			continue
		var state := str(signal_node.get("state"))
		if state != "RED" and state != "AMBER":
			continue
		best_brake = maxf(best_brake, calculate_signal_brake_input(current_speed_kmh, distance, 5.5))
	return best_brake

static func calculate_signal_brake_input(speed_kmh: float, signal_distance_m: float, braking_mps2: float, stop_line_offset_m: float = 5.5) -> float:
	var stopping_gap := signal_distance_m - stop_line_offset_m
	var safe_speed := 0.0 if stopping_gap <= 0.0 else sqrt(2.0 * maxf(braking_mps2, 0.0) * stopping_gap)
	var current_speed := absf(speed_kmh) / 3.6
	if current_speed <= safe_speed:
		return 0.0
	return clampf((current_speed - safe_speed) / maxf(current_speed, 1.0), 0.0, 1.0)

func toggle_left_indicator() -> void:
	if hazards_enabled:
		hazards_enabled = false
		indicator_left = true
	else:
		indicator_left = not indicator_left
	indicator_right = false
	_indicator_turn_started = false

func toggle_right_indicator() -> void:
	if hazards_enabled:
		hazards_enabled = false
		indicator_right = true
	else:
		indicator_right = not indicator_right
	indicator_left = false
	_indicator_turn_started = false

func toggle_hazards() -> void:
	hazards_enabled = not hazards_enabled
	indicator_left = hazards_enabled
	indicator_right = hazards_enabled
	_indicator_turn_started = false

func _update_indicator_auto_cancel(_delta: float) -> void:
	if hazards_enabled:
		return
	if not indicator_left and not indicator_right:
		_indicator_turn_started = false
		return
	if absf(steering) >= 0.12:
		_indicator_turn_started = true
	elif should_auto_cancel_indicator(_indicator_turn_started, steering, current_speed_kmh):
		indicator_left = false
		indicator_right = false
		_indicator_turn_started = false

static func should_auto_cancel_indicator(turn_started: bool, steering_angle: float, speed_kmh: float) -> bool:
	return turn_started and absf(steering_angle) <= 0.035 and absf(speed_kmh) >= 5.0

static func get_water_drag_factor(surface_name: String) -> float:
	# Relative immersion/severity values, not measured water depths in metres.
	match surface_name:
		"Flooded road":
			return 0.82
		"River ford water":
			return 1.0
		"Wet mud":
			return 0.32
		"Puddle water":
			return 0.16
		_:
			return 0.0

static func calculate_water_resistance_acceleration(speed_mps: float, immersion_factor: float) -> float:
	var safe_speed := maxf(speed_mps, 0.0) if is_finite(speed_mps) else 0.0
	var safe_immersion := clampf(immersion_factor, 0.0, 1.0) if is_finite(immersion_factor) else 0.0
	# Low-speed rolling resistance plus a speed-sensitive drag term; bounded to
	# avoid abrupt arcade braking when a wheel briefly crosses a shallow puddle.
	return clampf(safe_immersion * (0.12 + safe_speed * 0.035), 0.0, 0.9)

static func calculate_wheel_spring_rate_n_per_mm(vehicle_mass_kg: float, axle_load_fraction: float, wheels_on_axle: int, target_static_compression_m: float) -> float:
	var safe_mass := maxf(vehicle_mass_kg, 0.0) if is_finite(vehicle_mass_kg) else 0.0
	var safe_fraction := clampf(axle_load_fraction, 0.0, 1.0) if is_finite(axle_load_fraction) else 0.5
	var safe_count := maxi(wheels_on_axle, 1)
	var safe_compression := maxf(target_static_compression_m, 0.04) if is_finite(target_static_compression_m) else 0.14
	return safe_mass * 9.81 * safe_fraction / (float(safe_count) * safe_compression * 1000.0)

static func sanitize_surface_parameter(value: float, fallback: float, minimum: float, maximum: float) -> float:
	if not is_finite(value):
		return fallback
	return clampf(value, minimum, maximum)

func set_road_surface(surface_name: String, friction: float, suspension_scale: float) -> void:
	var safe_name := surface_name.strip_edges()
	road_surface_name = safe_name if not safe_name.is_empty() else "Asphalt"
	target_friction_slip = sanitize_surface_parameter(friction, 2.8, 0.55, 3.5)
	target_suspension_scale = sanitize_surface_parameter(suspension_scale, 1.0, 0.35, 1.15)

func enter_surface_contact(contact_id: int, surface_name: String, friction: float, suspension_scale: float) -> void:
	var safe_name := surface_name.strip_edges()
	if contact_id < 0 or safe_name.is_empty():
		return
	_surface_contact_sequence += 1
	_active_surface_contacts[contact_id] = {
		"name":safe_name,
		"friction":sanitize_surface_parameter(friction, 2.8, 0.55, 3.5),
		"suspension":sanitize_surface_parameter(suspension_scale, 1.0, 0.35, 1.15),
		"sequence":_surface_contact_sequence
	}
	_refresh_surface_contact()

func exit_surface_contact(contact_id: int) -> void:
	if not _active_surface_contacts.has(contact_id):
		return
	_active_surface_contacts.erase(contact_id)
	_refresh_surface_contact()

func _refresh_surface_contact() -> void:
	var selected: Dictionary = {}
	var latest_sequence := -1
	for value in _active_surface_contacts.values():
		var sequence := int(value.get("sequence", -1))
		if sequence > latest_sequence:
			latest_sequence = sequence
			selected = value
	if selected.is_empty():
		set_road_surface("Asphalt", 2.8, 1.0)
	else:
		set_road_surface(str(selected.get("name", "Asphalt")), float(selected.get("friction", 2.8)), float(selected.get("suspension", 1.0)))

func set_mud_contamination(amount: float) -> void:
	mud_contamination = sanitize_surface_parameter(amount, 0.0, 0.0, 1.0)

func set_weather_condition(wetness: float) -> void:
	weather_friction_multiplier = calculate_weather_friction_multiplier(wetness)

static func calculate_weather_friction_multiplier(wetness: float) -> float:
	var safe_wetness := clampf(wetness, 0.0, 1.0) if is_finite(wetness) else 0.0
	return clampf(1.0 - safe_wetness * 0.22, 0.72, 1.0)

static func should_downshift_for_grade(uphill_grade: float, throttle: float, current_gear_index: int) -> bool:
	return uphill_grade > 0.075 and throttle > 0.32 and current_gear_index > 1

static func calculate_grade_load_factor(uphill_grade: float, gross_mass_ratio: float) -> float:
	var grade := clampf(uphill_grade, 0.0, 0.5)
	var load_ratio := clampf(gross_mass_ratio, 0.0, 8.0)
	return 1.0 + grade * 2.8 * (1.0 + load_ratio)

static func calculate_surface_traction_slip(surface_grip: float, throttle: float, speed_kmh: float) -> float:
	var safe_grip := clampf(surface_grip, 0.35, 3.5)
	var safe_throttle := clampf(throttle, 0.0, 1.0)
	var low_grip_stress := clampf((2.8 / safe_grip - 1.0) * 0.16, 0.0, 0.34)
	var launch_stress := safe_throttle * low_grip_stress * (1.0 if absf(speed_kmh) < 55.0 else 0.72)
	return clampf(safe_grip * (1.0 - launch_stress), 0.35, 3.5)

func _update_surface_response(delta: float) -> void:
	var blend := clampf(surface_response * delta, 0.0, 1.0)
	var mud_grip_factor := lerpf(1.0, 0.76, clampf(mud_contamination, 0.0, 1.0))
	var effective_friction := target_friction_slip * weather_friction_multiplier * tyre_quality_multiplier * (1.0 - tyre_wear * 0.003) * mud_grip_factor
	road_friction_slip = lerpf(road_friction_slip, effective_friction, blend)
	var throttle_demand := Input.get_action_strength("accelerate") if controls_enabled else 0.0
	var wheel_grip := calculate_surface_traction_slip(road_friction_slip, throttle_demand, current_speed_kmh)
	var front_wheel_count := 0
	var rear_wheel_count := 0
	for wheel in _wheel_nodes:
		if wheel.position.z < 0.0:
			front_wheel_count += 1
		else:
			rear_wheel_count += 1
	front_wheel_count = maxi(front_wheel_count, 1)
	rear_wheel_count = maxi(rear_wheel_count, 1)
	for wheel in _wheel_nodes:
		wheel.wheel_friction_slip = wheel_grip
		var axle_load_fraction := 0.38 if wheel.position.z < 0.0 else 0.62
		var axle_wheel_count := front_wheel_count if wheel.position.z < 0.0 else rear_wheel_count
		var spring_rate := calculate_wheel_spring_rate_n_per_mm(mass, axle_load_fraction, axle_wheel_count, 0.14)
		wheel.suspension_stiffness = spring_rate * target_suspension_scale * (0.65 + suspension_condition * 0.0035)
		wheel.damping_compression = 0.28 + 0.22 * (suspension_condition / 100.0)
		wheel.damping_relaxation = 0.38 + 0.27 * (suspension_condition / 100.0)

static func resolve_generated_vehicle_model_path(asset_key: String) -> String:
	var safe_key := asset_key.strip_edges()
	if safe_key.is_empty():
		return ""
	var key_pattern := RegEx.new()
	if key_pattern.compile("^[a-z0-9_]+\\.glb$") != OK:
		return ""
	if key_pattern.search(safe_key) == null:
		return ""
	return "res://assets/models/generated/" + safe_key


func apply_truck_profile(profile: Dictionary) -> void:
	var visual_loader := get_node_or_null("GeneratedVisualLoader") as GeneratedVehicleVisualLoader
	if visual_loader != null:
		visual_loader.set_model_path(resolve_generated_vehicle_model_path(str(profile.get("visual_asset_key", ""))))
	peak_torque_nm = float(profile.get("torque_nm", peak_torque_nm))
	engine_power_kw = float(profile.get("power_kw", engine_power_kw))
	max_forward_speed_kmh = clampf(float(profile.get("max_speed_kmh", max_forward_speed_kmh)), 120.0, 220.0)
	_apply_truck_visual_profile(profile)

func _apply_truck_visual_profile(profile: Dictionary) -> void:
	var axle_count := clampi(int(profile.get("axles", 2)), 2, 4)
	var extra_count := axle_count - 2
	var chassis := get_node_or_null("Chassis") as MeshInstance3D
	var cabin := get_node_or_null("Cabin") as MeshInstance3D
	var collision := get_node_or_null("BodyCollision") as CollisionShape3D
	var chassis_length := 4.5 + float(extra_count) * 1.15
	# Apply the selected catalogue profile to the live cab, not just the mesh helper.
	if cabin != null:
		cabin.mesh = _make_tapered_cab_mesh(profile)
	if chassis != null:
		chassis.mesh = _make_rounded_box_mesh(Vector3(2.15, 0.65, chassis_length), 0.055, 8)
	if collision != null:
		var body_shape := BoxShape3D.new()
		body_shape.size = Vector3(2.1, 1.15, chassis_length + 0.3)
		collision.shape = body_shape
	for wheel in _extra_axles:
		_wheel_nodes.erase(wheel)
		if is_instance_valid(wheel):
			# Detach immediately so a same-frame profile switch cannot count or
			# simulate obsolete axles while queue_free waits for frame cleanup.
			if wheel.get_parent() == self:
				remove_child(wheel)
			wheel.queue_free()
	_extra_axles.clear()
	var wheel_visual_source := get_node_or_null("RearLeftWheel/WheelVisual") as MeshInstance3D
	for axle_index in range(extra_count):
		var z_position := 2.65 + float(axle_index) * 1.05
		for side in [-1.0, 1.0]:
			var wheel := VehicleWheel3D.new()
			wheel.name = "ExtraAxle%d_%s" % [axle_index + 1, "Left" if side < 0.0 else "Right"]
			wheel.position = Vector3(side * 1.02, 0.48, z_position)
			wheel.use_as_traction = true
			wheel.wheel_radius = 0.48
			wheel.wheel_rest_length = 0.28
			wheel.suspension_travel = 0.22
			wheel.suspension_stiffness = 32.0
			wheel.damping_compression = 0.7
			wheel.damping_relaxation = 0.85
			wheel.wheel_friction_slip = road_friction_slip
			add_child(wheel)
			if wheel_visual_source != null:
				var visual := MeshInstance3D.new()
				visual.name = "WheelVisual"
				visual.mesh = wheel_visual_source.mesh
				visual.rotation = wheel_visual_source.rotation
				wheel.add_child(visual)
				var hub_material := _visual_material(Color(0.52, 0.57, 0.60), 0.24, 0.82)
				var inset_material := _visual_material(Color(0.075, 0.085, 0.09), 0.72, 0.72)
				var rubber_material := _visual_material(Color(0.035, 0.038, 0.04), 0.96, 0.0)
				_add_wheel_hub(wheel, hub_material, inset_material)
				_add_tyre_tread_blocks(wheel, rubber_material)
				_add_tyre_sidewall_details(wheel, rubber_material, hub_material)
				_add_visual_rear_dual_tyre(wheel, rubber_material, hub_material, side)
			_extra_axles.append(wheel)
			_wheel_nodes.append(wheel)
	var appearance := _resolve_truck_appearance(profile)
	var paint_color: Color = appearance.get("paint_color", Color(0.72, 0.08, 0.035, 1.0))
	var paint := ShaderMaterial.new()
	paint.shader = TRUCK_PAINT_SHADER
	paint.set_shader_parameter("paint_color", paint_color)
	paint.set_shader_parameter("metallic", 0.58)
	paint.set_shader_parameter("roughness", 0.32)
	paint.set_shader_parameter("clearcoat", 0.68)
	paint.set_shader_parameter("flake_scale", 180.0)
	paint.set_shader_parameter("flake_strength", 0.035)
	paint.set_shader_parameter("dirt_amount", 0.075)
	paint.set_shader_parameter("dirt_scale", 13.0)
	# Catalogue paint overrides must retain the same PBR map set as the base truck.
	paint.set_shader_parameter("albedo_texture", TRUCK_PAINT_ALBEDO)
	paint.set_shader_parameter("normal_texture", TRUCK_PAINT_NORMAL)
	paint.set_shader_parameter("roughness_texture", TRUCK_PAINT_ROUGHNESS)
	paint.set_shader_parameter("texture_uv_scale", Vector2(3.0, 2.0))
	paint.set_shader_parameter("normal_map_strength", 0.72)
	paint.set_shader_parameter("use_texture_maps", true)

	if cabin != null:
		cabin.mesh = _make_tapered_cab_mesh(profile)
		cabin.material_override = paint
	var details := get_node_or_null("VisualDetails") as Node3D
	if details != null:
		var old_badge := details.get_node_or_null("ProfileBadge")
		if old_badge != null:
			old_badge.queue_free()
		var badge := Label3D.new()
		badge.name = "ProfileBadge"
		badge.text = str(profile.get("name", "TRUCK")).to_upper()
		badge.font_size = 22
		badge.pixel_size = 0.003
		badge.outline_size = 4
		badge.position = Vector3(0.0, 1.35, -2.075)
		badge.modulate = Color(0.96, 0.94, 0.82)
		details.add_child(badge)
		var european_style := details.get_node_or_null("EuropeanCabStyling") as Node3D
		if european_style == null:
			european_style = Node3D.new()
			european_style.name = "EuropeanCabStyling"
			details.add_child(european_style)
			var fairing_material := _visual_material(Color(0.12, 0.14, 0.16), 0.48, 0.52)
			var deflector := _add_visual_box(european_style, "RoofAirDeflector", Vector3(0.0, 2.68, -0.02), Vector3(1.78, 0.34, 0.16), fairing_material)
			deflector.rotation.x = -0.12
			for side in [-1.0, 1.0]:
				_add_visual_box(european_style, "CabSideFairing_%s" % str(side), Vector3(side * 1.02, 0.83, 0.72), Vector3(0.10, 0.50, 1.15), fairing_material)
				_add_visual_box(european_style, "CabLowerStep_%s" % str(side), Vector3(side * 1.12, 0.55, -0.30), Vector3(0.22, 0.15, 0.95), fairing_material)
		european_style.visible = str(profile.get("region", "India")) == "Europe"
	var chassis_paint := _visual_material(paint_color.darkened(0.62), 0.82, 0.42)
	if chassis != null:
		chassis.material_override = chassis_paint
	_rebuild_suspension_hardware()
	if details != null:
		_build_catalogue_specific_details(profile, details)
		_build_truck_livery(profile, details, appearance)


func _build_truck_livery(profile: Dictionary, details: Node3D, appearance: Dictionary) -> void:
	var old_livery := details.get_node_or_null("TruckLiveryDesign")
	if old_livery != null:
		old_livery.name = "RetiredTruckLiveryDesign"
		old_livery.queue_free()
	var livery := Node3D.new()
	livery.name = "TruckLiveryDesign"
	details.add_child(livery)
	var is_european := str(profile.get("region", "India")) == "Europe"
	var accent_color: Color = appearance.get("accent", Color(0.96, 0.86, 0.58))
	var stripe_color: Color = appearance.get("stripe", Color(0.96, 0.91, 0.76))
	var accent_material := _visual_material(accent_color, 0.34, 0.55)
	var stripe_material := _visual_material(stripe_color, 0.38, 0.42)
	for side in [-1.0, 1.0]:
		var side_name := "Left" if side < 0.0 else "Right"
		if is_european:
			var european_main_line := _add_visual_box(livery, "EuropeanLiveryMainLine_%s" % side_name, Vector3(side * 1.018, 1.50, -1.03), Vector3(0.035, 0.115, 1.48), accent_material)
			european_main_line.rotation.z = -0.10
			var european_lower_line := _add_visual_box(livery, "EuropeanLiveryLowerLine_%s" % side_name, Vector3(side * 1.022, 1.32, -1.03), Vector3(0.035, 0.055, 1.35), stripe_material)
			european_lower_line.rotation.z = -0.10
			for band_index in range(3):
				var band := _add_visual_box(livery, "EuropeanLiveryShortBand_%s_%d" % [side_name, band_index], Vector3(side * 1.024, 1.69 + float(band_index) * 0.075, -1.52 + float(band_index) * 0.12), Vector3(0.028, 0.035, 0.42), stripe_material)
				band.rotation.y = deg_to_rad(18.0)
		else:
			var indian_main_line := _add_visual_box(livery, "IndianLiveryMainLine_%s" % side_name, Vector3(side * 1.018, 1.48, -1.03), Vector3(0.035, 0.13, 1.48), accent_material)
			indian_main_line.rotation.z = 0.06
			var indian_lower_line := _add_visual_box(livery, "IndianLiveryLowerLine_%s" % side_name, Vector3(side * 1.022, 1.29, -1.03), Vector3(0.035, 0.055, 1.34), stripe_material)
			indian_lower_line.rotation.z = 0.06
			for motif_index in range(3):
				var motif := _add_visual_box(livery, "IndianLiveryMotif_%s_%d" % [side_name, motif_index], Vector3(side * 1.024, 1.68, -1.54 + float(motif_index) * 0.17), Vector3(0.03, 0.055, 0.12), accent_material)
				motif.rotation.y = deg_to_rad(24.0)
		var slogan := Label3D.new()
		slogan.name = "TruckSlogan_%s" % side_name
		slogan.text = str(appearance.get("slogan", ""))
		slogan.font_size = 17 if not is_european else 18
		slogan.pixel_size = 0.0020
		slogan.outline_size = 3
		slogan.modulate = Color(0.98, 0.97, 0.91)
		slogan.position = Vector3(side * 1.028, 1.76, -1.04)
		slogan.rotation.y = PI * 0.5 * side
		livery.add_child(slogan)
	var front_accent := _add_visual_box(livery, "TruckLiveryFrontAccent", Vector3(0.0, 1.57, -1.94), Vector3(1.46, 0.075, 0.026), accent_material)
	front_accent.rotation.z = 0.0

func _build_catalogue_specific_details(profile: Dictionary, details: Node3D) -> void:
	# Model-family details add actual 3D geometry to the procedural interim fleet.
	# These remain catalogue-specific procedural variants, not authored OEM assets.
	var model_name := str(profile.get("name", ""))
	var style_index := get_catalogue_model_style_index(model_name)
	if style_index < 0:
		return
	var root_name := "CatalogueGeometry"
	var old_root := details.get_node_or_null(root_name)
	if old_root != null:
		details.remove_child(old_root)
		old_root.queue_free()
	var root := Node3D.new()
	root.name = root_name
	details.add_child(root)
	var dark := _visual_material(Color(0.045, 0.055, 0.065), 0.78, 0.62)
	var trim := _visual_material(Color.from_hsv(float(style_index) / 15.0, 0.32, 0.78), 0.42, 0.72)
	var chrome := _visual_material(Color(0.58, 0.62, 0.65), 0.22, 0.88)
	# Every entry gets a distinct fascia signature and a family-specific roof/side treatment.
	var grille_count := 3 + style_index % 5
	for i in range(grille_count):
		var y := 0.91 + float(i) * (0.34 / float(maxi(grille_count - 1, 1)))
		_add_visual_box(root, "CatalogueGrille_%02d" % i, Vector3(0.0, y, -2.045), Vector3(0.72 + float(style_index % 3) * 0.08, 0.018, 0.028), trim)
	var badge_width := 0.16 + float(style_index % 4) * 0.035
	_add_visual_box(root, "CatalogueEmblem", Vector3(0.0, 1.50, -2.045), Vector3(badge_width, 0.075, 0.035), chrome)
	for side in [-1.0, 1.0]:
		var mirror_height := 2.15 + float(style_index % 3) * 0.07
		_add_visual_box(root, "CatalogueMirrorArm_%s" % str(side), Vector3(side * 1.12, mirror_height, -1.58), Vector3(0.16, 0.035, 0.035), dark)
		_add_visual_box(root, "CatalogueSideMarker_%s" % str(side), Vector3(side * 1.055, 1.12, -0.55), Vector3(0.035, 0.10, 0.22), trim)
		if style_index % 3 == 0:
			_add_visual_box(root, "CatalogueStep_%s" % str(side), Vector3(side * 1.12, 0.58, -0.28), Vector3(0.18, 0.12, 0.72), dark)
		elif style_index % 3 == 1:
			_add_visual_box(root, "CatalogueCabStripe_%s" % str(side), Vector3(side * 1.025, 1.47, -0.72), Vector3(0.025, 0.10, 1.28), trim)
		else:
			_add_visual_box(root, "CatalogueAirIntake_%s" % str(side), Vector3(side * 1.035, 1.72, -0.52), Vector3(0.035, 0.28, 0.24), dark)
		# Add a unique lower-cab service panel and wheel-arch accent per profile.
		var panel_width := 0.42 + float((style_index * 3) % 5) * 0.055
		_add_visual_box(root, "CatalogueServicePanel_%s" % str(side), Vector3(side * 1.035, 0.79, 0.22), Vector3(0.035, 0.22, panel_width), trim if style_index % 2 == 0 else dark)
		var arch_z := 1.38 + float(style_index % 4) * 0.08
		_add_visual_box(root, "CatalogueWheelArchAccent_%s" % str(side), Vector3(side * 1.035, 0.58, arch_z), Vector3(0.045, 0.22, 0.74), dark)
	if style_index % 2 == 0:
		_add_visual_box(root, "CatalogueRoofVisor", Vector3(0.0, 2.72, -1.82), Vector3(1.68, 0.11, 0.22), dark, Vector3(-0.10, 0.0, 0.0))
	else:
		for side in [-1.0, 1.0]:
			_add_visual_box(root, "CatalogueRoofLamp_%s" % str(side), Vector3(side * 0.62, 2.73, -1.83), Vector3(0.18, 0.10, 0.10), trim)

	# Fifteen independent fascia signatures: grille proportions, lamp spacing,
	# bumper width and grille-bar direction vary by catalogue entry.
	var grille_widths := [0.82, 0.96, 0.88, 1.02, 0.92, 1.04, 0.98, 0.94, 0.90, 1.00, 1.06, 0.86, 1.02, 0.84, 0.92, 1.00, 1.05, 0.97, 1.03, 0.99]
	var grille_heights := [0.38, 0.46, 0.42, 0.50, 0.44, 0.48, 0.52, 0.43, 0.47, 0.51, 0.49, 0.40, 0.46, 0.37, 0.44, 0.48, 0.51, 0.45, 0.53, 0.47]
	var bumper_widths := [2.08, 2.22, 2.16, 2.28, 2.24, 2.30, 2.26, 2.20, 2.18, 2.25, 2.32, 2.12, 2.29, 2.06, 2.16, 2.27, 2.31, 2.24, 2.29, 2.25]
	var lamp_widths := [0.30, 0.36, 0.34, 0.40, 0.38, 0.42, 0.39, 0.37, 0.35, 0.41, 0.43, 0.32, 0.40, 0.31, 0.35, 0.39, 0.41, 0.38, 0.42, 0.40]
	var grille_width: float = grille_widths[style_index]
	var grille_height: float = grille_heights[style_index]
	var lamp_width: float = lamp_widths[style_index]
	_add_visual_box(root, "CatalogueFasciaGrille", Vector3(0.0, 1.10, -2.075), Vector3(grille_width, grille_height, 0.045), dark)
	if style_index % 3 == 0:
		for bar in range(4 + style_index % 2):
			var bar_y := 1.10 - grille_height * 0.38 + float(bar) * grille_height * 0.19
			_add_visual_box(root, "CatalogueFasciaHorizontal_%02d" % bar, Vector3(0.0, bar_y, -2.108), Vector3(grille_width * 0.94, 0.018, 0.018), chrome)
	elif style_index % 3 == 1:
		for bar in range(5):
			var bar_x := -grille_width * 0.38 + float(bar) * grille_width * 0.19
			_add_visual_box(root, "CatalogueFasciaVertical_%02d" % bar, Vector3(bar_x, 1.10, -2.108), Vector3(0.018, grille_height * 0.88, 0.018), trim)
	else:
		for bar in range(3):
			var bar_y := 1.10 - grille_height * 0.28 + float(bar) * grille_height * 0.28
			_add_visual_box(root, "CatalogueFasciaWideSlat_%02d" % bar, Vector3(0.0, bar_y, -2.108), Vector3(grille_width * 0.96, 0.035, 0.022), chrome)
	var bumper_width: float = bumper_widths[style_index]
	_add_visual_box(root, "CatalogueBumperCore", Vector3(0.0, 0.70, -2.17), Vector3(bumper_width, 0.18, 0.22), chrome)
	for side in [-1.0, 1.0]:
		var lamp_x: float = side * (0.72 + float(style_index % 3) * 0.035)
		_add_visual_box(root, "CatalogueLampHousing_%s" % str(side), Vector3(lamp_x, 1.22, -2.105), Vector3(lamp_width + 0.07, 0.25, 0.055), dark)
		_add_visual_box(root, "CatalogueLampLens_%s" % str(side), Vector3(lamp_x, 1.22, -2.14), Vector3(lamp_width, 0.17 + float(style_index % 2) * 0.025, 0.025), trim)
		if style_index % 4 == 0:
			_add_visual_box(root, "CatalogueBumperStep_%s" % str(side), Vector3(side * 0.88, 0.59, -2.19), Vector3(0.34, 0.045, 0.24), dark)
		else:
			_add_visual_box(root, "CatalogueBumperCorner_%s" % str(side), Vector3(side * 1.02, 0.72, -2.19), Vector3(0.20, 0.20, 0.23), dark)

func apply_distance_wear(distance_m: float) -> void:
	if distance_m <= 0.0:
		return
	odometer_km += distance_m / 1000.0
	tyre_wear = minf(100.0, tyre_wear + distance_m * 0.000012)
	oil_condition = maxf(0.0, oil_condition - distance_m * 0.00001)
	engine_wear = minf(100.0, engine_wear + distance_m * 0.0000015)
	transmission_condition = maxf(0.0, transmission_condition - distance_m * 0.000002)
	suspension_condition = maxf(0.0, suspension_condition - distance_m * 0.000001)

func apply_collision_damage(impact_speed_kmh: float) -> float:
	# Reject non-finite collision telemetry before it can poison saved vehicle state.
	if not is_finite(impact_speed_kmh):
		return 0.0
	# Light, forgiving arcade-style damage: ordinary bumps barely affect condition.
	var impact := clampf(impact_speed_kmh, 0.0, 120.0)
	if impact < 22.0:
		return 0.0
	var normalized_impact := clampf((impact - 22.0) / 98.0, 0.0, 1.0)
	var damage := pow(normalized_impact, 1.65) * 2.5
	# Keep accumulated crash condition loss capped so repeated minor bumps
	# cannot make the truck unusable during ordinary driving.
	collision_damage = clampf(collision_damage + damage, 0.0, 25.0)
	engine_wear = minf(100.0, engine_wear + damage * 0.08)
	transmission_condition = maxf(0.0, transmission_condition - damage * 0.05)
	suspension_condition = maxf(0.0, suspension_condition - damage * 0.10)
	tyre_wear = minf(100.0, tyre_wear + damage * 0.06)
	return damage

func repair_collision_damage() -> void:
	collision_damage = 0.0
	engine_wear = maxf(0.0, engine_wear - 35.0)
	transmission_condition = minf(100.0, transmission_condition + 30.0)
	suspension_condition = minf(100.0, suspension_condition + 35.0)

func replace_tires() -> void:
	tyre_wear = 0.0
	if tyre_quality_multiplier < 1.0:
		tyre_quality_multiplier = 1.0

func fit_premium_tires() -> void:
	tyre_wear = 0.0
	tyre_quality_multiplier = 1.12

func change_engine_oil() -> void:
	oil_condition = 100.0
	engine_wear = maxf(0.0, engine_wear - 2.0)

func service_brakes() -> void:
	brake_wear = 0.0
	brake_temperature_c = 35.0

func service_transmission() -> void:
	transmission_condition = 100.0

func service_suspension() -> void:
	suspension_condition = 100.0

func get_estimated_average_km_per_litre() -> float:
	var maintenance_penalty := 1.0 + engine_wear * 0.006 + (100.0 - oil_condition) * 0.004 + tyre_wear * 0.004
	var load_penalty := 1.0 + (cargo_mass_kg + towed_mass_kg) / maxf(base_mass_kg, 1.0) * 0.22
	return 3.6 / maxf(maintenance_penalty * load_penalty, 0.1)

func _update_puncture_risk(delta: float, speed_mps: float) -> void:
	var risky_surface := road_surface_name.to_lower()
	var is_risky := risky_surface.contains("gravel") or risky_surface.contains("stone") or risky_surface.contains("dirt") or risky_surface.contains("rough") or risky_surface.contains("mud") or risky_surface.contains("pothole")
	if not is_risky or speed_mps < 8.0 or punctured_wheels.size() >= _wheel_nodes.size():
		_rough_surface_distance_m = maxf(0.0, _rough_surface_distance_m - delta * 2.0)
		return
	_rough_surface_distance_m += speed_mps * delta
	var wear_factor := 1.0 + tyre_wear / 45.0
	var threshold := 1800.0 / wear_factor
	if _rough_surface_distance_m >= threshold:
		_rough_surface_distance_m = 0.0
		if _puncture_rng.randf() < 0.28:
			var candidates: Array[String] = []
			for wheel in _wheel_nodes:
				var wheel_name := str(wheel.name)
				if not punctured_wheels.has(wheel_name):
					candidates.append(wheel_name)
			if not candidates.is_empty():
				punctured_wheels.append(candidates[_puncture_rng.randi_range(0, candidates.size() - 1)])

func repair_punctures() -> int:
	var repaired := punctured_wheels.size()
	punctured_wheels.clear()
	_rough_surface_distance_m = 0.0
	return repaired

func get_puncture_report() -> String:
	if punctured_wheels.is_empty():
		return "Tyre punctures: NONE"
	return "TYRE PUNCTURE: " + ", ".join(punctured_wheels)

func get_maintenance_report() -> String:
	return "Tyres %.0f%% worn | Oil %.0f%% used | Brakes %.0f%% worn | Engine %.0f%% worn | Gearbox %.0f%% | Suspension %.0f%% | Crash %.0f%% | %.0f km\n%s" % [tyre_wear, 100.0 - oil_condition, brake_wear, engine_wear, transmission_condition, suspension_condition, collision_damage, odometer_km, get_puncture_report()]
