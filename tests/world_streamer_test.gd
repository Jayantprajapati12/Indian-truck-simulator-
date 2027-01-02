extends SceneTree

func _initialize() -> void:
	var world_script = load("res://scripts/world_streamer.gd")
	assert(world_script != null, "World streamer script must load")
	var cross_options: Array = world_script.get_junction_route_options(1)
	assert(cross_options.has("STRAIGHT") and cross_options.has("LEFT") and cross_options.has("RIGHT"), "Crossroads must expose straight and both side choices")
	var graph: Dictionary = world_script.build_route_graph(0, 18, 0)
	assert(world_script.get_segment_index_from_world_position(Vector3(0.0, 0.0, -60.0)) == 0, "World position inside first streamed segment must resolve to segment zero")
	assert(world_script.get_segment_index_from_world_position(Vector3(0.0, 0.0, -120.0)) == 1, "Exact segment boundary must resolve consistently to the next streamed segment")
	assert(world_script.get_segment_index_from_world_position(Vector3(0.0, 0.0, -239.9)) == 1, "Position before the next boundary must remain in the current segment")
	assert(world_script.get_segment_index_from_world_position(Vector3(0.0, 0.0, NAN)) == 0, "Non-finite world position must use a safe segment fallback")
	assert(world_script.get_segment_index_from_world_position(Vector3(NAN, 0.0, -240.0)) == 0, "Non-finite X coordinate must reject the entire world position")
	assert(world_script.get_segment_index_from_world_position(Vector3(0.0, INF, -240.0)) == 0, "Infinite Y coordinate must reject the entire world position")
	assert(world_script.get_segment_index_from_world_position(Vector3(0.0, 0.0, INF)) == 0, "Infinite Z coordinate must use a safe segment fallback")
	assert(is_equal_approx(world_script.get_segment_progress_m(Vector3(0.0, INF, -75.0)), 0.0), "Invalid non-Z coordinates must not produce segment progress")
	assert(is_equal_approx(world_script.get_segment_progress_m(Vector3(0.0, 0.0, NAN)), 0.0), "Invalid Z coordinate must produce zero segment progress")
	assert(is_equal_approx(world_script.get_segment_progress_m(Vector3(0.0, 0.0, -75.0)), 75.0), "Segment progress must be measured from its positive-Z boundary")
	assert(is_equal_approx(world_script.get_segment_progress_m(Vector3(0.0, 0.0, -180.0)), 60.0), "Segment progress must reset at each streamed segment")
	assert(world_script.get_main_route_node_id(Vector3(0.0, 0.0, -180.0)) == "main_1", "World position must map to the corresponding main route graph node")
	assert(is_equal_approx(world_script.get_route_node_distance_m(2, 5), 360.0), "Route graph segment distance must use the same streamed segment length")
	var curve_start := Vector3(0.0, -0.2, 0.0)
	var curve_control := Vector3(3.0, -0.2, -5.0)
	var curve_finish := Vector3(0.0, -0.2, -10.0)
	assert(world_script.calculate_road_curve_point(curve_start, curve_control, curve_finish, 0.0).is_equal_approx(curve_start), "Curved road geometry must begin exactly at its connector")
	assert(world_script.calculate_road_curve_point(curve_start, curve_control, curve_finish, 1.0).is_equal_approx(curve_finish), "Curved road geometry must end exactly at its connector")
	assert(world_script.calculate_road_curve_point(curve_start, curve_control, curve_finish, 0.5).distance_to(Vector3(0.0, -0.2, -5.0)) > 1.0, "Rural road centreline must form a visible smooth bend between endpoints")
	assert(graph.nodes.has("branch_1_left") and graph.nodes.has("branch_1_right"), "Four-way crossroads must expose both left and right branch nodes")
	assert(graph.edges.any(func(edge): return str(edge.get("from", "")) == "branch_1_left" and str(edge.get("to", "")) == "main_2"), "Left crossroad branch must rejoin the next corridor segment")
	assert(graph.edges.any(func(edge): return str(edge.get("from", "")) == "branch_1_right" and str(edge.get("to", "")) == "main_2"), "Right crossroad branch must rejoin the next corridor segment")
	assert(graph.nodes.has("branch_7_"+world_script.get_junction_branch_side(7).to_lower()), "T-junction must expose its deterministic single side branch")
	var route_path: Array = world_script.find_route_path(graph, "main_0", "main_3")
	assert(route_path == ["main_0", "main_1", "main_2", "main_3"], "Route search must return the shortest forward corridor path")
	assert(world_script.find_route_path(graph, "main_0", "missing_destination").is_empty(), "Unknown destinations must return no route")
	assert(world_script.find_route_path(graph, "main_0", "main_0") == ["main_0"], "A route to the current node must contain only that node")
	var graph_nodes: Dictionary = graph.get("nodes", {})
	var graph_edges: Array = graph.get("edges", [])
	assert(graph_nodes.has("main_0") and graph_nodes.has("main_18"), "Route graph must include requested main corridor endpoints")
	assert(graph_edges.any(func(edge: Dictionary) -> bool: return str(edge.get("from", "")) == "main_1" and str(edge.get("choice", "")) in ["LEFT", "RIGHT"]), "Generated crossroads must expose a side branch edge")
	assert(graph_edges.any(func(edge: Dictionary) -> bool: return str(edge.get("choice", "")) == "REJOIN"), "Prototype side branches must rejoin the streamed corridor graph")

	assert(is_equal_approx(world_script.sanitize_weather_amount(0.5), 0.5), "Finite weather values must remain clamped inputs")
	assert(is_equal_approx(world_script.sanitize_weather_amount(-1.0), 0.0), "Negative weather values must clamp to dry/clear")
	assert(is_equal_approx(world_script.sanitize_weather_amount(2.0), 1.0), "Weather values above one must clamp to full intensity")
	assert(is_equal_approx(world_script.sanitize_weather_amount(NAN, 0.25), 0.25), "NaN weather input must use a finite fallback")
	assert(is_equal_approx(world_script.sanitize_weather_amount(INF), 0.0), "Infinite weather input must safely fall back to zero")

	assert(world_script.get_next_junction_guidance(0.0, 0, 200.0).begins_with("ROAD: CROSSROAD IN 180 m"), "Junction guidance must identify a crossroad within the route distance")
	assert(world_script.get_next_junction_guidance(0.0, 0, 100.0) == "ROAD: NO JUNCTION BEFORE DESTINATION", "Junctions beyond the destination must not be announced")
	assert(world_script.get_next_junction_guidance(NAN, 0) == "ROAD: route position unavailable", "Invalid route position must not generate misleading guidance")
	assert(world_script.get_next_junction_guidance(0.0, 0, INF) == "ROAD: route position unavailable", "Invalid route range must be rejected")

	var world = world_script.new()
	root.add_child(world)
	await process_frame

	var segment := Node3D.new()
	segment.name = "JunctionTestSegment"
	world.add_child(segment)
	var rng := RandomNumberGenerator.new()
	rng.seed = 71
	world._add_t_junction(segment, rng, 7)
	await process_frame

	assert(segment.get_node_or_null("Village junction branch") != null, "T-junction branch road must be created")
	assert(segment.get_node_or_null("Junction merge apron") != null, "T-junction merge apron must be created")
	assert(segment.get_node_or_null("Junction stop line") != null, "T-junction stop line must be created")

	var generated_segment: Node3D = world._create_segment(0)
	assert(generated_segment.get_node_or_null("TerrainCollision") != null, "Terrain must have a solid collision body so the player cannot fall through off-road")
	assert(generated_segment.get_node_or_null("TerrainSurfaceSensor") != null, "Off-road terrain must apply its own friction and suspension settings")

	assert(generated_segment.get_node_or_null("Continuous Asphalt carriagewayCollision") != null, "Main road must have solid collision")
	var bridge_segment: Node3D = world._create_segment(14)
	assert(bridge_segment.get_node_or_null("Bridge concrete parapet 0") != null and bridge_segment.get_node_or_null("Bridge concrete parapet 1") != null, "Bridge segment must generate concrete safety parapets on both sides")
	assert(bridge_segment.get_node_or_null("Bridge steel top rail 0") != null and bridge_segment.get_node_or_null("Bridge steel top rail 1") != null, "Bridge segment must generate raised steel guardrails on both sides")
	assert(bridge_segment.get_node_or_null("Bridge gorge water") != null, "Bridge segment must show the gorge beneath the deck")
	var bridge_pier_count := count_bridge_pier_collision_bodies(bridge_segment)
	if bridge_pier_count != 6:
		push_error("Bridge segment must support the deck with six collidable piers; found %d" % bridge_pier_count)
		quit(1)
		return
	assert(bridge_segment.find_children("Bridge expansion joint", "StaticBody3D", true, false).size() == 0, "Expansion joints must remain visual details rather than collision obstacles")
	var culvert_segment: Node3D = world._create_segment(4)
	assert(culvert_segment.get_node_or_null("Road culvert outlet mouth 0") != null, "Small road culvert must expose its first visible drainage mouth")
	assert(culvert_segment.get_node_or_null("Road culvert outlet mouth 1") != null, "Small road culvert must expose its second visible drainage mouth")
	assert(culvert_segment.get_node_or_null("Road culvert headwall 0Collision") != null, "Culvert headwalls must have collision")
	assert(culvert_segment.get_node_or_null("Road culvert channel bed 0Collision") != null, "Culvert outlet channel must have a solid bed")
	assert(culvert_segment.get_node_or_null("Road culvert outlet water 1") != null, "Culvert outlet must show water on both sides")
	var tunnel_segment: Node3D = world._create_segment(15)
	assert(tunnel_segment.get_node_or_null("Tunnel left rock wallCollision") != null, "Tunnel must have a collidable left retaining wall")
	assert(tunnel_segment.get_node_or_null("Tunnel right rock wallCollision") != null, "Tunnel must have a collidable right retaining wall")
	assert(tunnel_segment.get_node_or_null("Tunnel roof shellCollision") != null, "Tunnel roof must have collision above vehicle clearance")
	assert(tunnel_segment.get_node_or_null("Tunnel inner ceiling") != null, "Tunnel must include an interior ceiling surface")
	var tunnel_lamp_count := 0
	for lamp_node in tunnel_segment.find_children("*", "MeshInstance3D", true, false):
		if lamp_node.is_in_group("tunnel_ceiling_lamps"):
			tunnel_lamp_count += 1
	if tunnel_lamp_count != 7:
		push_error("Tunnel must include seven regularly spaced ceiling lamps; found %d" % tunnel_lamp_count)
		quit(1)
		return
	var tunnel_light_count := 0
	for light_node in tunnel_segment.find_children("*", "OmniLight3D", true, false):
		if light_node.is_in_group("tunnel_ceiling_lights"):
			tunnel_light_count += 1
	if tunnel_light_count != 7:
		push_error("Tunnel must include seven low-cost light sources; found %d" % tunnel_light_count)
		quit(1)
		return


	var pothole_segment := Node3D.new()
	pothole_segment.name = "PotholePhysicsTestSegment"
	world.add_child(pothole_segment)
	world._add_rough_road_with_potholes(pothole_segment, {"name":"Rough asphalt","friction":2.35,"suspension":0.82,"color":Color(0.15,0.145,0.13)}, 2, 12.0)
	var pothole_floor := pothole_segment.find_child("Pothole recessed floor", true, false) as MeshInstance3D
	assert(pothole_floor != null and is_equal_approx(pothole_floor.position.y, -0.50), "Pothole floor must sit 0.42m below the normal road top")
	var pothole_sensor_count := 0
	for sensor_node in pothole_segment.find_children("*", "Area3D", true, false):
		if sensor_node.is_in_group("pothole_surface_sensors"):
			pothole_sensor_count += 1
	if pothole_sensor_count != 3:
		push_error("Each pothole must expose a physical contact sensor; found %d" % pothole_sensor_count)
		quit(1)
		return
	var broken_fragment_count := pothole_segment.get_tree().get_nodes_in_group("broken_asphalt_fragments").filter(func(node: Node) -> bool: return pothole_segment.is_ancestor_of(node)).size()
	if broken_fragment_count != 12:
		push_error("Potholes must have 12 broken asphalt fragments around the rim; found %d" % broken_fragment_count)
		quit(1)
		return
	var curved_village_link := Node3D.new()
	curved_village_link.name = "CurvedVillageLinkTest"
	world.add_child(curved_village_link)
	world._add_village_road_link(curved_village_link, Vector3.ZERO, Vector3(0.0, -0.2, -24.0), 4.0, "gravel", "Curved village test road")
	assert(curved_village_link.find_children("Curved village test road*", "MeshInstance3D", true, false).size() >= 4, "Village curved road must be built from multiple short connected road sections")
	assert(curved_village_link.find_children("VillageLaneSurfaceSensor*", "Area3D", true, false).size() >= 4, "Each curved road section must have a matching surface sensor")
	var village_segment := Node3D.new()
	village_segment.name = "DetailedVillageTestSegment"
	world.add_child(village_segment)
	world._add_house(village_segment, Vector3.ZERO, rng, 0)
	assert(village_segment.find_child("Rooftop water tank", true, false) != null, "Village house must include rooftop water tank detail")
	assert(village_segment.find_child("House window grille vertical", true, false) != null, "Village house must include facade window details")
	var car_segment := Node3D.new()
	car_segment.name = "DetailedCarTestSegment"
	world.add_child(car_segment)
	world._add_parked_car(car_segment, Vector3.ZERO, rng, Color(0.2, 0.3, 0.5))
	assert(car_segment.find_child("Car front grille", true, false) != null, "Parked car must include a front grille")
	assert(car_segment.find_child("Car alloy wheel hub", true, false) != null, "Parked car must include wheel hub details")
	var rural_segment := Node3D.new()
	world.add_child(rural_segment)
	world._add_rural_roadsides(rural_segment, rng, 6)
	assert(count_named_mesh_instances(rural_segment, "Rural concrete electric pole") == 2, "Rural MP roadside must include two uniquely named concrete power poles")
	assert(count_named_mesh_instances(rural_segment, "Overhead rural power wire A") == 3, "Rural power lines must include three independently named overhead conductors")
	assert(count_named_mesh_instances(rural_segment, "Overhead rural power wire B") == 3, "Every overhead conductor must include both supported wire spans")
	assert(count_missing_mesh_resources(rural_segment) == 0, "Rural roadside props must never attach MeshInstance3D nodes without mesh resources")
	assert(rural_segment.find_child("Distribution transformer tank", true, false) != null, "Selected rural segments must include a distribution transformer")

	var road_segment := Node3D.new()
	road_segment.name = "ShoulderCollisionTestSegment"
	world.add_child(road_segment)
	world._add_road(road_segment, 0)
	assert(road_segment.get_node_or_null("Left shoulderCollision") != null, "Left shoulder must have collision")
	assert(road_segment.get_node_or_null("Right shoulderCollision") != null, "Right shoulder must have collision")
	var graded_road := road_segment.get_node("Continuous Asphalt carriageway") as MeshInstance3D
	var graded_collision := road_segment.get_node("Continuous Asphalt carriagewayCollision") as StaticBody3D
	var graded_sensor := road_segment.get_node("RoadSurfaceSensor") as Area3D
	world._apply_segment_grade(road_segment, 0, world_script.get_road_width_for(0))
	assert(is_equal_approx(graded_road.rotation.x, deg_to_rad(7.0)), "Steep road visual must use its grade angle")
	assert(is_equal_approx(graded_collision.rotation.x, graded_road.rotation.x), "Road collision must follow the visible slope")
	assert(is_equal_approx(graded_sensor.rotation.x, graded_road.rotation.x), "Road grip sensor must follow the slope")
	var graded_left_shoulder := road_segment.get_node("Left shoulder") as MeshInstance3D
	var graded_left_shoulder_collision := road_segment.get_node("Left shoulderCollision") as StaticBody3D
	assert(is_equal_approx(graded_left_shoulder.rotation.x, graded_road.rotation.x), "Road shoulder visual must follow the road grade")
	assert(is_equal_approx(graded_left_shoulder_collision.rotation.x, graded_road.rotation.x), "Road shoulder collision must follow the road grade")
	assert(world_script.is_grade_aligned_road_node("Broken centre line"), "Lane markings must be included in road-grade alignment")
	assert(not world_script.is_grade_aligned_road_node("Village house walls"), "Buildings must not be tilted with the road deck")
	var transformed_marking: Transform3D = world_script.apply_grade_transform(Vector3(0.0, 0.0, -50.0), Basis.IDENTITY, Vector2(7.0, 0.0))
	assert(transformed_marking.origin.y > 0.0, "Road details away from the segment centre must follow the longitudinal grade")

	var narrow_breaker_segment := Node3D.new()
	world.add_child(narrow_breaker_segment)
	world._add_speed_breaker(narrow_breaker_segment, 4)
	var breaker := narrow_breaker_segment.get_node("Raised speed breaker") as MeshInstance3D
	var breaker_mesh := breaker.mesh as BoxMesh
	assert(is_equal_approx(breaker_mesh.size.x, 6.2), "Speed breaker mesh must match the narrow road width")
	var breaker_body := narrow_breaker_segment.get_node("Raised speed breakerCollision") as StaticBody3D
	var breaker_shape := breaker_body.get_child(0) as CollisionShape3D
	assert(is_equal_approx((breaker_shape.shape as BoxShape3D).size.x, 6.2), "Speed breaker collision must match the narrow road width")
	assert(world_script.get_route_profile_index(0, 0) != world_script.get_route_profile_index(0, 7), "Different deliveries must map the same streamed segment to different road profiles")
	assert(world_script.get_route_profile_index(18, 7) == 25, "Route profile offset must be deterministic and wrap-safe")
	assert(world_script.is_crossroad_profile(1), "Profile 1 must generate a four-way crossroad")
	assert(world_script.is_crossroad_profile(16), "Profile 16 must generate a four-way crossroad")
	assert(not world_script.is_t_junction_profile(1), "Crossroads must take precedence over T-junction rules")
	assert(world_script.is_t_junction_profile(7), "Profile 7 must generate a T-junction")
	assert(world_script.get_junction_kind(16) == "CROSSROAD", "Crossroad profile kind must match streamed geometry")
	assert(world_script.get_junction_kind(7) == "T_JUNCTION", "T-junction profile kind must match streamed geometry")
	assert(world_script.get_junction_kind(8) == "NONE", "Non-junction profile must not be announced")
	assert(world_script.get_segment_grade_degrees(1).x >= 8.0, "Steep ghat profiles must include a climb grade")
	assert(absf(world_script.get_segment_grade_degrees(6).y) >= 4.0, "Banked roads must include crossfall so the truck leans with the road")
	var ford_segment := Node3D.new()
	world.add_child(ford_segment)
	world._add_river_ford(ford_segment, 10)
	var ford_road_segment: Node3D = world._create_segment(10)
	assert(ford_road_segment.get_node_or_null("River ford north approach carriagewayCollision") != null, "River ford must retain a collidable north approach")
	assert(ford_road_segment.get_node_or_null("River ford south approach carriagewayCollision") != null, "River ford must retain a collidable south approach")
	assert(ford_road_segment.get_node_or_null("Continuous Wet mud carriagewayCollision") == null, "River crossing must cut the ordinary road so the truck reaches the ford bed")
	assert(ford_segment.get_node_or_null("River ford submerged stone bedCollision") != null, "River ford must have a collidable submerged bed")
	assert(ford_segment.get_node_or_null("RiverFordWaterSurfaceSensor") != null, "River ford must apply a low-grip water contact response")
	var field_track_segment := Node3D.new()
	world.add_child(field_track_segment)
	world._add_field_track(field_track_segment, 1.0)
	assert(field_track_segment.get_node_or_null("Temporary farm access trackCollision") != null, "Temporary field track must be physically drivable")
	assert(field_track_segment.get_node_or_null("TemporaryFarmTrackSurfaceSensor") != null, "Temporary field track must apply dirt grip and suspension response")
	assert(is_equal_approx(world_script.get_road_width_for(0), 12.0), "Rural highway must be standard two-lane width")
	assert(is_equal_approx(world_script.get_road_width_for(4), 6.5), "Village road must be a narrow single-lane road")
	assert(is_equal_approx(world_script.get_road_width_for(8), 5.5), "Kachha road must be very narrow")
	assert(is_equal_approx(world_script.get_road_width_for(11), 16.0), "City arterial must widen for four lanes")
	assert(is_equal_approx(world_script.get_road_width_for(2), 22.5), "Expressway profile must provide six lanes")
	assert(is_equal_approx(world_script.get_road_width_for(0), 12.0), "Two-lane highway must retain standard width")
	var crossroad_segment := Node3D.new()
	world.add_child(crossroad_segment)
	world._add_crossroad_junction(crossroad_segment, rng, 1)
	assert(crossroad_segment.get_node_or_null("Four-way crossroad asphalt") != null, "Four-way crossroads must have a distinct crossing carriageway")
	assert(crossroad_segment.find_children("Crossroad stop line*", "MeshInstance3D", true, false).size() == 2, "Four-way crossroads must include stop lines")
	var large_house_segment := Node3D.new()
	world.add_child(large_house_segment)
	world._add_house(large_house_segment, Vector3.ZERO, rng, 12)
	var large_house := large_house_segment.find_child("Village house walls", true, false) as MeshInstance3D
	assert(large_house != null and (large_house.mesh as BoxMesh).size.x >= 12.0, "Large village homes must have visibly larger footprints")
	assert(world_script.get_mp_region_for(0) == "MALWA PLATEAU", "MP world must include the Malwa plateau region")
	assert(world_script.get_mp_region_for(6) == "NARMADA VALLEY", "MP world must include the Narmada valley region")
	assert(world_script.get_mp_region_for(12) == "SATPURA HILLS", "MP world must include the Satpura hills region")
	assert(world_script.get_mp_region_for(18) == "BUNDELKHAND", "MP world must include the Bundelkhand region")
	assert(world_script.get_mp_region_for(24) == "MAHAKOSHAL", "MP world must include the Mahakoshal region")
	assert(world_script.get_mp_region_for(29) == "CHAMBAL REGION", "MP world must include the Chambal region")
	assert(get_nodes_in_group("traffic_signals").size() >= 2, "T-junction must create both traffic signals")

	var mountain_segment := Node3D.new()
	world.add_child(mountain_segment)
	world._add_mountain_backdrop(mountain_segment, 3)
	var mountain_ranges := mountain_segment.find_children("DistantMountainRange_*", "MeshInstance3D", true, false)
	assert(mountain_ranges.size() == 4, "Each streamed segment must create two mountain ridges on both sides")
	for mountain_value in mountain_ranges:
		var mountain_mesh := (mountain_value as MeshInstance3D).mesh as ArrayMesh
		var mountain_vertices: PackedVector3Array = mountain_mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		assert(mountain_vertices.size() >= 192, "Mountain ridges must contain triangulated sloped faces with depth, not a single flat sheet")

	var city_detail_segment := Node3D.new()
	world.add_child(city_detail_segment)
	world._add_city_roadside_details(city_detail_segment, rng, 11)
	assert(city_detail_segment.find_children("City curb block*", "MeshInstance3D", true, false).size() == 8, "City roadsides must include curb blocks along both sides")
	assert(city_detail_segment.find_children("City tree planter*", "MeshInstance3D", true, false).size() == 6, "City roadsides must include landscaped tree planters")
	assert(city_detail_segment.find_children("City roadside bollard*", "MeshInstance3D", true, false).size() >= 2, "Selected city curb sections must include roadside bollards")

	var village_public_segment := Node3D.new()
	world.add_child(village_public_segment)
	world._add_village_public_details(village_public_segment, 4)
	assert(village_public_segment.find_children("Village hand pump column*", "MeshInstance3D", true, false).size() == 2, "Village streets must include public hand pumps")
	assert(village_public_segment.find_children("Village water trough*", "MeshInstance3D", true, false).size() == 2, "Village hand pumps must include water troughs")
	assert(village_public_segment.find_children("Village bus stop bench seat", "MeshInstance3D", true, false).size() == 1, "Village bus stops must include a waiting bench")
	assert(village_public_segment.find_children("Village drain cover*", "MeshInstance3D", true, false).size() == 6, "Village roadside drainage must include spaced covers")

	var ghat_detail_segment := Node3D.new()
	world.add_child(ghat_detail_segment)
	world._add_roadside_safety_details(ghat_detail_segment, 1)
	assert(ghat_detail_segment.find_children("Ghat roadside guardrail*", "MeshInstance3D", true, false).size() == 2, "Steep ghat roads must include guardrails on both sides")
	assert(ghat_detail_segment.find_children("Ghat guardrail support*", "MeshInstance3D", true, false).size() == 18, "Ghat guardrails must have regularly spaced supports")
	assert(ghat_detail_segment.find_children("Ghat road reflector*", "MeshInstance3D", true, false).size() == 18, "Ghat roads must include night-visible reflectors")
	for signal_node in segment.get_children():
		if signal_node.is_in_group("traffic_signals"):
			var lamps: Dictionary = signal_node.get("_lamps")
			assert(lamps.size() == 3, "Traffic signal must register all three lamp nodes during initialization")
	print("WORLD_STREAMER_TESTS_PASSED: T-junction geometry and signal generation")
	quit(0)


func count_bridge_pier_collision_bodies(parent: Node) -> int:
	var total := 0
	for child in parent.get_children():
		if child is StaticBody3D:
			for shape_node in child.get_children():
				if shape_node is CollisionShape3D and shape_node.shape is BoxShape3D:
					var box := shape_node.shape as BoxShape3D
					if child.is_in_group("bridge_pier_collisions") and box.size.is_equal_approx(Vector3(1.15, 3.3, 1.8)):
						total += 1
		total += count_bridge_pier_collision_bodies(child)
	return total


func count_named_mesh_instances(parent: Node, expected_name: String) -> int:
	var total := 0
	for child in parent.get_children():
		if child is MeshInstance3D and str(child.name).begins_with(expected_name):
			total += 1
		total += count_named_mesh_instances(child, expected_name)
	return total


func count_missing_mesh_resources(parent: Node) -> int:
	var total := 0
	for child in parent.get_children():
		if child is MeshInstance3D and (child as MeshInstance3D).mesh == null:
			total += 1
		elif child is MultiMeshInstance3D and (child as MultiMeshInstance3D).multimesh == null:
			total += 1
		total += count_missing_mesh_resources(child)
	return total
