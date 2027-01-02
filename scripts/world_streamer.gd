extends Node3D
class_name IndianWorldStreamer

signal toll_gate_reached(gate: Area3D)
signal weighbridge_reached(gate: Area3D)

const SEGMENT_LENGTH := 120.0
const KEEP_BEHIND := 2
const KEEP_AHEAD := 8
const ROAD_WIDTH := 12.0
const WORLD_HALF_WIDTH := 52.0
const TERRAIN_SHADER := preload("res://shaders/procedural_terrain.gdshader")
const BUILDING_SHADER := preload("res://shaders/building_pbr.gdshader")
const FOLIAGE_SHADER := preload("res://shaders/foliage_pbr.gdshader")
const ROAD_SHADER := preload("res://shaders/road_pbr.gdshader")
const SCENERY_DETAIL_RANGE := 260.0
var _last_streamed_index := -2147483648
var _route_profile_offset := 0
var _route_profile_seed := 0

var player: Node3D
var chunks: Dictionary = {}
var water_material: ShaderMaterial
var weather_wetness := 0.0
var snow_cover := 0.0
var night_mode := false
var road_materials: Array[Material] = []
var chunk_road_materials: Dictionary = {}

const ROAD_SURFACES := [
	{"name": "Asphalt", "friction": 2.8, "suspension": 1.0, "color": Color(0.105, 0.115, 0.13)},
	{"name": "Patched asphalt", "friction": 2.65, "suspension": 0.94, "color": Color(0.13, 0.135, 0.14)},
	{"name": "Rough asphalt", "friction": 2.35, "suspension": 0.82, "color": Color(0.15, 0.145, 0.13)},
	{"name": "Loose gravel", "friction": 1.65, "suspension": 0.76, "color": Color(0.31, 0.29, 0.25)},
	{"name": "Kachha dirt", "friction": 1.25, "suspension": 0.66, "color": Color(0.36, 0.27, 0.17)},
	{"name": "Wet mud", "friction": 0.95, "suspension": 0.62, "color": Color(0.23, 0.19, 0.14)},
	{"name": "Stone road", "friction": 1.45, "suspension": 0.72, "color": Color(0.34, 0.34, 0.31)},
	{"name": "Flooded road", "friction": 1.05, "suspension": 0.70, "color": Color(0.19, 0.25, 0.26)}
]

func _ready() -> void:
	_make_water_material()

func set_night_mode(enabled: bool) -> void:
	night_mode = enabled
	for light_node in get_tree().get_nodes_in_group("night_lights"):
		if is_instance_valid(light_node):
			light_node.visible = night_mode

static func sanitize_weather_amount(value: float, fallback: float = 0.0) -> float:
	if not is_finite(value):
		return clampf(fallback, 0.0, 1.0)
	return clampf(value, 0.0, 1.0)

func set_weather_wetness(value: float) -> void:
	weather_wetness = sanitize_weather_amount(value)
	_update_road_weather_materials()
	var puddles_active := weather_wetness > 0.5
	for puddle in get_tree().get_nodes_in_group("rain_puddles"):
		if is_instance_valid(puddle):
			puddle.visible = puddles_active
			var sensor := puddle.get_node_or_null("PuddleSurfaceSensor") as Area3D
			if sensor != null:
				sensor.monitoring = puddles_active
				sensor.monitorable = puddles_active

func set_snow_cover(value: float) -> void:
	snow_cover = sanitize_weather_amount(value)
	_update_road_weather_materials()
	for bank in get_tree().get_nodes_in_group("snow_banks"):
		if is_instance_valid(bank):
			bank.visible = snow_cover > 0.0

func _update_road_weather_materials() -> void:
	for i in range(road_materials.size() - 1, -1, -1):
		var material := road_materials[i]
		if not is_instance_valid(material):
			road_materials.remove_at(i)
			continue
		if material is ShaderMaterial:
			var road_shader_material := material as ShaderMaterial
			road_shader_material.set_shader_parameter("wetness", weather_wetness)
			road_shader_material.set_shader_parameter("snow_cover", snow_cover)
		elif material is StandardMaterial3D:
			var standard_material := material as StandardMaterial3D
			var dry_color: Color = standard_material.get_meta("dry_color", standard_material.albedo_color)
			var wet_color := dry_color.lerp(Color(0.075, 0.10, 0.13), weather_wetness * 0.55)
			standard_material.albedo_color = wet_color.lerp(Color(0.72, 0.78, 0.84), snow_cover * 0.72)
			standard_material.roughness = lerpf(lerpf(0.82, 0.18, weather_wetness), 0.92, snow_cover)

func follow(target: Node3D) -> void:
	player = target
	_update_chunks(true)

func set_route_profile(seed_value: int) -> void:
	_route_profile_seed = seed_value
	_route_profile_offset = posmod(abs(seed_value), 18)
	for chunk in chunks.values():
		if is_instance_valid(chunk):
			chunk.queue_free()
	chunks.clear()
	for material in chunk_road_materials.values():
		for road_material in material:
			road_materials.erase(road_material)
	chunk_road_materials.clear()
	_last_streamed_index = -2147483648
	if is_instance_valid(player):
		_update_chunks(true)

static func get_route_profile_index(segment_index: int, route_offset: int) -> int:
	return segment_index + posmod(route_offset, 18)

static func get_segment_index_from_world_position(world_position: Vector3) -> int:
	if not is_finite(world_position.x) or not is_finite(world_position.y) or not is_finite(world_position.z):
		return 0
	return int(floor(-world_position.z / SEGMENT_LENGTH))

static func get_segment_progress_m(world_position: Vector3) -> float:
	# Keep progress consistent with segment-index validation: a partially
	# invalid Vector3 must never produce progress from its remaining Z value.
	if not is_finite(world_position.x) or not is_finite(world_position.y) or not is_finite(world_position.z):
		return 0.0
	var segment_index := get_segment_index_from_world_position(world_position)
	return clampf(-world_position.z - float(segment_index) * SEGMENT_LENGTH, 0.0, SEGMENT_LENGTH)

static func get_main_route_node_id(world_position: Vector3) -> String:
	return "main_%d" % get_segment_index_from_world_position(world_position)

static func get_route_node_distance_m(from_segment: int, to_segment: int) -> float:
	return absf(float(to_segment - from_segment) * SEGMENT_LENGTH)

static func is_crossroad_profile(profile_index: int) -> bool:
	var normalized := posmod(profile_index, 18)
	return normalized == 1 or normalized == 16

static func is_t_junction_profile(profile_index: int) -> bool:
	return not is_crossroad_profile(profile_index) and posmod(profile_index, 10) == 7

static func get_junction_kind(profile_index: int) -> String:
	if is_crossroad_profile(profile_index):
		return "CROSSROAD"
	if is_t_junction_profile(profile_index):
		return "T_JUNCTION"
	return "NONE"

static func get_junction_branch_side(profile_index: int) -> String:
	return "LEFT" if posmod(profile_index, 2) == 0 else "RIGHT"

static func get_junction_route_options(profile_index: int) -> Array[String]:
	var kind := get_junction_kind(profile_index)
	if kind == "CROSSROAD":
		return ["STRAIGHT", "LEFT", "RIGHT"]
	if kind == "T_JUNCTION":
		return ["STRAIGHT", get_junction_branch_side(profile_index)]
	return ["STRAIGHT"]

static func get_next_junction_guidance(travelled_m: float, route_offset: int, max_distance_m: float = 1440.0) -> String:
	if not is_finite(travelled_m) or not is_finite(max_distance_m):
		return "ROAD: route position unavailable"
	var safe_distance := maxf(0.0, travelled_m)
	var safe_range := clampf(max_distance_m, 0.0, 1440.0)
	var current_segment := int(floor(safe_distance / SEGMENT_LENGTH))
	for look_ahead in range(0, 13):
		var segment_index := current_segment + look_ahead
		var profile_index := get_route_profile_index(segment_index, route_offset)
		var junction_kind := get_junction_kind(profile_index)
		if junction_kind == "NONE":
			continue
		var junction_distance := float(segment_index) * SEGMENT_LENGTH + SEGMENT_LENGTH * 0.5 - safe_distance
		if junction_distance < -2.0:
			continue
		if junction_distance > safe_range:
			return "ROAD: NO JUNCTION BEFORE DESTINATION"
		var options := get_junction_route_options(profile_index)
		var option_text := " / ".join(PackedStringArray(options))
		if junction_kind == "CROSSROAD":
			return "ROAD: CROSSROAD IN %.0f m — %s" % [maxf(0.0, junction_distance), option_text]
		return "ROAD: T-JUNCTION IN %.0f m — %s" % [maxf(0.0, junction_distance), option_text]
	return "ROAD: NO JUNCTION IN NEXT %.1f KM" % (safe_range / 1000.0)

static func build_route_graph(first_segment: int, last_segment: int, route_offset: int) -> Dictionary:
	var start_index := mini(first_segment, last_segment)
	var end_index := maxi(first_segment, last_segment)
	var nodes: Dictionary = {}
	var edges: Array[Dictionary] = []
	for segment_index in range(start_index, end_index + 1):
		var profile_index := get_route_profile_index(segment_index, route_offset)
		var main_id := "main_%d" % segment_index
		nodes[main_id] = {"segment":segment_index, "kind":"MAIN", "junction":get_junction_kind(profile_index)}
		if segment_index < end_index:
			edges.append({"from":main_id, "to":"main_%d" % (segment_index + 1), "choice":"STRAIGHT"})
		var kind := get_junction_kind(profile_index)
		if kind == "NONE":
			continue
		var branch_sides: Array[String] = []
		if kind == "CROSSROAD":
			branch_sides = ["LEFT", "RIGHT"]
		else:
			branch_sides = [get_junction_branch_side(profile_index)]
		for side in branch_sides:
			var branch_id := "branch_%d_%s" % [segment_index, side.to_lower()]
			nodes[branch_id] = {"segment":segment_index, "kind":"BRANCH", "side":side}
			edges.append({"from":main_id, "to":branch_id, "choice":side})
			# Generated branch prototypes rejoin the corridor after one segment.
			# This remains an abstract planning graph, not GPS road geometry.
			if segment_index + 1 <= end_index:
				edges.append({"from":branch_id, "to":"main_%d" % (segment_index + 1), "choice":"REJOIN"})
	return {"nodes":nodes, "edges":edges}


static func find_route_path(graph: Dictionary, start_id: String, destination_id: String) -> Array[String]:
	var nodes_value = graph.get("nodes", {})
	var edges_value = graph.get("edges", [])
	if not (nodes_value is Dictionary) or not (edges_value is Array):
		return []
	var nodes: Dictionary = nodes_value
	if not nodes.has(start_id) or not nodes.has(destination_id):
		return []
	if start_id == destination_id:
		return [start_id]
	var adjacency: Dictionary = {}
	for edge_value in edges_value:
		if not (edge_value is Dictionary):
			continue
		var edge: Dictionary = edge_value
		var from_id := str(edge.get("from", ""))
		var to_id := str(edge.get("to", ""))
		if from_id.is_empty() or to_id.is_empty() or not nodes.has(from_id) or not nodes.has(to_id):
			continue
		if not adjacency.has(from_id):
			adjacency[from_id] = []
		adjacency[from_id].append(to_id)
	var queue: Array[String] = [start_id]
	var visited: Dictionary = {start_id: true}
	var parents: Dictionary = {}
	var cursor := 0
	while cursor < queue.size() and cursor < 20000:
		var current_id := queue[cursor]
		cursor += 1
		var neighbours: Array = adjacency.get(current_id, [])
		for next_value in neighbours:
			var next_id := str(next_value)
			if visited.has(next_id):
				continue
			visited[next_id] = true
			parents[next_id] = current_id
			if next_id == destination_id:
				var path: Array[String] = [destination_id]
				var backtrack_id := destination_id
				while backtrack_id != start_id:
					backtrack_id = str(parents.get(backtrack_id, ""))
					if backtrack_id.is_empty():
						return []
					path.push_front(backtrack_id)
				return path
			queue.append(next_id)
	return []

func _process(_delta: float) -> void:
	if is_instance_valid(player):
		_update_chunks(false)

func _update_chunks(force: bool) -> void:
	if not is_instance_valid(player):
		return
	# Reuse the finite-safe segment conversion shared with route/GPS helpers.
	# Invalid world coordinates must not reach floor()/integer conversion or
	# create a chunk under an undefined segment index.
	var world_position := player.global_position
	if not is_finite(world_position.x) or not is_finite(world_position.y) or not is_finite(world_position.z):
		return
	var current_index := get_segment_index_from_world_position(world_position)
	if not force and current_index == _last_streamed_index:
		return
	_last_streamed_index = current_index
	var first_index := current_index - KEEP_BEHIND
	var last_index := current_index + KEEP_AHEAD
	for index in range(first_index, last_index + 1):
		if not chunks.has(index):
			chunks[index] = _create_segment(index)
	for key in chunks.keys():
		var index := int(key)
		if index < first_index or index > last_index:
			var old_chunk: Node3D = chunks[index]
			old_chunk.queue_free()
			if chunk_road_materials.has(index):
				for material in chunk_road_materials[index]:
					road_materials.erase(material)
				chunk_road_materials.erase(index)
			chunks.erase(index)

