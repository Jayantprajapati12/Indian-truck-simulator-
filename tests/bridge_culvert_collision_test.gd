extends SceneTree

func _initialize() -> void:
	var world_script = load("res://scripts/world_streamer.gd")
	assert(world_script != null, "World streamer must load for bridge and culvert collision checks")
	var world = world_script.new()
	root.add_child(world)
	await process_frame

	var bridge: Node3D = world._create_segment(14)
	var parapet_bodies := bridge.find_children("Bridge concrete parapetCollision*", "StaticBody3D", true, false)
	assert(parapet_bodies.size() == 2, "Both bridge concrete parapets must have collision bodies")
	var rail_bodies := bridge.find_children("Bridge steel top railCollision*", "StaticBody3D", true, false)
	assert(rail_bodies.size() == 2, "Both bridge steel top rails must have collision bodies")
	assert(bridge.get_node_or_null("Bridge gorge waterCollision") == null, "Decorative gorge water must not create a solid collision obstacle")
	var pier_bodies := bridge.find_children("Bridge pierCollision*", "StaticBody3D", true, false)
	assert(pier_bodies.size() == 6, "All six bridge piers must have collision bodies")
	for pier in pier_bodies:
		var pier_shapes := pier.find_children("*", "CollisionShape3D", true, false)
		assert(pier_shapes.size() == 1 and pier_shapes[0].shape != null, "Every bridge pier collision body must contain a valid collision shape")

	var culvert: Node3D = world._create_segment(4)
	for side in range(2):
		assert(culvert.get_node_or_null("Road culvert headwall %dCollision" % side) != null, "Both culvert headwalls must have collision")
		assert(culvert.get_node_or_null("Road culvert lintel %dCollision" % side) != null, "Both culvert lintels must have collision")
		assert(culvert.get_node_or_null("Road culvert channel bed %dCollision" % side) != null, "Both culvert channel beds must have collision")
		assert(culvert.get_node_or_null("Road culvert outlet water %dCollision" % side) == null, "Culvert water must remain non-solid")
	for side in range(2):
		for wing in range(2):
			assert(culvert.get_node_or_null("Road culvert wing wall %d %dCollision" % [side, wing]) != null, "Every culvert wing wall must have collision")

	print("Bridge and culvert collision regression checks passed.")
	quit(0)
