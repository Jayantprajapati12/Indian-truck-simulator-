extends SceneTree

func _initialize() -> void:
	var world_script = load("res://scripts/world_streamer.gd")
	assert(world_script != null, "World streamer script must load")
	var cross_options: Array = world_script.get_junction_route_options(1)
	assert(cross_options.has("STRAIGHT") and cross_options.has("LEFT") and cross_options.has("RIGHT"), "Crossroads must expose straight and both side choices")
	var graph: Dictionary = world_script.build_route_graph(0, 18, 0)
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

	var pothole_segment := Node3D.new()
	pothole_segment.name = "PotholePhysicsTestSegment"
	world.add_child(pothole_segment)
	world._add_rough_road_with_potholes(pothole_segment, {"name":"Rough asphalt","friction":2.35,"suspension":0.82,"color":Color(0.15,0.145,0.13)}, 2, 12.0)
	var pothole_floor := pothole_segment.find_child("Pothole recessed floor", true, false) as MeshInstance3D
	assert(pothole_floor != null and is_equal_approx(pothole_floor.position.y, -0.50), "Pothole floor must sit 0.42m below the normal road top")
	assert(pothole_segment.find_children("PotholeSurfaceSensor", "Area3D", true, false).size() == 3, "Each pothole must expose a physical contact sensor")
	assert(pothole_segment.find_children("Broken asphalt fragment", "MeshInstance3D", true, false).size() == 12, "Potholes must have broken asphalt fragments around the rim")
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
	assert(rural_segment.find_children("Rural concrete electric pole", "MeshInstance3D", true, false).size() == 2, "Rural MP roadside must include paired concrete power poles")
	assert(rural_segment.find_children("Overhead rural power wire A", "MeshInstance3D", true, false).size() == 3, "Rural power lines must include three overhead conductors")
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
	var transformed_marking := world_script.apply_grade_transform(Vector3(0.0, 0.0, -50.0), Basis.IDENTITY, Vector2(7.0, 0.0))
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
	assert(crossroad_segment.find_children("Crossroad stop line", "MeshInstance3D", true, false).size() == 2, "Four-way crossroads must include stop lines")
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
	for signal_node in segment.get_children():
		if signal_node.is_in_group("traffic_signals"):
			var lamps: Dictionary = signal_node.get("_lamps")
			assert(lamps.size() == 3, "Traffic signal must register all three lamp nodes during initialization")
	print("WORLD_STREAMER_TESTS_PASSED: T-junction geometry and signal generation")
	quit(0)