func _create_segment(index: int) -> Node3D:
	var material_start := road_materials.size()
	var root := Node3D.new()
	root.name = "WorldSegment_%d" % index
	root.position.z = -float(index) * SEGMENT_LENGTH - SEGMENT_LENGTH * 0.5
	add_child(root)

	var profile_index := get_route_profile_index(index, _route_profile_offset)
	var rng := RandomNumberGenerator.new()
	rng.seed = abs(hash("indian-world-%d-%d" % [index, _route_profile_seed])) + 1

	var terrain_mesh := _add_box(root, "Terrain", Vector3(0, -0.62, 0), Vector3(WORLD_HALF_WIDTH * 2.0, 0.5, SEGMENT_LENGTH), _material(Color(0.30, 0.36, 0.19)), true)
	var terrain_shader := ShaderMaterial.new()
	terrain_shader.shader = TERRAIN_SHADER
	terrain_shader.set_shader_parameter("base_color", Color(0.30, 0.36, 0.19))
	terrain_shader.set_shader_parameter("noise_scale", 2.8)
	terrain_shader.set_shader_parameter("bump_strength", 0.32)
	terrain_mesh.material_override = terrain_shader
	_add_terrain_surface_sensor(root)
	_add_road(root, profile_index)
	if posmod(profile_index, 18) == 14:
		_add_gorge_bridge(root, profile_index)
	elif posmod(profile_index, 18) == 15:
		_add_rock_tunnel(root, profile_index)
	elif posmod(profile_index, 18) == 4:
		_add_road_culvert(root, profile_index)
	_add_mountain_backdrop(root, profile_index)
	_add_lane_markings(root, profile_index)
	_add_roadside_safety_details(root, profile_index)
	_apply_segment_grade(root, profile_index, get_road_width_for(profile_index))
	_add_mp_region_sign(root, profile_index)
	_add_rain_puddles(root, rng)

	var zone := _zone_for(profile_index)
	match zone:
		"village":
			_add_village(root, rng, profile_index)
		"city":
			_add_city(root, rng, profile_index)
		"farmland":
			_add_farmland(root, rng, profile_index)
		_:
			_add_rural_roadsides(root, rng, profile_index)

	if profile_index % 7 == 3:
		_add_side_road(root, 1.0, "gravel", rng)
		_add_roadwork_scene(root, 1.0)
	elif profile_index % 9 == 5:
		_add_side_road(root, -1.0, "dirt", rng)
		_add_roadwork_scene(root, -1.0)
	elif profile_index % 11 == 6:
		_add_side_road(root, 1.0, "stone", rng)

	if profile_index % 13 == 8:
		_add_water_feature(root, rng, true)
	elif profile_index % 6 == 2:
		_add_water_feature(root, rng, false)
	if posmod(profile_index, 18) == 10:
		_add_river_ford(root, profile_index)
	if posmod(profile_index, 18) == 8 or posmod(profile_index, 18) == 9:
		_add_field_track(root, -1.0 if posmod(profile_index, 2) == 0 else 1.0)
	if posmod(profile_index, 18) == 1 or posmod(profile_index, 18) == 16:
		_add_crossroad_junction(root, rng, profile_index)
	elif posmod(profile_index, 10) == 7:
		_add_t_junction(root, rng, profile_index)
	_add_snow_roadside_edges(root)
	chunk_road_materials[index] = road_materials.slice(material_start)

	return root

static func calculate_mountain_peak_height(global_point: int, side_index: int, ridge: int) -> float:
	var height := 15.0 + float(posmod(hash("mountain-%d-%d-%d" % [side_index, ridge, global_point]), 2400)) / 100.0
	return height * 0.78 if ridge == 0 else height

func _add_mountain_backdrop(root: Node3D, segment_index: int) -> void:
	# Build a shallow triangular mountain cross-section instead of a flat
	# vertical curtain. Two sloped faces per ridge provide visible depth.
	for side_index in range(2):
		var side := -1.0 if side_index == 0 else 1.0
		for ridge in range(2):
			var surface := SurfaceTool.new()
			surface.begin(Mesh.PRIMITIVE_TRIANGLES)
			var ridge_x := side * (66.0 + float(ridge) * 23.0)
			var inner_x := ridge_x - side * 19.0
			var outer_x := ridge_x + side * 19.0
			for point_index in range(16):
				var global_point := segment_index * 16 + point_index
				var z0 := 60.0 - float(point_index) * 7.5
				var z1 := z0 - 7.5
				var peak0 := Vector3(ridge_x, calculate_mountain_peak_height(global_point, side_index, ridge), z0)
				var peak1 := Vector3(ridge_x, calculate_mountain_peak_height(global_point + 1, side_index, ridge), z1)
				var inner0 := Vector3(inner_x, -0.58, z0)
				var inner1 := Vector3(inner_x, -0.58, z1)
				var outer0 := Vector3(outer_x, -0.58, z0)
				var outer1 := Vector3(outer_x, -0.58, z1)
				surface.add_vertex(inner0)
				surface.add_vertex(peak0)
				surface.add_vertex(peak1)
				surface.add_vertex(inner0)
				surface.add_vertex(peak1)
				surface.add_vertex(inner1)
				surface.add_vertex(peak0)
				surface.add_vertex(outer0)
				surface.add_vertex(outer1)
				surface.add_vertex(peak0)
				surface.add_vertex(outer1)
				surface.add_vertex(peak1)
			surface.generate_normals()
			var mountain := MeshInstance3D.new()
			mountain.name = "DistantMountainRange_%d_%d" % [side_index, ridge]
			mountain.mesh = surface.commit()
			var material := StandardMaterial3D.new()
			material.albedo_color = Color(0.19, 0.25, 0.25) if ridge == 0 else Color(0.28, 0.32, 0.31)
			material.roughness = 1.0
			material.cull_mode = BaseMaterial3D.CULL_DISABLED
			mountain.material_override = material
			mountain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(mountain)


func _add_gorge_bridge(root: Node3D, index: int) -> void:
	# The road deck remains the streamed carriageway; this adds a visible
	# bridge structure, guardrails, expansion joints and gorge water below.
	var width := get_road_width_for(index)
	var rail_x := width * 0.5 + 0.42
	var barrier_material := _material(Color(0.68, 0.70, 0.68))
	var concrete_material := _material(Color(0.36, 0.38, 0.37))
	var water_material_local := _material(Color(0.075, 0.24, 0.31, 0.82))
	water_material_local.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_add_box(root, "Bridge gorge water", Vector3(0.0, -3.25, 0.0), Vector3(width + 36.0, 0.08, SEGMENT_LENGTH + 8.0), water_material_local)
	var pier_positions := [-42.0, 0.0, 42.0]
	for side_index in range(2):
		var side := -1.0 if side_index == 0 else 1.0
		_add_box(root, "Bridge concrete parapet %d" % side_index, Vector3(side * rail_x, 0.48, 0.0), Vector3(0.42, 1.18, SEGMENT_LENGTH), barrier_material, true)
		_add_box(root, "Bridge steel top rail %d" % side_index, Vector3(side * rail_x, 1.12, 0.0), Vector3(0.16, 0.12, SEGMENT_LENGTH), _material(Color(0.78, 0.80, 0.78)), true)
		for pier_index in range(pier_positions.size()):
			var pier_z: float = pier_positions[pier_index]
			_add_box(root, "Bridge pier %d %d" % [side_index, pier_index], Vector3(side * (rail_x + 2.0), -1.95, pier_z), Vector3(1.15, 3.3, 1.8), concrete_material, true)
	for joint_z in [-48.0, -24.0, 24.0, 48.0]:
		_add_box(root, "Bridge expansion joint", Vector3(0.0, -0.025, joint_z), Vector3(width - 0.25, 0.035, 0.18), _material(Color(0.08, 0.09, 0.10)))
	for side in [-1.0, 1.0]:
		_add_box(root, "Bridge end marker", Vector3(side * (rail_x + 0.35), 1.65, -53.0), Vector3(0.18, 0.34, 0.18), _material(Color(0.95, 0.70, 0.12)))
	_add_sign(root, "पुल • BRIDGE", Vector3(rail_x + 3.0, 2.4, -48.0))

func _add_road_culvert(root: Node3D, index: int) -> void:
	# A small concrete box culvert carries a roadside drainage channel beneath
	# the road corridor. Its twin outlets, wing walls and water are visible
	# from both shoulders without changing the main carriageway collision.
	var width := get_road_width_for(index)
	var outlet_x := width * 0.5 + 1.65
	var concrete := _material(Color(0.48, 0.47, 0.42))
	var inner := _material(Color(0.055, 0.075, 0.075))
	var water := _material(Color(0.10, 0.30, 0.34, 0.78))
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for side_index in range(2):
		var side := -1.0 if side_index == 0 else 1.0
		var x := side * outlet_x
		_add_box(root, "Road culvert outlet mouth %d" % side_index, Vector3(x, -0.05, 0.0), Vector3(0.10, 1.25, 2.0), inner)
		_add_box(root, "Road culvert headwall %d" % side_index, Vector3(x, 0.02, 0.0), Vector3(0.42, 1.65, 3.0), concrete, true)
		_add_box(root, "Road culvert lintel %d" % side_index, Vector3(x + side * 0.24, 0.78, 0.0), Vector3(0.62, 0.28, 3.45), concrete, true)
		for wing_index in range(2):
			var wing_side := -1.0 if wing_index == 0 else 1.0
			var wing := _add_box(root, "Road culvert wing wall %d %d" % [side_index, wing_index], Vector3(x + side * 0.30, -0.02, wing_side * 1.75), Vector3(0.58, 1.45, 0.48), concrete, true)
			wing.rotation_degrees.y = wing_side * side * 12.0
		_add_box(root, "Road culvert outlet water %d" % side_index, Vector3(side * (outlet_x + 2.2), -0.52, 0.0), Vector3(4.6, 0.035, 1.35), water)
		_add_box(root, "Road culvert channel bed %d" % side_index, Vector3(side * (outlet_x + 2.2), -0.62, 0.0), Vector3(4.8, 0.16, 1.65), _material(Color(0.34, 0.32, 0.27)), true)
	_add_sign(root, "पुलिया • CULVERT", Vector3(outlet_x + 3.0, 1.8, -4.0))

func _add_rock_tunnel(root: Node3D, index: int) -> void:
	# A full-clearance portal and roof surround the existing road without
	# changing its width or road-surface sensor placement.
	var width := get_road_width_for(index)
	var half_width := width * 0.5 + 1.45
	var rock := _material(Color(0.25, 0.27, 0.26))
	var inner := _material(Color(0.12, 0.14, 0.15))
	_add_box(root, "Tunnel left rock wall", Vector3(-half_width - 1.1, 2.25, 0.0), Vector3(2.2, 5.0, SEGMENT_LENGTH), rock, true)
	_add_box(root, "Tunnel right rock wall", Vector3(half_width + 1.1, 2.25, 0.0), Vector3(2.2, 5.0, SEGMENT_LENGTH), rock, true)
	_add_box(root, "Tunnel roof shell", Vector3(0.0, 5.25, 0.0), Vector3(width + 7.0, 1.0, SEGMENT_LENGTH), rock, true)
	_add_box(root, "Tunnel inner ceiling", Vector3(0.0, 4.72, 0.0), Vector3(width + 3.8, 0.10, SEGMENT_LENGTH - 2.0), inner)
	for portal_z in [-58.0, 58.0]:
		_add_box(root, "Tunnel portal crown", Vector3(0.0, 5.0, portal_z), Vector3(width + 7.0, 1.0, 1.5), rock, true)
		for side in [-1.0, 1.0]:
			_add_box(root, "Tunnel portal pier", Vector3(side * half_width, 2.2, portal_z), Vector3(1.1, 4.5, 1.5), rock, true)
	for lamp_z in range(-45, 50, 15):
		var lamp_material := _material(Color(0.92, 0.82, 0.58))
		lamp_material.emission_enabled = true
		lamp_material.emission = Color(0.92, 0.72, 0.42)
		lamp_material.emission_energy_multiplier = 0.35
		var lamp := _add_box(root, "Tunnel ceiling lamp", Vector3(0.0, 4.58, float(lamp_z)), Vector3(0.48, 0.07, 0.24), lamp_material)
		lamp.add_to_group("night_lights")
		lamp.add_to_group("tunnel_ceiling_lamps")
		lamp.visible = night_mode
		var light := OmniLight3D.new()
		light.name = "Tunnel ceiling light"
		light.add_to_group("tunnel_ceiling_lights")
		light.position = Vector3(0.0, 4.42, float(lamp_z))
		light.light_color = Color(1.0, 0.78, 0.52)
		light.light_energy = 0.55
		light.omni_range = 8.0
		light.omni_attenuation = 1.4
		light.shadow_enabled = false
		light.add_to_group("night_lights")
		light.visible = night_mode
		root.add_child(light)
	_add_sign(root, "सुरंग • TUNNEL", Vector3(half_width + 3.0, 2.7, -52.0))

func _add_crossroad_junction(root: Node3D, rng: RandomNumberGenerator, index: int) -> void:
	var road_width := get_road_width_for(index)
	var cross_width := 12.0 if road_width < 14.0 else road_width
	_add_box(root, "Four-way crossroad asphalt", Vector3(0.0, -0.19, 0.0), Vector3(42.0, 0.30, cross_width + 5.0), _road_surface_material(Color(0.12, 0.125, 0.13)), true)
	_add_box(root, "Four-way junction merge apron", Vector3(0.0, -0.12, 0.0), Vector3(road_width + 5.0, 0.18, cross_width + 5.0), _material(Color(0.22, 0.22, 0.20)), true)
	for side in [-1.0, 1.0]:
		_add_sign(root, "चौराहा / CROSSROAD", Vector3(side * 18.0, 2.4, -18.0))
		_add_traffic_signal(root, Vector3(side * 8.0, 0.0, -cross_width * 0.5 - 2.0), Vector3(-side, 0.0, 0.0), float(index % 20))
	for line_index in range(2):
		var stop_line_z := -cross_width * 0.5 - 3.0 if line_index == 0 else cross_width * 0.5 + 3.0
		_add_box(root, "Crossroad stop line %d" % line_index, Vector3(0.0, -0.025, stop_line_z), Vector3(road_width + 4.0, 0.035, 0.22), _material(Color(0.94, 0.92, 0.82)))
	for x in [-road_width * 0.5 - 3.0, road_width * 0.5 + 3.0]:
		_add_box(root, "Crossroad side stop line", Vector3(x, -0.025, 0.0), Vector3(0.22, 0.035, cross_width + 4.0), _material(Color(0.94, 0.92, 0.82)))
	_add_box(root, "Crossroad north branch", Vector3(0.0, -0.20, -38.0), Vector3(cross_width, 0.28, 42.0), _material(Color(0.13, 0.135, 0.14)), true)
	_add_box(root, "Crossroad south branch", Vector3(0.0, -0.20, 38.0), Vector3(cross_width, 0.28, 42.0), _material(Color(0.13, 0.135, 0.14)), true)

