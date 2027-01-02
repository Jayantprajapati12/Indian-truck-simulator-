extends SceneTree

func _initialize() -> void:
	var world_script = load("res://scripts/world_streamer.gd")
	assert(world_script != null, "World streamer must load for bridge and culvert collision checks")
	var world = world_script.new()
	root.add_child(world)
	await process_frame

	var bridge: Node3D = world._create_segment(14)
	for side in range(2):
		var parapet_name := "Bridge concrete parapet %dCollision" % side
		var rail_name := "Bridge steel top rail %dCollision" % side
		var parapet: StaticBody3D = bridge.get_node_or_null(parapet_name)
		var rail: StaticBody3D = bridge.get_node_or_null(rail_name)
		assert(parapet != null, "Bridge parapet %d must have a collision body" % side)
		assert(rail != null, "Bridge top rail %d must have a collision body" % side)
	assert(bridge.get_node_or_null("Bridge gorge waterCollision") == null, "Decorative gorge water must not create a solid collision obstacle")
	var pier_count := 0
	for side in range(2):
		for pier_index in range(3):
			var pier_name := "Bridge pier %d %dCollision" % [side, pier_index]
			var pier: StaticBody3D = bridge.get_node_or_null(pier_name)
			assert(pier != null, "Bridge pier %d/%d must have a collision body" % [side, pier_index])
			var pier_shapes := pier.find_children("*", "CollisionShape3D", true, false)
			assert(pier_shapes.size() == 1 and pier_shapes[0].shape != null, "Every bridge pier collision body must contain a valid collision shape")
			pier_count += 1
	assert(pier_count == 6, "All six bridge piers must have collision bodies")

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
