extends SceneTree

func _initialize() -> void:
	var world_script = load("res://scripts/world_streamer.gd")
	assert(world_script != null, "World streamer script must load")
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

	var road_segment := Node3D.new()
	road_segment.name = "ShoulderCollisionTestSegment"
	world.add_child(road_segment)
	world._add_road(road_segment, 0)
	assert(road_segment.get_node_or_null("Left shoulderCollision") != null, "Left shoulder must have collision")
	assert(road_segment.get_node_or_null("Right shoulderCollision") != null, "Right shoulder must have collision")

	var narrow_breaker_segment := Node3D.new()
	world.add_child(narrow_breaker_segment)
	world._add_speed_breaker(narrow_breaker_segment, 4)
	var breaker := narrow_breaker_segment.get_node("Raised speed breaker") as MeshInstance3D
	var breaker_mesh := breaker.mesh as BoxMesh
	assert(is_equal_approx(breaker_mesh.size.x, 8.2), "Speed breaker mesh must match the narrow road width")
	var breaker_body := narrow_breaker_segment.get_node("Raised speed breakerCollision") as StaticBody3D
	var breaker_shape := breaker_body.get_child(0) as CollisionShape3D
	assert(is_equal_approx((breaker_shape.shape as BoxShape3D).size.x, 8.2), "Speed breaker collision must match the narrow road width")
	assert(is_equal_approx(world_script.get_road_width_for(0), 12.0), "Rural highway must be standard two-lane width")
	assert(is_equal_approx(world_script.get_road_width_for(4), 8.5), "Village road must narrow to single-lane width")
	assert(is_equal_approx(world_script.get_road_width_for(8), 7.5), "Kachha road must be narrow")
	assert(is_equal_approx(world_script.get_road_width_for(11), 15.0), "City arterial must widen for multiple lanes")
	assert(get_nodes_in_group("traffic_signals").size() >= 2, "T-junction must create both traffic signals")
	for signal_node in segment.get_children():
		if signal_node.is_in_group("traffic_signals"):
			var lamps: Dictionary = signal_node.get("_lamps")
			assert(lamps.size() == 3, "Traffic signal must register all three lamp nodes during initialization")
	print("WORLD_STREAMER_TESTS_PASSED: T-junction geometry and signal generation")
	quit(0)