func _add_t_junction(root: Node3D, rng: RandomNumberGenerator, index: int) -> void:
	var side := -1.0 if index % 2 == 0 else 1.0
	_add_traffic_signal(root, Vector3(-5.2, 0.0, -2.0), Vector3(0.0, 0.0, -1.0), 0.0)
	_add_traffic_signal(root, Vector3(5.2, 0.0, -14.0), Vector3(0.0, 0.0, 1.0), 10.0)
	var branch_center_x := side * 18.0
	_add_box(root, "Village junction branch", Vector3(branch_center_x, -0.20, -8.0), Vector3(25.0, 0.30, 8.5), _material(Color(0.20, 0.21, 0.20)), true)
	_add_box(root, "Junction merge apron", Vector3(side * 8.4, -0.12, -8.0), Vector3(7.5, 0.16, 10.0), _material(Color(0.25, 0.25, 0.23)), true)
	_add_box(root, "Junction stop line", Vector3(side * 4.7, -0.025, -8.0), Vector3(0.16, 0.035, 7.5), _material(Color(0.94, 0.92, 0.82)))
	for marker_index in range(5):
		_add_box(root, "Branch centre marking", Vector3(branch_center_x + side * (float(marker_index) * 4.2 - 8.0), -0.025, -8.0), Vector3(2.0, 0.035, 0.13), _material(Color(0.92, 0.89, 0.76)))
	_add_sign(root, "गाँव मार्ग / VILLAGE ROAD", Vector3(side * 5.8, 2.2, -17.0))
	_add_sign(root, "धीरे चलें / SLOW", Vector3(-side * 5.8, 2.0, -17.0))
	for edge in [-1.0, 1.0]:
		_add_box(root, "Junction shoulder curb", Vector3(branch_center_x, 0.02, -8.0 + edge * 5.0), Vector3(25.0, 0.22, 0.35), _material(Color(0.55, 0.53, 0.45)), true)
	if rng.randf() > 0.45:
		_add_box(root, "Junction reflector board", Vector3(side * 5.3, 1.1, -13.5), Vector3(0.16, 0.75, 0.9), _material(Color(0.95, 0.56, 0.08)))

func _add_traffic_signal(root: Node3D, position: Vector3, direction: Vector3, phase_offset: float = 0.0) -> void:
	var signal_node := Node3D.new()
	signal_node.name = "VillageTrafficSignal"
	signal_node.set_script(load("res://scripts/traffic_signal.gd"))
	signal_node.set("controlled_direction", direction)
	signal_node.set("cycle_offset_seconds", phase_offset)
	signal_node.position = position
	_add_box(signal_node, "SignalPole", Vector3(0.0, 2.1, 0.0), Vector3(0.16, 4.2, 0.16), _material(Color(0.18, 0.19, 0.20)), true)
	_add_box(signal_node, "SignalHousing", Vector3(0.0, 3.55, -0.12), Vector3(0.72, 1.72, 0.38), _material(Color(0.045, 0.05, 0.055)), true)
	for i in range(3):
		var lamp := MeshInstance3D.new()
		lamp.name = ["RED", "AMBER", "GREEN"][i]
		var sphere := SphereMesh.new()
		sphere.radius = 0.19
		sphere.height = 0.38
		lamp.mesh = sphere
		lamp.position = Vector3(0.0, 4.08 - float(i) * 0.53, -0.34)
		var lamp_material := StandardMaterial3D.new()
		lamp_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		lamp_material.albedo_color = [Color(0.9, 0.025, 0.01), Color(0.95, 0.45, 0.015), Color(0.02, 0.78, 0.12)][i]
		lamp_material.emission_enabled = true
		lamp_material.emission = lamp_material.albedo_color
		lamp_material.emission_energy_multiplier = 0.12
		lamp.material_override = lamp_material
		signal_node.add_child(lamp)
	root.add_child(signal_node)

static func get_water_sensor_height(depth_m: float, safety_margin: float = 0.08) -> float:
	var safe_depth := clampf(depth_m, 0.0, 0.65) if is_finite(depth_m) else 0.0
	var safe_margin := clampf(safety_margin, 0.0, 0.20) if is_finite(safety_margin) else 0.08
	return clampf(safe_depth + safe_margin, 0.12, 0.75)

func _add_rain_puddles(root: Node3D, rng: RandomNumberGenerator) -> void:
	var puddle_material := StandardMaterial3D.new()
	puddle_material.albedo_color = Color(0.28, 0.40, 0.48, 0.48)
	puddle_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	puddle_material.metallic = 0.22
	puddle_material.roughness = 0.16
	for i in range(5):
		var puddle := MeshInstance3D.new()
		puddle.name = "RainRoadPuddle"
		var puddle_mesh := PlaneMesh.new()
		puddle_mesh.size = Vector2(rng.randf_range(0.55, 1.5), rng.randf_range(0.8, 2.2))
		puddle.mesh = puddle_mesh
		puddle.position = Vector3(rng.randf_range(-4.8, 4.8), -0.035, rng.randf_range(-52.0, 52.0))
		puddle.material_override = puddle_material
		puddle.add_to_group("rain_puddles")
		puddle.visible = weather_wetness > 0.5
		root.add_child(puddle)
		var sensor := Area3D.new()
		sensor.name = "PuddleSurfaceSensor"
		var sensor_height := get_water_sensor_height(0.08)
		sensor.position = Vector3(0.0, sensor_height * 0.5, 0.0)
		sensor.collision_layer = 0
		sensor.collision_mask = 1
		sensor.monitoring = weather_wetness > 0.5
		sensor.monitorable = weather_wetness > 0.5
		var sensor_shape_node := CollisionShape3D.new()
		var sensor_shape := BoxShape3D.new()
		sensor_shape.size = Vector3(puddle_mesh.size.x, sensor_height, puddle_mesh.size.y)
		sensor_shape_node.shape = sensor_shape
		sensor.add_child(sensor_shape_node)
		var contact_id := sensor.get_instance_id()
		sensor.body_entered.connect(_on_surface_body_entered.bind("Puddle water", 0.92, 0.88, contact_id))
		sensor.body_exited.connect(_on_surface_body_exited.bind(contact_id))
		puddle.add_child(sensor)

func _add_roadwork_scene(root: Node3D, detour_side: float) -> void:
	_add_sign(root, "आगे सड़क खुदी है / ROAD WORK", Vector3(-9.0, 2.5, -35.0))
	var barrier_x := -2.8 if detour_side > 0.0 else 2.8
	_add_box(root, "Roadwork barricade", Vector3(barrier_x, 0.72, -23.0), Vector3(5.2, 1.25, 0.35), _material(Color(0.82, 0.28, 0.10)), true)
	for i in range(5):
		var cone_x := barrier_x - 2.4 + float(i) * 1.2
		_add_cylinder(root, "Roadwork cone", Vector3(cone_x, 0.42, -27.0), 0.22, 0.85, _material(Color(0.95, 0.32, 0.06)))
	_add_box(root, "Excavated road patch", Vector3(0.0, -0.045, -36.0), Vector3(5.2, 0.04, 8.0), _material(Color(0.25, 0.20, 0.14)))

static func get_mp_region_for(index: int) -> String:
	var cycle := posmod(index, 30)
	if cycle <= 5:
		return "MALWA PLATEAU"
	if cycle <= 10:
		return "NARMADA VALLEY"
	if cycle <= 15:
		return "SATPURA HILLS"
	if cycle <= 20:
		return "BUNDELKHAND"
	if cycle <= 25:
		return "MAHAKOSHAL"
	return "CHAMBAL REGION"

func _add_mp_region_sign(root: Node3D, index: int) -> void:
	if posmod(index, 3) != 0:
		return
	var road_width := get_road_width_for(index)
	var side := -1.0 if posmod(index, 2) == 0 else 1.0
	var region_name := get_mp_region_for(index)
	_add_sign(root, "MADHYA PRADESH • %s" % region_name, Vector3(side * (road_width * 0.5 + 3.0), 2.25, -45.0))
	if region_name == "SATPURA HILLS":
		_add_sign(root, "सतपुड़ा पर्वतमाला • SATPURA", Vector3(-side * 10.0, 2.0, 42.0))
	elif region_name == "NARMADA VALLEY":
		_add_sign(root, "नर्मदा घाटी • NARMADA", Vector3(-side * 10.0, 2.0, 42.0))
	elif region_name == "MALWA PLATEAU":
		_add_sign(root, "मालवा पठार • MALWA", Vector3(-side * 10.0, 2.0, 42.0))

func _zone_for(index: int) -> String:
	var cycle := posmod(index, 18)
	if cycle >= 4 and cycle <= 6:
		return "village"
	if cycle >= 11 and cycle <= 13:
		return "city"
	if cycle == 8 or cycle == 9 or cycle == 16:
		return "farmland"
	return "rural"

func _add_road(root: Node3D, index: int) -> void:
	var surface: Dictionary = _surface_for(index)
	var road_width := get_road_width_for(index)
	if posmod(index, 18) == 10:
		var ford_road_material := _road_surface_material(surface["color"])
		road_materials.append(ford_road_material)
		_add_box(root, "River ford north approach carriageway", Vector3(0.0, -0.20, -42.0), Vector3(road_width, 0.30, 36.0), ford_road_material, true)
		_add_box(root, "River ford south approach carriageway", Vector3(0.0, -0.20, 42.0), Vector3(road_width, 0.30, 36.0), ford_road_material, true)
	elif str(surface["name"]) == "Rough asphalt":
		_add_rough_road_with_potholes(root, surface, index, road_width)
	else:
		var road_material := _road_surface_material(surface["color"])
		road_materials.append(road_material)
		_add_box(root, "Continuous %s carriageway" % surface["name"], Vector3(0, -0.20, 0), Vector3(road_width, 0.30, SEGMENT_LENGTH + 0.08), road_material, true)
	_add_surface_sensor(root, surface, road_width)
	_add_surface_detail(root, surface, index)
	if posmod(index, 9) == 4 or posmod(index, 13) == 7:
		_add_speed_breaker(root, index)
	var shoulder_x := road_width * 0.5 + 1.1
	_add_box(root, "Left shoulder", Vector3(-shoulder_x, -0.30, 0), Vector3(2.2, 0.18, SEGMENT_LENGTH), _material(Color(0.34, 0.32, 0.25)), true)
	_add_box(root, "Right shoulder", Vector3(shoulder_x, -0.30, 0), Vector3(2.2, 0.18, SEGMENT_LENGTH), _material(Color(0.34, 0.32, 0.25)), true)
	for side in [-1.0, 1.0]:
		_add_box(root, "Road edge line", Vector3(side * (road_width * 0.5 - 0.35), -0.035, 0), Vector3(0.13, 0.035, SEGMENT_LENGTH), _material(Color(0.92, 0.88, 0.72)))

func _add_roadside_safety_details(root: Node3D, index: int) -> void:
	var grade := get_segment_grade_degrees(index)
	if absf(grade.x) < 5.0 and absf(grade.y) < 4.0:
		return
	var road_width := get_road_width_for(index)
	var rail_material := _material(Color(0.68, 0.70, 0.67))
	var reflector_material := _material(Color(0.92, 0.78, 0.28))
	for side_index in range(2):
		var side := -1.0 if side_index == 0 else 1.0
		var rail_x: float = side * (road_width * 0.5 + 1.45)
		_add_box(root, "Ghat roadside guardrail %d" % side_index, Vector3(rail_x, 0.72, 0.0), Vector3(0.16, 0.18, 82.0), rail_material)
		for post_index in range(9):
			var z := -48.0 + float(post_index) * 12.0
			_add_box(root, "Ghat guardrail support %d %d" % [side_index, post_index], Vector3(rail_x, 0.38, z), Vector3(0.12, 0.72, 0.16), rail_material)
			var reflector := _add_box(root, "Ghat road reflector %d %d" % [side_index, post_index], Vector3(rail_x - side * 0.10, 0.88, z), Vector3(0.06, 0.16, 0.22), reflector_material)
			reflector.add_to_group("night_lights")
			reflector.visible = night_mode

static func get_road_width_for(index: int) -> float:
	var cycle := posmod(index, 18)
	if cycle == 4 or cycle == 5 or cycle == 6:
		return 6.5
	if cycle == 7 or cycle == 8 or cycle == 9:
		return 5.5
	if cycle == 10:
		return 9.0
	if cycle == 11 or cycle == 12 or cycle == 13:
		return 16.0
	if cycle == 2 or cycle == 17:
		return 22.5
	if cycle == 15:
		return 8.5
	return 12.0

static func get_segment_grade_degrees(index: int) -> Vector2:
	var cycle := posmod(index, 18)
	if cycle == 0:
		return Vector2(7.0, 0.0)
	if cycle == 1:
		return Vector2(9.0, 0.0)
	if cycle == 3:
		return Vector2(-6.0, 0.0)
	if cycle == 6:
		return Vector2(3.0, 4.0)
	if cycle == 7:
		return Vector2(1.5, -5.0)
	if cycle == 8:
		return Vector2(0.0, 6.0)
	if cycle == 9:
		return Vector2(0.0, -6.0)
	if cycle == 14:
		return Vector2(8.0, 0.0)
	if cycle == 16:
		return Vector2(-7.0, 3.0)
	return Vector2.ZERO

static func is_grade_aligned_road_node(node_name: String) -> bool:
	var road_prefixes := [
		"Continuous ", "Rough road slab", "River ford north approach",
		"River ford south approach", "Left shoulder", "Right shoulder",
		"Road edge line", "Broken centre line", "Broken lane divider",
		"Double centre divider", "Six-lane highway", "Asphalt repair patch",
		"Rough road repair strip", "Road aggregate", "Mud tyre rut",
		"Mud puddle", "Shallow flood water", "Raised speed breaker",
		"Speed breaker reflective stripe", "Bridge ", "Tunnel "
	]
	for prefix in road_prefixes:
		if node_name.begins_with(prefix):
			return true
	return false

static func apply_grade_transform(position: Vector3, basis: Basis, grade_degrees: Vector2) -> Transform3D:
	var grade_basis := Basis.from_euler(Vector3(deg_to_rad(grade_degrees.x), 0.0, deg_to_rad(grade_degrees.y)))
	return Transform3D(grade_basis * basis, grade_basis * position)

func _apply_segment_grade(root: Node3D, index: int, road_width: float) -> void:
	var grade := get_segment_grade_degrees(index)
	if grade == Vector2.ZERO:
		return
	for child in root.get_children():
		if not (child is Node3D):
			continue
		var road_node := child as Node3D
		if not is_grade_aligned_road_node(road_node.name):
			continue
		road_node.transform = apply_grade_transform(road_node.position, road_node.basis, grade)
	var sensor := root.get_node_or_null("RoadSurfaceSensor") as Area3D
	if sensor != null:
		sensor.transform = apply_grade_transform(sensor.position, sensor.basis, grade)
	if absf(grade.x) >= 6.0 and str(_surface_for(index)["name"]) in ["Stone road", "Loose gravel", "Kachha dirt"]:
		for side in [-1.0, 1.0]:
			for marker_index in range(5):
				var z := -48.0 + float(marker_index) * 24.0
				var rock := _add_box(root, "Steep rocky ghat boulder", Vector3(side * (road_width * 0.5 + 1.0), 0.20, z), Vector3(0.7, 0.45, 1.0), _material(Color(0.30, 0.29, 0.26)), true)
				rock.rotation.y = float(marker_index) * 0.31

func _add_field_track(root: Node3D, side: float) -> void:
	var track := _add_box(root, "Temporary farm access track", Vector3(side * 25.0, -0.27, 0.0), Vector3(6.0, 0.20, SEGMENT_LENGTH), _material(Color(0.34, 0.25, 0.15)), true)
	track.rotation.y = deg_to_rad(side * 3.0)
	for rut_index in range(9):
		var z := -52.0 + float(rut_index) * 13.0
		for rut_side in [-1.0, 1.0]:
			_add_box(root, "Temporary farm track deep rut", Vector3(side * 25.0 + rut_side * 1.25, -0.12, z), Vector3(0.30, 0.12, 7.0), _material(Color(0.17, 0.13, 0.09)), true)
	var sensor := Area3D.new()
	sensor.name = "TemporaryFarmTrackSurfaceSensor"
	sensor.position = Vector3(side * 25.0, 0.55, 0.0)
	sensor.collision_layer = 0
	sensor.collision_mask = 1
	var shape_node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(6.5, 3.5, SEGMENT_LENGTH)
	shape_node.shape = shape
	sensor.add_child(shape_node)
	var contact_id := sensor.get_instance_id()
	sensor.body_entered.connect(_on_surface_body_entered.bind("Temporary farm dirt", 0.82, 0.48, contact_id))
	sensor.body_exited.connect(_on_surface_body_exited.bind(contact_id))
	root.add_child(sensor)

func _add_river_ford(root: Node3D, index: int) -> void:
	var width := get_road_width_for(index)
	_add_box(root, "River ford submerged stone bed", Vector3(0.0, -0.48, 0.0), Vector3(width + 1.0, 0.18, 34.0), _material(Color(0.31, 0.32, 0.29)), true)
	var water := _add_box(root, "Shallow river crossing water", Vector3(0.0, -0.22, 0.0), Vector3(width + 8.0, 0.025, 46.0), _material(Color(0.10, 0.29, 0.36, 0.62)))
	water.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_add_box(root, "River ford approach ramp north", Vector3(0.0, -0.25, -24.0), Vector3(width, 0.35, 14.0), _material(Color(0.36, 0.32, 0.25)), true)
	_add_box(root, "River ford approach ramp south", Vector3(0.0, -0.25, 24.0), Vector3(width, 0.35, 14.0), _material(Color(0.36, 0.32, 0.25)), true)
	var sensor := Area3D.new()
	sensor.name = "RiverFordWaterSurfaceSensor"
	var sensor_height := get_water_sensor_height(0.28)
	sensor.position = Vector3(0.0, sensor_height * 0.5, 0.0)
	sensor.collision_layer = 0
	sensor.collision_mask = 1
	var shape_node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(width + 1.0, sensor_height, 38.0)
	shape_node.shape = shape
	sensor.add_child(shape_node)
	var contact_id := sensor.get_instance_id()
	sensor.body_entered.connect(_on_surface_body_entered.bind("River ford water", 0.72, 0.42, contact_id))
	sensor.body_exited.connect(_on_surface_body_exited.bind(contact_id))
	root.add_child(sensor)
	_add_sign(root, "नदी पार • पानी में धीरे चलें", Vector3(width * 0.5 + 4.0, 2.0, -31.0))

func _add_lane_markings(root: Node3D, index: int) -> void:
	var road_width := get_road_width_for(index)
	if road_width < 10.0:
		return
	if road_width >= 22.0:
		for lane_x in [-7.2, -3.6, 3.6, 7.2]:
			for z in range(-54, 60, 14):
				_add_box(root, "Six-lane highway divider", Vector3(lane_x, -0.035, float(z)), Vector3(0.12, 0.035, 5.0), _material(Color(0.92, 0.90, 0.78)))
		_add_box(root, "Six-lane highway central median", Vector3(-0.14, -0.035, 0.0), Vector3(0.12, 0.035, SEGMENT_LENGTH), _material(Color(0.94, 0.76, 0.30)))
		_add_box(root, "Six-lane highway central median", Vector3(0.14, -0.035, 0.0), Vector3(0.12, 0.035, SEGMENT_LENGTH), _material(Color(0.94, 0.76, 0.30)))
	elif road_width >= 14.0:
		_add_box(root, "Double centre divider", Vector3(-0.12, -0.035, 0.0), Vector3(0.10, 0.035, SEGMENT_LENGTH), _material(Color(0.94, 0.76, 0.30)))
		_add_box(root, "Double centre divider", Vector3(0.12, -0.035, 0.0), Vector3(0.10, 0.035, SEGMENT_LENGTH), _material(Color(0.94, 0.76, 0.30)))
		for z in range(-54, 60, 14):
			for lane_x in [-3.8, 3.8]:
				_add_box(root, "Broken lane divider", Vector3(lane_x, -0.035, float(z)), Vector3(0.12, 0.035, 5.0), _material(Color(0.90, 0.89, 0.80)))
	else:
		for z in range(-54, 60, 14):
			_add_box(root, "Broken centre line", Vector3(0, -0.035, float(z)), Vector3(0.14, 0.035, 5.5), _material(Color(0.92, 0.90, 0.78)))

func _add_side_road(root: Node3D, side: float, kind: String, rng: RandomNumberGenerator) -> void:
	var material_color := Color(0.48, 0.43, 0.32)
	if kind == "gravel":
		material_color = Color(0.47, 0.44, 0.38)
	elif kind == "stone":
		material_color = Color(0.39, 0.40, 0.39)
	_add_box(root, "Shortcut road connection", Vector3(side * 9.0, -0.27, 4.0), Vector3(12.0, 0.22, 7.0), _material(material_color), true)
	var road := _add_box(root, "Village %s road" % kind, Vector3(side * 19.0, -0.27, 0.0), Vector3(7.0, 0.22, SEGMENT_LENGTH), _material(material_color), true)
	road.rotation_degrees.y = 0.0
	_add_shortcut_surface_sensor(root, side, kind)
	for i in range(18):
		var x := side * rng.randf_range(8.0, 31.0)
		var z := rng.randf_range(-55.0, 55.0)
		var pebble := _add_box(root, "Road aggregate", Vector3(x, -0.13, z), Vector3(rng.randf_range(0.12, 0.35), 0.05, rng.randf_range(0.15, 0.42)), _material(Color(0.58, 0.54, 0.46)))
		pebble.rotation_degrees.y = rng.randf_range(0.0, 180.0)
	if kind == "dirt":
		for i in range(5):
			_add_box(root, "Wheel rut", Vector3(side * 18.0, -0.145, -45.0 + float(i) * 21.0), Vector3(0.18, 0.025, 12.0), _material(Color(0.28, 0.23, 0.16)))
		for i in range(6):
			_add_box(root, "Deep shortcut rut", Vector3(side * 18.0, -0.12, -38.0 + float(i) * 15.0), Vector3(0.22, 0.08, 4.0), _material(Color(0.20, 0.16, 0.11)), true)
		for i in range(5):
			var puddle := _add_box(root, "Shortcut muddy puddle", Vector3(side * 19.0, -0.145, -45.0 + float(i) * 21.0), Vector3(2.0, 0.018, 3.8), _material(Color(0.10, 0.22, 0.25, 0.72)))
			puddle.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA


func _add_shortcut_surface_sensor(root: Node3D, side: float, kind: String) -> void:
	var area := Area3D.new()
	area.name = "ShortcutSurfaceSensor"
	area.position = Vector3(side * 19.0, 0.5, 0.0)
	area.collision_layer = 0
	area.collision_mask = 1
	var shape_node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(8.0, 4.0, SEGMENT_LENGTH)
	shape_node.shape = shape
	area.add_child(shape_node)
	var friction := 1.2 if kind == "dirt" else 1.45 if kind == "gravel" else 1.65
	var suspension := 0.66 if kind == "dirt" else 0.72 if kind == "gravel" else 0.78
	var surface_name := "Kachha " + kind
	var contact_id := area.get_instance_id()
	area.body_entered.connect(_on_surface_body_entered.bind(surface_name, friction, suspension, contact_id))
	area.body_exited.connect(_on_surface_body_exited.bind(contact_id))
	root.add_child(area)

func _add_village(root: Node3D, rng: RandomNumberGenerator, index: int) -> void:
	_add_sign(root, "गाँव / VILLAGE", Vector3(10.0, 2.4, -48.0))
	_add_street_lights(root, rng, 3)
	_add_farmer_group(root, rng, Vector3(37.0, 0.0, 12.0))
	for side in [-1.0, 1.0]:
		for i in range(5):
			var x: float = side * rng.randf_range(17.0, 35.0)
			var z := -43.0 + float(i) * 21.0 + rng.randf_range(-5.0, 5.0)
			_add_house(root, Vector3(x, 0.0, z), rng, i)
		var extra_house_index: int = 10 + posmod(index + int(side), 3)
		_add_house(root, Vector3(float(side) * 43.0, 0.0, -31.0 + float(extra_house_index) * 15.0), rng, extra_house_index)
		for i in range(5):
			_add_tree(root, Vector3(side * rng.randf_range(13.0, 42.0), 0.0, rng.randf_range(-55.0, 55.0)), rng)
	_add_box(root, "Village bus stop platform", Vector3(-10.0, -0.12, 28.0), Vector3(4.0, 0.25, 9.0), _material(Color(0.48, 0.44, 0.34)))
	_add_sign(root, "BUS STOP", Vector3(-10.0, 2.0, 23.0))
	_add_parked_car(root, Vector3(22.0, 0.0, 34.0), rng, Color(0.68, 0.22, 0.12))
	_add_parked_car(root, Vector3(-25.0, 0.0, -18.0), rng, Color(0.16, 0.34, 0.58))
	_add_village_road_network(root, index)
	_add_village_public_details(root, index)

func _add_village_public_details(root: Node3D, index: int) -> void:
	var side := -1.0 if posmod(index, 2) == 0 else 1.0
	for pump_index in range(2):
		var z := 8.0 + float(pump_index) * 24.0
		var x := side * (15.0 + float(pump_index) * 4.0)
		_add_box(root, "Village hand pump plinth %d" % pump_index, Vector3(x, 0.16, z), Vector3(1.25, 0.32, 1.15), _material(Color(0.47, 0.43, 0.34)))
		_add_cylinder(root, "Village hand pump column %d" % pump_index, Vector3(x, 1.0, z), 0.09, 1.65, _material(Color(0.22, 0.28, 0.29)))
		_add_box(root, "Village hand pump handle %d" % pump_index, Vector3(x - side * 0.28, 1.72, z), Vector3(0.72, 0.09, 0.12), _material(Color(0.25, 0.29, 0.30)))
		_add_cylinder(root, "Village hand pump spout %d" % pump_index, Vector3(x + side * 0.22, 1.30, z - 0.18), 0.055, 0.48, _material(Color(0.27, 0.32, 0.33)))
		_add_box(root, "Village water trough %d" % pump_index, Vector3(x + side * 1.15, 0.30, z + 0.45), Vector3(1.8, 0.48, 1.0), _material(Color(0.40, 0.43, 0.41)))
	_add_box(root, "Village bus stop bench seat", Vector3(-10.0, 0.72, 28.0), Vector3(2.8, 0.14, 0.62), _material(Color(0.35, 0.23, 0.14)))
	for leg_x in [-1.1, 1.1]:
		_add_box(root, "Village bus stop bench leg", Vector3(-10.0 + leg_x, 0.36, 28.0), Vector3(0.12, 0.72, 0.12), _material(Color(0.20, 0.21, 0.21)))
	_add_box(root, "Village roadside drain", Vector3(side * 11.0, -0.12, 0.0), Vector3(0.42, 0.20, 76.0), _material(Color(0.24, 0.26, 0.25)))
	for cover_index in range(6):
		_add_box(root, "Village drain cover %d" % cover_index, Vector3(side * 11.0, 0.02, -32.0 + float(cover_index) * 12.0), Vector3(0.55, 0.08, 1.2), _material(Color(0.48, 0.47, 0.42)))

func _add_village_road_network(root: Node3D, index: int) -> void:
	# Long village bypass loop: two main connectors joined by a winding rural lane.
	var side := -1.0 if posmod(index, 2) == 0 else 1.0
	var a := Vector3(side * 6.0, -0.20, 43.0)
	var b := Vector3(side * 15.0, -0.20, 34.0)
	var c := Vector3(side * 31.0, -0.20, 24.0)
	var d := Vector3(side * 35.0, -0.20, -8.0)
	var e := Vector3(side * 25.0, -0.20, -34.0)
	var f := Vector3(side * 7.0, -0.20, -43.0)
	for pair in [[a,b],[b,c],[c,d],[d,e],[e,f]]:
		_add_village_road_link(root, pair[0], pair[1], 5.4, "gravel", "Village long loop road")
	# Short narrow residential alleys branch from the loop to house clusters.
	var alley_sets := [
		[Vector3(side * 15.0, -0.20, 34.0), Vector3(side * 21.0, -0.20, 16.0), Vector3(side * 17.0, -0.20, 1.0)],
		[Vector3(side * 31.0, -0.20, 18.0), Vector3(side * 20.0, -0.20, 5.0), Vector3(side * 18.0, -0.20, -12.0)],
		[Vector3(side * 35.0, -0.20, -8.0), Vector3(side * 25.0, -0.20, -20.0), Vector3(side * 15.0, -0.20, -29.0)]
	]
	for alley in alley_sets:
		for i in range(alley.size() - 1):
			_add_village_road_link(root, alley[i], alley[i + 1], 3.2, "dirt", "Narrow village alley")
	# Small connecting lanes make alternate short cuts between parallel alleys.
	_add_village_road_link(root, Vector3(side * 21.0, -0.20, 16.0), Vector3(side * 25.0, -0.20, -20.0), 2.8, "stone", "Village short connector")
	_add_sign(root, "लंबा गाँव मार्ग / LONG VILLAGE LOOP", Vector3(side * 9.0, 2.0, 42.0))
	_add_sign(root, "छोटी गली / NARROW LANE", Vector3(side * 18.0, 1.8, 10.0))

static func calculate_road_curve_point(start: Vector3, control: Vector3, finish: Vector3, progress: float) -> Vector3:
	var t := clampf(progress, 0.0, 1.0)
	var inverse := 1.0 - t
	return start * inverse * inverse + control * (2.0 * inverse * t) + finish * t * t

func _add_village_road_link(root: Node3D, start: Vector3, finish: Vector3, width: float, surface_kind: String, road_label: String) -> void:
	var delta := finish - start
	var length := Vector2(delta.x, delta.z).length()
	if length < 0.5:
		return
	var road_color := Color(0.44, 0.40, 0.31)
	var friction := 1.35
	var suspension := 0.70
	if surface_kind == "dirt":
		road_color = Color(0.36, 0.27, 0.17)
		friction = 1.20
		suspension = 0.66
	elif surface_kind == "stone":
		road_color = Color(0.34, 0.34, 0.31)
		friction = 1.45
		suspension = 0.72
	# A shallow quadratic bend gives rural links a non-grid layout while
	# keeping both ends exactly connected to their neighbouring road links.
	var direction := Vector3(delta.x, 0.0, delta.z).normalized()
	var perpendicular := Vector3(-direction.z, 0.0, direction.x)
	var bend_sign := -1.0 if posmod(abs(hash("%s-%.1f-%.1f" % [road_label, start.x, start.z])), 2) == 0 else 1.0
	var bend_amount := minf(3.5, maxf(1.0, length * 0.10)) * bend_sign
	var control := (start + finish) * 0.5 + perpendicular * bend_amount
	var subdivisions := clampi(int(ceil(length / 5.0)), 4, 10)
	for segment in range(subdivisions):
		var t0 := float(segment) / float(subdivisions)
		var t1 := float(segment + 1) / float(subdivisions)
		var point_a := calculate_road_curve_point(start, control, finish, t0)
		var point_b := calculate_road_curve_point(start, control, finish, t1)
		var segment_delta := point_b - point_a
		var segment_length := Vector2(segment_delta.x, segment_delta.z).length()
		if segment_length < 0.1:
			continue
		var centre := (point_a + point_b) * 0.5
		var yaw := atan2(segment_delta.x, segment_delta.z)
		var road := _add_box(root, "%s section %02d" % [road_label, segment], centre + Vector3(0.0, -0.01, 0.0), Vector3(width, 0.22, segment_length + 0.16), _material(road_color), true)
		road.rotation.y = yaw
		var sensor := Area3D.new()
		sensor.name = "VillageLaneSurfaceSensor_%02d" % segment
		sensor.position = centre + Vector3(0.0, 1.1, 0.0)
		sensor.rotation.y = yaw
		sensor.collision_layer = 0
		sensor.collision_mask = 1
		var shape_node := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(width + 0.4, 3.0, segment_length + 0.4)
		shape_node.shape = shape
		sensor.add_child(shape_node)
		var contact_id := sensor.get_instance_id()
		sensor.body_entered.connect(_on_surface_body_entered.bind("Kachha " + surface_kind, friction, suspension, contact_id))
		sensor.body_exited.connect(_on_surface_body_exited.bind(contact_id))
		root.add_child(sensor)

func _add_city(root: Node3D, rng: RandomNumberGenerator, index: int) -> void:
	_add_sign(root, "शहर में आपका स्वागत है / CITY", Vector3(0, 3.0, -51.0))
	_add_street_lights(root, rng, 6)
	for side in [-1.0, 1.0]:
		for i in range(4):
			var x: float = side * (18.0 + float(i % 2) * 12.0)
			var z := -40.0 + float(i) * 25.0
			var h := rng.randf_range(8.0, 19.0)
			var building := _add_box(root, "City building", Vector3(x, h * 0.5 - 0.35, z), Vector3(rng.randf_range(8.0, 12.0), h, rng.randf_range(10.0, 16.0)), _material(Color(0.48 + rng.randf() * 0.12, 0.43, 0.34 + rng.randf() * 0.12)))
			building.rotation_degrees.y = rng.randf_range(-4.0, 4.0)
			_add_box(root, "Shopfront", Vector3(x - side * 0.1, 1.0, z - 7.0), Vector3(5.0, 1.8, 0.18), _material(Color(0.20, 0.35, 0.46)))
			# Repeated inset windows and floor bands add depth to the skyline silhouettes.
			for floor_index in range(maxi(1, int(h / 3.2) - 1)):
				var window_y := 2.6 + float(floor_index) * 3.0
				for window_side in [-1.0, 1.0]:
					_add_box(root, "City recessed window", Vector3(x + window_side * 2.15, window_y, z - 7.12), Vector3(1.15, 1.35, 0.10), _material(Color(0.08, 0.17, 0.22)))
					_add_box(root, "City window sill", Vector3(x + window_side * 2.15, window_y - 0.72, z - 7.20), Vector3(1.35, 0.12, 0.16), _material(Color(0.64, 0.61, 0.53)))
				_add_box(root, "City floor band", Vector3(x, window_y + 1.0, z - 7.10), Vector3(7.8, 0.10, 0.12), _material(Color(0.35, 0.34, 0.31)))
		for i in range(3):
			_add_tree(root, Vector3(side * rng.randf_range(13.0, 17.0), 0.0, rng.randf_range(-50.0, 50.0)), rng)
	_add_box(root, "City footpath left", Vector3(-8.2, -0.13, 0), Vector3(2.0, 0.24, SEGMENT_LENGTH), _material(Color(0.52, 0.50, 0.45)))
	_add_box(root, "City footpath right", Vector3(8.2, -0.13, 0), Vector3(2.0, 0.24, SEGMENT_LENGTH), _material(Color(0.52, 0.50, 0.45)))
	_add_parked_car(root, Vector3(-12.0, 0.0, 38.0), rng, Color(0.12, 0.38, 0.62))
	_add_parked_car(root, Vector3(13.0, 0.0, 8.0), rng, Color(0.62, 0.58, 0.18))
	_add_parked_car(root, Vector3(-12.0, 0.0, -35.0), rng, Color(0.55, 0.18, 0.16))
	_add_fuel_station(root, Vector3(16.0, 0.0, -12.0))
	_add_service_garage(root, Vector3(-39.0, 0.0, 17.0))
	_add_weighbridge(root, Vector3(0.0, 0.0, 35.0))
	_add_city_roadside_details(root, rng, index)
	if posmod(index, 4) == 0:
		_add_toll_plaza(root, Vector3(0.0, 0.0, -31.0))

func _add_city_roadside_details(root: Node3D, rng: RandomNumberGenerator, index: int) -> void:
	# Give repeated props deterministic unique names so scene-tree queries and
	# diagnostics can reliably find every generated roadside object.
	var curb_index := 0
	var bollard_index := 0
	var planter_index_global := 0
	for side in [-1.0, 1.0]:
		for lamp_index in range(4):
			var z := -42.0 + float(lamp_index) * 27.0
			var x: float = float(side) * rng.randf_range(10.2, 12.0)
			_add_box(root, "City curb block %d" % curb_index, Vector3(x, 0.04, z), Vector3(0.32, 0.18, 3.8), _material(Color(0.66, 0.64, 0.57)))
			curb_index += 1
			if posmod(index + lamp_index + int(side), 3) == 0:
				_add_cylinder(root, "City roadside bollard %d" % bollard_index, Vector3(x - side * 0.35, 0.62, z), 0.10, 1.15, _material(Color(0.82, 0.78, 0.62)))
				bollard_index += 1
		for local_planter_index in range(3):
			var planter_z := -30.0 + float(local_planter_index) * 30.0
			var planter_x: float = float(side) * rng.randf_range(13.0, 16.0)
			_add_box(root, "City tree planter %d" % planter_index_global, Vector3(planter_x, 0.18, planter_z), Vector3(2.0, 0.36, 2.2), _material(Color(0.39, 0.36, 0.29)))
			planter_index_global += 1
			_add_tree(root, Vector3(planter_x, 0.36, planter_z), rng)

func _add_weighbridge(root: Node3D, position: Vector3) -> void:
	_add_box(root, "Weighbridge scale", position + Vector3(0.0, -0.12, 0.0), Vector3(11.0, 0.20, 7.0), _material(Color(0.24, 0.27, 0.29)), true)
	_add_box(root, "Weighbridge approach plate", position + Vector3(0.0, -0.20, 4.2), Vector3(11.0, 0.12, 1.6), _material(Color(0.36, 0.37, 0.35)), true)
	_add_sign(root, "WEIGHBRIDGE • वाहन वजन", position + Vector3(-7.2, 2.2, -1.0))
	_add_box(root, "Weighbridge display post", position + Vector3(-6.5, 1.1, -3.0), Vector3(0.30, 2.2, 0.30), _material(Color(0.20, 0.22, 0.23)), true)
	var trigger := Area3D.new()
	trigger.name = "WeighbridgeTrigger"
	trigger.position = position + Vector3(0.0, 1.0, 0.0)
	trigger.collision_layer = 0
	trigger.collision_mask = 1
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(11.0, 2.0, 6.0)
	shape.shape = box
	trigger.add_child(shape)
	trigger.body_entered.connect(_on_weighbridge_body_entered.bind(trigger))
	root.add_child(trigger)

func _on_weighbridge_body_entered(body: Node3D, gate: Area3D) -> void:
	if not body.is_in_group("player_truck") or bool(gate.get_meta("checked", false)):
		return
	gate.set_meta("checked", true)
	weighbridge_reached.emit(gate)

func _add_toll_plaza(root: Node3D, position: Vector3) -> void:
	# Open, two-lane toll canopy with side booths and a trigger over the carriageway.
	_add_box(root, "Toll canopy", position + Vector3(0.0, 4.2, 0.0), Vector3(15.0, 0.38, 5.2), _material(Color(0.78, 0.72, 0.48)), true)
	_add_box(root, "Toll fascia", position + Vector3(0.0, 4.75, -2.35), Vector3(14.6, 0.85, 0.24), _material(Color(0.08, 0.24, 0.17)))
	_add_sign(root, "TOLL PLAZA • टोल", position + Vector3(0.0, 2.7, -2.52))
	for side in [-1.0, 1.0]:
		_add_box(root, "Toll support", position + Vector3(side * 6.8, 2.0, 0.0), Vector3(0.35, 4.0, 0.35), _material(Color(0.72, 0.70, 0.62)), true)
		_add_box(root, "Toll booth", position + Vector3(side * 7.7, 1.35, 0.0), Vector3(1.7, 2.7, 3.0), _material(Color(0.68, 0.70, 0.64)), true)
		_add_box(root, "Toll booth window", position + Vector3(side * 7.7, 1.65, -1.54), Vector3(1.15, 0.72, 0.06), _material(Color(0.08, 0.18, 0.22)))
		_add_sign(root, "₹150", position + Vector3(side * 7.7, 0.9, -1.8))
	var trigger := Area3D.new()
	trigger.name = "TollGateTrigger"
	trigger.position = position + Vector3(0.0, 1.1, 0.0)
	trigger.collision_layer = 0
	trigger.collision_mask = 1
	var trigger_shape := CollisionShape3D.new()
	var trigger_box := BoxShape3D.new()
	trigger_box.size = Vector3(12.0, 2.2, 2.4)
	trigger_shape.shape = trigger_box
	trigger.add_child(trigger_shape)
	trigger.body_entered.connect(_on_toll_gate_body_entered.bind(trigger))
	root.add_child(trigger)

func _on_toll_gate_body_entered(body: Node3D, gate: Area3D) -> void:
	if not body.is_in_group("player_truck") or bool(gate.get_meta("paid", false)):
		return
	toll_gate_reached.emit(gate)

func _add_service_garage(root: Node3D, position: Vector3) -> void:
	_add_box(root, "Workshop building", position + Vector3(0.0, 2.2, 0.0), Vector3(13.0, 4.4, 10.0), _material(Color(0.58, 0.59, 0.56)), true)
	_add_box(root, "Workshop roller shutter", position + Vector3(0.0, 1.55, -5.08), Vector3(5.2, 3.1, 0.12), _material(Color(0.16, 0.20, 0.23)))
	_add_box(root, "Workshop canopy", position + Vector3(0.0, 4.65, -4.0), Vector3(15.0, 0.32, 4.0), _material(Color(0.82, 0.16, 0.08)))
	_add_sign(root, "TRUCK SERVICE • मरम्मत", position + Vector3(0.0, 5.25, -5.2))
	_add_box(root, "Workshop forecourt", position + Vector3(0.0, -0.20, -10.0), Vector3(19.0, 0.22, 12.0), _material(Color(0.28, 0.29, 0.28)), true)
	var service := Node3D.new()
	service.name = "TruckWorkshopService"
	service.position = position + Vector3(0.0, 0.0, -10.0)
	service.add_to_group("truck_workshop")
	root.add_child(service)

func _add_farmland(root: Node3D, rng: RandomNumberGenerator, index: int) -> void:
	for side in [-1.0, 1.0]:
		for row in range(7):
			var x: float = side * (15.0 + float(row) * 4.0)
			var crop_color := Color(0.24 + rng.randf() * 0.12, 0.34 + rng.randf() * 0.12, 0.12)
			_add_box(root, "Farm crop strip", Vector3(x, -0.29, 0), Vector3(1.8, 0.10, SEGMENT_LENGTH), _material(crop_color))
			for crop_index in range(7):
				var crop_z := -52.0 + float(crop_index) * 9.0 + rng.randf_range(-2.0, 2.0)
				_add_crop_patch(root, Vector3(x, -0.20, crop_z), rng, crop_color)
		_add_house(root, Vector3(side * 39.0, 0, rng.randf_range(-40.0, 40.0)), rng, 2)
		_add_tree(root, Vector3(side * 14.0, 0, rng.randf_range(-50.0, 50.0)), rng)
	_add_farmer_group(root, rng, Vector3(31.0, 0.0, -18.0))

func _add_rural_roadsides(root: Node3D, rng: RandomNumberGenerator, index: int) -> void:
	for side in [-1.0, 1.0]:
		for i in range(7):
			var x: float = side * rng.randf_range(14.0, 43.0)
			var z := rng.randf_range(-57.0, 57.0)
			if rng.randf() > 0.35:
				_add_tree(root, Vector3(x, 0, z), rng)
			else:
				_add_shrub(root, Vector3(x, 0, z), rng)
	if posmod(index, 2) == 0:
		_add_village_power_line(root, index)
	if index % 5 == 0:
		_add_sign(root, "ढाबा 2 km  |  DHABA", Vector3(-9.0, 2.2, -45.0))
		_add_dhaba(root, Vector3(-24.0, 0.0, 15.0), rng)

func _add_wire_span(root: Node3D, wire_name: String, start: Vector3, finish: Vector3, material: Material) -> void:
	var direction := finish - start
	var wire := MeshInstance3D.new()
	wire.name = wire_name
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.018
	mesh.bottom_radius = 0.018
	mesh.height = direction.length()
	mesh.radial_segments = 6
	wire.mesh = mesh
	wire.position = (start + finish) * 0.5
	wire.quaternion = Quaternion(Vector3.UP, direction.normalized())
	wire.material_override = material
	wire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(wire)

func _add_village_power_line(root: Node3D, index: int) -> void:
	var side := -1.0 if posmod(index, 4) == 0 else 1.0
	var pole_x := side * 18.0
	var pole_a := Vector3(pole_x, 0.0, -52.0)
	var pole_b := Vector3(pole_x, 0.0, 52.0)
	var concrete := _material(Color(0.48, 0.47, 0.42))
	var insulator := _material(Color(0.16, 0.20, 0.22), 0.18, 0.72)
	var pole_index := 0
	for pole_position in [pole_a, pole_b]:
		var pole_suffix := "A" if pole_index == 0 else "B"
		_add_cylinder(root, "Rural concrete electric pole %s" % pole_suffix, pole_position + Vector3(0.0, 4.8, 0.0), 0.17, 9.6, concrete)
		_add_box(root, "Power pole cross arm %s" % pole_suffix, pole_position + Vector3(0.0, 8.55, 0.0), Vector3(2.25, 0.13, 0.16), concrete)
		for wire_index in range(3):
			var wire_x := float(wire_index - 1) * 0.78
			_add_cylinder(root, "Power line ceramic insulator %s %d" % [pole_suffix, wire_index + 1], pole_position + Vector3(wire_x, 8.72, 0.0), 0.095, 0.22, insulator)
		pole_index += 1
	for wire_index in range(3):
		var wire_x := float(wire_index - 1) * 0.78
		var start := pole_a + Vector3(wire_x, 8.80, 0.0)
		var finish := pole_b + Vector3(wire_x, 8.80, 0.0)
		var sag := start.lerp(finish, 0.5) + Vector3(0.0, -0.62, 0.0)
		var conductor := wire_index + 1
		_add_wire_span(root, "Overhead rural power wire A%d" % conductor, start, sag, _material(Color(0.12, 0.13, 0.14), 0.55, 0.55))
		_add_wire_span(root, "Overhead rural power wire B%d" % conductor, sag, finish, _material(Color(0.12, 0.13, 0.14), 0.55, 0.55))
	if posmod(index, 6) == 0:
		_add_box(root, "Distribution transformer tank", pole_a + Vector3(side * -0.82, 7.25, 0.0), Vector3(1.05, 0.85, 1.0), _material(Color(0.22, 0.27, 0.29), 0.35, 0.62))
		_add_cylinder(root, "Transformer HV bushing", pole_a + Vector3(side * -0.82, 7.90, -0.30), 0.09, 0.38, insulator)

func _add_fuel_station(root: Node3D, position: Vector3) -> void:
	_add_box(root, "Fuel station shop", position + Vector3(0, 1.8, 0), Vector3(9.0, 3.6, 6.0), _material(Color(0.78, 0.76, 0.67)), true)
	_add_box(root, "Fuel station canopy", position + Vector3(0, 4.0, 4.0), Vector3(13.0, 0.35, 8.0), _material(Color(0.78, 0.12, 0.08)))
	_add_sign(root, "PETROL • DIESEL", position + Vector3(0, 4.6, 4.0))
	for pump_index in range(2):
		var pump_x := -2.2 + float(pump_index) * 4.4
		_add_box(root, "Diesel dispenser", position + Vector3(pump_x, 1.0, 5.0), Vector3(0.75, 1.9, 0.7), _material(Color(0.12, 0.16, 0.18)), true)
		_add_box(root, "Fuel dispenser display", position + Vector3(pump_x, 1.45, 4.62), Vector3(0.42, 0.32, 0.04), _material(Color(0.12, 0.65, 0.50)))
		_add_cylinder(root, "Fuel hose reel", position + Vector3(pump_x + 0.42, 1.2, 5.0), 0.12, 0.10, _material(Color(0.035, 0.035, 0.035)))
	var service := Node3D.new()
	service.name = "FuelStationService"
	service.position = position + Vector3(0.0, 0.0, 8.0)
	service.add_to_group("fuel_station")
	root.add_child(service)

func _add_parked_car(root: Node3D, position: Vector3, rng: RandomNumberGenerator, paint: Color) -> void:
	var body_mat := _material(paint)
	var glass_mat := _material(Color(0.055, 0.13, 0.17))
	var trim_mat := _material(Color(0.10, 0.11, 0.12))
	var chrome_mat := _material(Color(0.55, 0.60, 0.62))
	_add_box(root, "Parked Indian car lower body", position + Vector3(0, 0.62, 0), Vector3(1.92, 0.62, 4.05), body_mat)
	_add_box(root, "Parked Indian car bonnet", position + Vector3(0, 0.91, -1.28), Vector3(1.88, 0.16, 1.35), body_mat)
	_add_box(root, "Parked Indian car boot", position + Vector3(0, 0.91, 1.42), Vector3(1.88, 0.16, 0.92), body_mat)
	_add_box(root, "Parked car cabin shell", position + Vector3(0, 1.25, 0.20), Vector3(1.58, 0.72, 2.08), body_mat)
	_add_box(root, "Parked car roof", position + Vector3(0, 1.64, 0.22), Vector3(1.48, 0.12, 1.92), body_mat)
	_add_box(root, "Car front windscreen", position + Vector3(0, 1.34, -0.79), Vector3(1.43, 0.50, 0.055), glass_mat)
	_add_box(root, "Car rear windscreen", position + Vector3(0, 1.34, 1.23), Vector3(1.40, 0.46, 0.055), glass_mat)
	for side in [-1.0, 1.0]:
		_add_box(root, "Car side glass front", position + Vector3(side * 0.80, 1.35, -0.36), Vector3(0.045, 0.42, 0.76), glass_mat)
		_add_box(root, "Car side glass rear", position + Vector3(side * 0.80, 1.35, 0.58), Vector3(0.045, 0.42, 0.68), glass_mat)
		_add_box(root, "Car window divider", position + Vector3(side * 0.83, 1.35, 0.12), Vector3(0.055, 0.52, 0.07), trim_mat)
		_add_box(root, "Car door sill", position + Vector3(side * 0.94, 0.65, 0.18), Vector3(0.06, 0.16, 1.65), chrome_mat)
		_add_box(root, "Car side mirror", position + Vector3(side * 0.98, 1.38, -0.73), Vector3(0.18, 0.16, 0.26), trim_mat)
	for x in [-0.92, 0.92]:
		for z in [-1.25, 1.25]:
			var wheel := _add_cylinder(root, "Parked car tyre", position + Vector3(x, 0.42, z), 0.34, 0.20, trim_mat)
			wheel.rotation_degrees.z = 90.0
			var hub := _add_cylinder(root, "Car alloy wheel hub", position + Vector3(x * 1.01, 0.42, z), 0.19, 0.215, chrome_mat)
			hub.rotation_degrees.z = 90.0
	_add_box(root, "Car front grille", position + Vector3(0, 0.76, -2.045), Vector3(0.72, 0.22, 0.055), trim_mat)
	_add_box(root, "Car front bumper", position + Vector3(0, 0.42, -2.08), Vector3(1.92, 0.16, 0.14), chrome_mat)
	_add_box(root, "Car rear bumper", position + Vector3(0, 0.42, 2.08), Vector3(1.92, 0.16, 0.14), chrome_mat)
	for side in [-1.0, 1.0]:
		_add_box(root, "Car headlamp", position + Vector3(side * 0.68, 0.80, -2.06), Vector3(0.36, 0.20, 0.06), _material(Color(0.92, 0.88, 0.68)))
		_add_box(root, "Car tail lamp", position + Vector3(side * 0.70, 0.78, 2.06), Vector3(0.28, 0.24, 0.06), _material(Color(0.72, 0.025, 0.015)))
		_add_box(root, "Car wheel arch trim", position + Vector3(side * 0.94, 0.77, -1.25), Vector3(0.055, 0.72, 0.88), trim_mat)
		_add_box(root, "Car wheel arch trim", position + Vector3(side * 0.94, 0.77, 1.25), Vector3(0.055, 0.72, 0.88), trim_mat)

func _add_house(root: Node3D, position: Vector3, rng: RandomNumberGenerator, variant: int) -> void:
	var is_large_house := variant >= 10
	var width := rng.randf_range(12.0, 16.0) if is_large_house else rng.randf_range(5.0, 8.0)
	var depth := rng.randf_range(11.0, 15.0) if is_large_house else rng.randf_range(5.0, 8.0)
	var height := rng.randf_range(6.0, 8.5) if is_large_house else rng.randf_range(3.0, 4.5)
	var wall_color := Color(0.72, 0.58, 0.40) if variant % 2 == 0 else Color(0.76, 0.70, 0.56)
	var wall_material := ShaderMaterial.new()
	wall_material.shader = BUILDING_SHADER
	wall_material.set_shader_parameter("base_color", wall_color)
	wall_material.set_shader_parameter("surface_roughness", 0.88)
	_add_box(root, "Village house walls", position + Vector3(0, height * 0.5, 0), Vector3(width, height, depth), wall_material, true)
	var roof_material := ShaderMaterial.new()
	roof_material.shader = BUILDING_SHADER
	roof_material.set_shader_parameter("base_color", Color(0.35, 0.25, 0.18))
	roof_material.set_shader_parameter("surface_roughness", 0.94)
	_add_box(root, "House flat roof", position + Vector3(0, height + 0.16, 0), Vector3(width + 0.4, 0.32, depth + 0.4), roof_material)
	_add_box(root, "House roof parapet front", position + Vector3(0.0, height + 0.42, -depth * 0.5), Vector3(width + 0.35, 0.20, 0.18), _material(Color(0.58, 0.48, 0.34)))
	_add_box(root, "House roof parapet rear", position + Vector3(0.0, height + 0.42, depth * 0.5), Vector3(width + 0.35, 0.20, 0.18), _material(Color(0.58, 0.48, 0.34)))
	_add_box(root, "House front plinth", position + Vector3(0.0, 0.18, -depth * 0.5 - 0.08), Vector3(width, 0.30, 0.18), _material(Color(0.42, 0.37, 0.29)))
	_add_box(root, "House door", position + Vector3(0, 1.0, -depth * 0.5 - 0.035), Vector3(0.95, 2.0, 0.08), _material(Color(0.22, 0.13, 0.08)))
	_add_box(root, "House door lintel", position + Vector3(0.0, 2.08, -depth * 0.5 - 0.08), Vector3(1.18, 0.14, 0.14), _material(Color(0.34, 0.23, 0.14)))
	# Exterior facade: window recesses, plaster trim, sill, rain shade and side vents.
	var facade_z := -depth * 0.5 - 0.075
	for side in [-1.0, 1.0]:
		var window_x: float = float(side) * width * 0.28
		_add_box(root, "House window outer frame", position + Vector3(window_x, 2.0, facade_z), Vector3(1.12, 1.02, 0.10), _material(Color(0.35, 0.31, 0.25)))
		_add_box(root, "House window sill", position + Vector3(window_x, 1.48, facade_z - 0.08), Vector3(1.28, 0.12, 0.24), _material(Color(0.60, 0.55, 0.45)))
		_add_box(root, "House window sunshade", position + Vector3(window_x, 2.56, facade_z - 0.10), Vector3(1.30, 0.10, 0.32), _material(Color(0.52, 0.18, 0.10)))
		_add_box(root, "House window grille vertical", position + Vector3(window_x, 2.0, facade_z - 0.09), Vector3(0.055, 0.82, 0.08), _material(Color(0.12, 0.13, 0.13)))
		_add_box(root, "House window grille horizontal", position + Vector3(window_x, 2.0, facade_z - 0.10), Vector3(0.88, 0.055, 0.08), _material(Color(0.12, 0.13, 0.13)))
	for side in [-1.0, 1.0]:
		_add_box(root, "House side corner plaster trim", position + Vector3(side * (width * 0.5 - 0.12), height * 0.5, 0.0), Vector3(0.16, height, depth + 0.08), _material(Color(0.62, 0.53, 0.40)))
	# Common rural rooftop details: water tank, pipe and small dish.
	var tank_mesh := CylinderMesh.new()
	tank_mesh.top_radius = 0.62
	tank_mesh.bottom_radius = 0.62
	tank_mesh.height = 0.95
	var tank := MeshInstance3D.new()
	tank.name = "Rooftop water tank"
	tank.mesh = tank_mesh
	tank.position = position + Vector3(width * 0.22, height + 0.82, depth * 0.18)
	tank.material_override = _material(Color(0.12, 0.28, 0.40))
	root.add_child(tank)
	_add_cylinder(root, "Water tank inlet pipe", position + Vector3(width * 0.22, height + 1.42, depth * 0.18), 0.055, 0.28, _material(Color(0.58, 0.60, 0.59)))
	_add_cylinder(root, "Roof dish mast", position + Vector3(-width * 0.25, height + 0.60, -depth * 0.18), 0.035, 1.1, _material(Color(0.28, 0.29, 0.30)))
	var dish := MeshInstance3D.new()
	dish.name = "Roof satellite dish"
	var dish_mesh := SphereMesh.new()
	dish_mesh.radius = 0.42
	dish_mesh.height = 0.18
	dish.mesh = dish_mesh
	dish.scale = Vector3(1.0, 0.22, 1.0)
	dish.position = position + Vector3(-width * 0.25, height + 1.12, -depth * 0.18)
	dish.material_override = _material(Color(0.52, 0.55, 0.56))
	root.add_child(dish)
	for side in [-1.0, 1.0]:
		var window := MeshInstance3D.new()
		window.name = "Warm lit house window"
		var window_mesh := BoxMesh.new()
		window_mesh.size = Vector3(0.9, 0.8, 0.08)
		window.mesh = window_mesh
		window.position = position + Vector3(side * width * 0.28, 2.0, -depth * 0.5 - 0.04)
		var window_material := StandardMaterial3D.new()
		window_material.albedo_color = Color(0.95, 0.65, 0.28)
		window_material.emission_enabled = true
		window_material.emission = Color(1.0, 0.48, 0.16)
		window_material.emission_energy_multiplier = 0.7
		window.material_override = window_material
		root.add_child(window)
		var interior_light := OmniLight3D.new()
		interior_light.name = "HouseInteriorLight"
		interior_light.position = window.position + Vector3(0.0, 0.0, 0.8)
		interior_light.light_color = Color(1.0, 0.68, 0.38)
		interior_light.light_energy = 0.35
		interior_light.omni_range = 5.0
		interior_light.shadow_enabled = false
		interior_light.add_to_group("night_lights")
		interior_light.visible = night_mode
		root.add_child(interior_light)

func _add_street_lights(root: Node3D, rng: RandomNumberGenerator, count: int) -> void:
	for i in range(count):
		var side := -1.0 if i % 2 == 0 else 1.0
		var z := -48.0 + float(i) * 18.0
		var x := side * 9.0
		_add_cylinder(root, "Streetlight pole", Vector3(x, 3.1, z), 0.10, 6.2, _material(Color(0.20, 0.21, 0.22)))
		_add_box(root, "Streetlight arm", Vector3(x - side * 0.65, 6.05, z), Vector3(1.5, 0.10, 0.12), _material(Color(0.20, 0.21, 0.22)))
		var lamp := OmniLight3D.new()
		lamp.name = "StreetLight"
		lamp.position = Vector3(x - side * 1.2, 5.9, z)
		lamp.light_color = Color(1.0, 0.78, 0.52)
		lamp.light_energy = 1.1
		lamp.omni_range = 13.0
		lamp.shadow_enabled = false
		lamp.add_to_group("night_lights")
		lamp.visible = night_mode
		root.add_child(lamp)
		var bulb := MeshInstance3D.new()
		var bulb_mesh := SphereMesh.new()
		bulb_mesh.radius = 0.16
		bulb_mesh.height = 0.32
		bulb.mesh = bulb_mesh
		bulb.position = lamp.position
		var bulb_material := StandardMaterial3D.new()
		bulb_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bulb_material.albedo_color = Color(1.0, 0.82, 0.58)
		bulb_material.emission_enabled = true
		bulb_material.emission = Color(1.0, 0.70, 0.35)
		bulb_material.emission_energy_multiplier = 1.5
		bulb.material_override = bulb_material
		bulb.add_to_group("night_lights")
		bulb.visible = night_mode
		root.add_child(bulb)

func _add_snow_roadside_edges(root: Node3D) -> void:
	var snow_material := _material(Color(0.72, 0.78, 0.84))
	snow_material.roughness = 0.94
	for side in [-1.0, 1.0]:
		var bank := _add_box(root, "Light snow roadside bank", Vector3(side * 8.3, -0.20, 0.0), Vector3(1.5, 0.12, SEGMENT_LENGTH), snow_material)
		bank.add_to_group("snow_banks")
		bank.visible = snow_cover > 0.0

func _add_crop_patch(root: Node3D, position: Vector3, rng: RandomNumberGenerator, crop_color: Color) -> void:
	for plant in range(2):
		var offset := Vector3(rng.randf_range(-0.65, 0.65), 0.0, rng.randf_range(-1.2, 1.2))
		var stem := _add_cylinder(root, "Crop stem", position + offset + Vector3(0.0, 0.28, 0.0), 0.035, 0.55, _material(crop_color.lightened(0.12)))
		stem.rotation_degrees.z = rng.randf_range(-12.0, 12.0)
		_add_box(root, "Crop leaves", position + offset + Vector3(0.0, 0.40, 0.0), Vector3(0.30, 0.055, 0.10), _material(crop_color.darkened(0.12)))

func _add_farmer_group(root: Node3D, rng: RandomNumberGenerator, position: Vector3) -> void:
	for i in range(2):
		var farmer := Node3D.new()
		farmer.name = "VillageFarmer"
		farmer.position = position + Vector3(float(i) * 1.5, 0.0, float(i) * 1.2)
		farmer.set_script(load("res://scripts/farmer_npc.gd"))
		farmer.set("animation_phase", rng.randf_range(0.0, TAU))
		farmer.add_to_group("ambient_npcs")
		var shirt := _material(Color(0.65, 0.24 + rng.randf() * 0.2, 0.10))
		_add_cylinder(farmer, "Farmer legs", Vector3(0.0, 0.48, 0.0), 0.16, 0.9, _material(Color(0.18, 0.20, 0.19)))
		_add_box(farmer, "Farmer torso", Vector3(0.0, 1.15, 0.0), Vector3(0.62, 0.72, 0.34), shirt)
		var head := MeshInstance3D.new()
		head.name = "FarmerHead"
		var head_mesh := SphereMesh.new()
		head_mesh.radius = 0.20
		head_mesh.height = 0.40
		head.mesh = head_mesh
		head.position = Vector3(0.0, 1.68, 0.0)
		head.material_override = _material(Color(0.48, 0.31, 0.20))
		farmer.add_child(head)
		_add_box(farmer, "Farmer turban", Vector3(0.0, 1.88, 0.0), Vector3(0.48, 0.16, 0.42), _material(Color(0.72, 0.62, 0.28)))
		var left_arm := _add_box(farmer, "FarmerArmLeft", Vector3(-0.40, 1.22, 0.02), Vector3(0.16, 0.60, 0.18), shirt)
		var right_arm := _add_box(farmer, "FarmerArmRight", Vector3(0.40, 1.22, 0.02), Vector3(0.16, 0.60, 0.18), shirt)
		left_arm.set_meta("rest_rotation", left_arm.rotation)
		right_arm.set_meta("rest_rotation", right_arm.rotation)
		root.add_child(farmer)

func _add_dhaba(root: Node3D, position: Vector3, rng: RandomNumberGenerator) -> void:
	_add_box(root, "Dhaba building", position + Vector3(0, 1.8, 0), Vector3(10.0, 3.6, 7.0), _material(Color(0.64, 0.43, 0.25)), true)
	_add_box(root, "Dhaba roof", position + Vector3(0, 3.75, 0), Vector3(11.0, 0.35, 8.0), _material(Color(0.24, 0.16, 0.10)))
	_add_sign(root, "ढाबा  |  TEA • FOOD", position + Vector3(0, 4.7, -3.8))
	var service_area := Area3D.new()
	service_area.name = "DhabaMealService"
	service_area.position = position
	service_area.add_to_group("dhaba_service")
	service_area.collision_layer = 0
	service_area.collision_mask = 0
	root.add_child(service_area)

func _add_tree(root: Node3D, position: Vector3, rng: RandomNumberGenerator) -> void:
	# Layered canopy and visible branch structure replace the single primitive crown.
	var height := rng.randf_range(2.8, 4.4)
	var trunk_material := _material(Color(0.25, 0.145, 0.075))
	var leaf_base := Color(0.10, 0.27 + rng.randf() * 0.12, 0.095)
	_add_cylinder(root, "Tree trunk", position + Vector3(0, height * 0.5, 0), 0.20, height, trunk_material)
	for branch_index in range(3):
		var angle := float(branch_index) * TAU / 3.0 + rng.randf_range(-0.25, 0.25)
		var branch := _add_cylinder(root, "Tree branch", position + Vector3(cos(angle) * 0.62, height * 0.78, sin(angle) * 0.62), 0.075, 1.45, trunk_material)
		branch.rotation.z = cos(angle) * 0.62
		branch.rotation.x = sin(angle) * 0.62
	for crown_index in range(5):
		var angle := float(crown_index) * TAU / 5.0
		var radius := rng.randf_range(0.85, 1.35)
		var crown := MeshInstance3D.new()
		crown.name = "Layered tree foliage"
		var mesh := SphereMesh.new()
		mesh.radius = rng.randf_range(0.82, 1.18)
		mesh.height = mesh.radius * 2.0
		mesh.radial_segments = 12
		mesh.rings = 8
		crown.mesh = mesh
		crown.visibility_range_end = SCENERY_DETAIL_RANGE
		crown.position = position + Vector3(cos(angle) * radius * 0.55, height + rng.randf_range(0.35, 1.15), sin(angle) * radius * 0.55)
		var foliage_material := ShaderMaterial.new()
		foliage_material.shader = FOLIAGE_SHADER
		foliage_material.set_shader_parameter("leaf_color", leaf_base.lerp(Color(0.23, 0.38, 0.12), rng.randf_range(0.0, 0.55)))
		foliage_material.set_shader_parameter("leaf_variation", 0.22)
		crown.material_override = foliage_material
		root.add_child(crown)

func _add_shrub(root: Node3D, position: Vector3, rng: RandomNumberGenerator) -> void:
	var shrub := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = rng.randf_range(0.35, 0.75)
	mesh.height = mesh.radius * 1.5
	shrub.mesh = mesh
	shrub.visibility_range_end = SCENERY_DETAIL_RANGE
	shrub.position = position + Vector3(0, mesh.radius * 0.55, 0)
	shrub.material_override = _material(Color(0.20, 0.32, 0.12))
	root.add_child(shrub)

func _add_water_feature(root: Node3D, rng: RandomNumberGenerator, bridge: bool) -> void:
	var side := -1.0 if rng.randf() > 0.5 else 1.0
	var water := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(15.0, SEGMENT_LENGTH * 0.82) if bridge else Vector2(19.0, 24.0)
	water.mesh = plane
	water.position = Vector3(0.0, -1.45, 0.0) if bridge else Vector3(side * 38.0, -0.18, rng.randf_range(-35.0, 35.0))
	water.material_override = water_material
	root.add_child(water)
	if bridge:
		_add_box(root, "Bridge deck extension", Vector3(0, 0.02, 0), Vector3(ROAD_WIDTH + 2.0, 0.25, SEGMENT_LENGTH), _material(Color(0.35, 0.35, 0.34)), true)
		for rail_side in [-1.0, 1.0]:
			_add_box(root, "Bridge safety barrier", Vector3(rail_side * 6.4, 0.65, 0), Vector3(0.25, 1.1, SEGMENT_LENGTH), _material(Color(0.65, 0.64, 0.58)))
	else:
		for i in range(10):
			var ripple := MeshInstance3D.new()
			var ripple_mesh := BoxMesh.new()
			ripple_mesh.size = Vector3(rng.randf_range(1.0, 3.5), 0.025, 0.08)
			ripple.mesh = ripple_mesh
			ripple.position = water.position + Vector3(rng.randf_range(-7.0, 7.0), 0.05, rng.randf_range(-10.0, 10.0))
			ripple.material_override = _material(Color(0.62, 0.78, 0.82, 0.45))
			root.add_child(ripple)

func _add_sign(root: Node3D, text: String, position: Vector3) -> void:
	_add_cylinder(root, "Road sign post", position + Vector3(0, 0.9, 0), 0.07, 1.8, _material(Color(0.32, 0.32, 0.30)))
	var board := _add_box(root, "Road sign board", position + Vector3(0, 2.0, 0), Vector3(4.2, 1.1, 0.14), _material(Color(0.08, 0.28, 0.18)))
	var label := Label3D.new()
	label.text = text
	label.font_size = 28
	label.pixel_size = 0.008
	label.position = position + Vector3(0, 2.0, -0.09)
	label.modulate = Color.WHITE
	root.add_child(label)

func _add_cylinder(root: Node3D, label: String, position: Vector3, radius: float, height: float, material: Material) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.name = label
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	item.mesh = mesh
	item.position = position
	item.material_override = material
	root.add_child(item)
	return item

func _add_box(root: Node3D, label: String, position: Vector3, size: Vector3, material: Material, collision := false) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.name = label
	var mesh := BoxMesh.new()
	mesh.size = size
	item.mesh = mesh
	item.position = position
	item.material_override = material
	if not collision and not _is_core_road_visual(label):
		item.visibility_range_end = SCENERY_DETAIL_RANGE
	root.add_child(item)
	if collision:
		var body := StaticBody3D.new()
		body.name = "%sCollision" % label
		var shape_node := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		shape_node.shape = shape
		body.position = position
		if label == "Bridge pier" or label.begins_with("Bridge pier "):
			body.add_to_group("bridge_pier_collisions")
		body.add_child(shape_node)
		root.add_child(body)
	return item

func _is_core_road_visual(label: String) -> bool:
	var key := label.to_lower()
	return key.contains("terrain") or key.contains("carriageway") or key.contains("shoulder") or key.contains("edge line") or key.contains("centre line") or key.contains("center line") or key.contains("village long loop road") or key.contains("narrow village alley") or key.contains("connector") or key.contains("shortcut road") or key.contains("village gravel road") or key.contains("village dirt road") or key.contains("village stone road")

func _road_surface_material(color: Color) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = ROAD_SHADER
	material.set_shader_parameter("base_color", color)
	material.set_shader_parameter("wetness", weather_wetness)
	material.set_shader_parameter("snow_cover", snow_cover)
	material.set_shader_parameter("aggregate_scale", 118.0)
	material.set_shader_parameter("aggregate_strength", 0.18)
	material.set_shader_parameter("crack_strength", 0.18)
	return material

func _material(color: Color, roughness: float = 0.9, metallic: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = clampf(roughness, 0.0, 1.0)
	material.metallic = clampf(metallic, 0.0, 1.0)
	return material

func _make_water_material() -> void:
	var shader := Shader.new()
	shader.code = "shader_type spatial;\nrender_mode cull_disabled;\nuniform vec4 water_color : source_color = vec4(0.08, 0.32, 0.42, 0.82);\nvoid vertex() {\n float wave_a = sin(VERTEX.x * 1.7 + TIME * 1.4) * 0.035;\n float wave_b = cos(VERTEX.z * 1.2 + TIME * 1.1) * 0.025;\n VERTEX.y += wave_a + wave_b;\n}\nvoid fragment() {\n float ripple = sin(UV.x * 85.0 + TIME * 1.8) * cos(UV.y * 48.0 - TIME * 1.2);\n ALBEDO = water_color.rgb + vec3(0.025, 0.045, 0.055) * ripple;\n METALLIC = 0.12;\n ROUGHNESS = 0.22;\n ALPHA = water_color.a;\n}";
	water_material = ShaderMaterial.new()
	water_material.shader = shader

func _surface_for(index: int) -> Dictionary:
	var cycle := posmod(index, 18)
	if cycle == 5 or cycle == 12:
		return ROAD_SURFACES[2]
	if cycle == 7:
		return ROAD_SURFACES[6]
	if cycle == 8:
		return ROAD_SURFACES[3]
	if cycle == 9:
		return ROAD_SURFACES[4]
	if cycle == 10:
		return ROAD_SURFACES[5]
	if cycle == 15:
		return ROAD_SURFACES[7]
	if cycle == 2 or cycle == 14:
		return ROAD_SURFACES[1]
	return ROAD_SURFACES[0]


func _add_terrain_surface_sensor(root: Node3D) -> void:
	var area := Area3D.new()
	area.name = "TerrainSurfaceSensor"
	area.position = Vector3(0.0, 0.55, 0.0)
	area.collision_layer = 0
	area.collision_mask = 1
	var shape_node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(WORLD_HALF_WIDTH * 2.0, 4.0, SEGMENT_LENGTH + 0.5)
	shape_node.shape = shape
	area.add_child(shape_node)
	var contact_id := area.get_instance_id()
	area.body_entered.connect(_on_surface_body_entered.bind("Grass shoulder", 1.05, 0.78, contact_id))
	area.body_exited.connect(_on_surface_body_exited.bind(contact_id))
	root.add_child(area)

func _add_surface_sensor(root: Node3D, surface: Dictionary, road_width: float = ROAD_WIDTH) -> void:
	var area := Area3D.new()
	area.name = "RoadSurfaceSensor"
	area.position = Vector3(0.0, 0.55, 0.0)
	area.collision_layer = 0
	area.collision_mask = 1
	area.monitoring = true
	var shape_node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(road_width, 4.0, SEGMENT_LENGTH + 0.5)
	shape_node.shape = shape
	area.add_child(shape_node)
	var contact_id := area.get_instance_id()
	area.body_entered.connect(_on_surface_body_entered.bind(str(surface["name"]), float(surface["friction"]), float(surface["suspension"]), contact_id))
	area.body_exited.connect(_on_surface_body_exited.bind(contact_id))
	root.add_child(area)

func _on_surface_body_entered(body: Node3D, surface_name: String, friction: float, suspension_scale: float, contact_id: int) -> void:
	if body is TruckController:
		(body as TruckController).enter_surface_contact(contact_id, surface_name, friction, suspension_scale)

func _on_surface_body_exited(body: Node3D, contact_id: int) -> void:
	if body is TruckController:
		(body as TruckController).exit_surface_contact(contact_id)

func _add_surface_detail(root: Node3D, surface: Dictionary, index: int) -> void:
	var surface_name := str(surface["name"])
	var road_width: float = get_road_width_for(index)
	if surface_name == "Patched asphalt":
		for i in range(5):
			var z := -48.0 + float(i) * 23.0
			_add_box(root, "Asphalt repair patch", Vector3(-1.5 if i % 2 == 0 else 1.7, -0.043, z), Vector3(2.4, 0.018, 4.8), _material(Color(0.19, 0.18, 0.16)))
	elif surface_name == "Rough asphalt":
		for i in range(7):
			var z := -50.0 + float(i) * 16.0
			_add_box(root, "Rough road repair strip", Vector3(0.0, -0.041, z), Vector3(road_width - 0.4, 0.018, 1.1), _material(Color(0.18, 0.17, 0.15)))
	elif surface_name == "Loose gravel" or surface_name == "Stone road":
		var rng := RandomNumberGenerator.new()
		rng.seed = index * 7919 + 17
		for i in range(70):
			var pebble := _add_box(root, "Road aggregate", Vector3(rng.randf_range(-5.6, 5.6), -0.035, rng.randf_range(-58.0, 58.0)), Vector3(rng.randf_range(0.08, 0.22), 0.035, rng.randf_range(0.12, 0.3)), _material(Color(0.42, 0.39, 0.33)))
			pebble.rotation_degrees.y = rng.randf_range(0.0, 180.0)
	elif surface_name == "Kachha dirt" or surface_name == "Wet mud":
		for rut_index in range(8):
			var rut_z := -51.0 + float(rut_index) * 14.0
			for lane_x in [-1.35, 1.35]:
				_add_box(root, "Mud tyre rut", Vector3(lane_x, -0.045, rut_z), Vector3(0.24, 0.025, 7.5), _material(Color(0.16, 0.12, 0.08)))
		if surface_name == "Wet mud":
			for puddle_index in range(5):
				var puddle := _add_box(root, "Mud puddle", Vector3(-4.0 + float(puddle_index) * 2.0, -0.035, -42.0 + float(puddle_index) * 19.0), Vector3(1.5, 0.018, 3.8), _material(Color(0.08, 0.19, 0.22, 0.78)))
				puddle.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	elif surface_name == "Flooded road":
		var flood := _add_box(root, "Shallow flood water", Vector3(0.0, -0.035, 0.0), Vector3(get_road_width_for(index) - 0.2, 0.025, SEGMENT_LENGTH - 2.0), _material(Color(0.10, 0.27, 0.32, 0.58)))
		flood.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

func _add_rough_road_with_potholes(root: Node3D, surface: Dictionary, index: int, road_width: float) -> void:
	var road_material := _road_surface_material(surface["color"])
	road_materials.append(road_material)
	var pit_centres := [Vector2(-road_width * 0.25, -31.0), Vector2(road_width * 0.25, 12.0), Vector2(-road_width * 0.08, 43.0)]
	var tile_width := road_width / 6.0
	var tile_length := 4.0
	for column in range(6):
		for row in range(30):
			var x := get_rough_road_tile_center_x(road_width, column, 6)
			var z := -SEGMENT_LENGTH * 0.5 + tile_length * (float(row) + 0.5)
			var inside_pothole := false
			for pit in pit_centres:
				if absf(x - pit.x) < minf(1.65, road_width * 0.18) and absf(z - pit.y) < 2.15:
					inside_pothole = true
					break
			if inside_pothole:
				continue
			_add_box(root, "Rough road slab", Vector3(x, -0.20, z), Vector3(tile_width + 0.015, 0.30, tile_length + 0.015), road_material, true)
	for pit in pit_centres:
		_add_box(root, "Pothole recessed floor", Vector3(pit.x, -0.50, pit.y), Vector3(3.1, 0.06, 4.1), _material(Color(0.07, 0.075, 0.08)), true)
		for side in [-1.0, 1.0]:
			_add_box(root, "Broken pothole edge", Vector3(pit.x + side * 1.62, -0.24, pit.y), Vector3(0.12, 0.24, 4.2), _material(Color(0.20, 0.19, 0.17)))
		for end in [-1.0, 1.0]:
			_add_box(root, "Broken pothole edge", Vector3(pit.x, -0.24, pit.y + end * 2.12), Vector3(3.2, 0.24, 0.12), _material(Color(0.20, 0.19, 0.17)))
		# Broken asphalt fragments and branching hairline cracks make the
		# pothole rim irregular instead of a clean rectangular cut-out.
		var debris_offsets := [
			Vector3(-1.82, -0.035, -1.75), Vector3(1.90, -0.025, -1.20),
			Vector3(-1.35, -0.025, 2.25), Vector3(1.62, -0.035, 2.05)
		]
		for debris_index in range(debris_offsets.size()):
			var debris := _add_box(root, "Broken asphalt fragment", Vector3(pit.x, 0.0, pit.y) + debris_offsets[debris_index], Vector3(0.42, 0.045, 0.34), _material(Color(0.10, 0.105, 0.11)))
			debris.add_to_group("broken_asphalt_fragments")
			debris.rotation.y = float(debris_index) * 0.62
		for crack_index in range(4):
			var crack := _add_box(root, "Pothole radial crack", Vector3(pit.x + (float(crack_index) - 1.5) * 0.32, -0.025, pit.y - 2.55), Vector3(0.045, 0.012, 0.82), _material(Color(0.045, 0.05, 0.055)))
			crack.rotation.y = -0.34 + float(crack_index) * 0.19
		_add_pothole_sensor(root, pit)


static func get_rough_road_tile_center_x(road_width: float, column: int, column_count: int = 6) -> float:
	if road_width <= 0.0 or column_count <= 0 or column < 0 or column >= column_count:
		return 0.0
	var tile_width := road_width / float(column_count)
	return -road_width * 0.5 + tile_width * (float(column) + 0.5)

func _add_pothole_sensor(root: Node3D, pit: Vector2) -> void:
	var area := Area3D.new()
	area.name = "PotholeSurfaceSensor"
	area.add_to_group("pothole_surface_sensors")
	area.position = Vector3(pit.x, 0.55, pit.y)
	area.collision_layer = 0
	area.collision_mask = 1
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(3.2, 2.8, 4.3)
	collision.shape = shape
	area.add_child(collision)
	var contact_id := area.get_instance_id()
	area.body_entered.connect(func(body: Node3D) -> void:
		if body is TruckController:
			(body as TruckController).enter_surface_contact(contact_id, "Pothole", 0.62, 0.35)
	)
	area.body_exited.connect(func(body: Node3D) -> void:
		if body is TruckController:
			(body as TruckController).exit_surface_contact(contact_id)
	)
	root.add_child(area)

func _add_speed_breaker(root: Node3D, index: int) -> void:
	var z := 18.0 if posmod(index, 2) == 0 else -22.0
	var road_width := get_road_width_for(index)
	var bump_material := _material(Color(0.78, 0.68, 0.35))
	_add_box(root, "Raised speed breaker", Vector3(0.0, 0.015, z), Vector3(road_width - 0.3, 0.13, 0.62), bump_material, true)
	var stripe_count := maxi(2, int(floor((road_width - 1.0) / 2.0)) + 1)
	for stripe_index in range(stripe_count):
		var x := -float(stripe_count - 1) * 1.0 + float(stripe_index) * 2.0
		_add_box(root, "Speed breaker reflective stripe", Vector3(x, 0.085, z), Vector3(0.85, 0.012, 0.64), _material(Color(0.92, 0.88, 0.68)))
