extends SceneTree

func _initialize() -> void:
	var world_script = load("res://scripts/world_streamer.gd")
	assert(world_script != null, "World streamer must load for bridge and culvert collision checks")
	var world = world_script.new()
	root.add_child(world)
	await process_frame

	var bridge: Node3D = world._create_segment(14)
	assert(count_collision_bodies_with_prefix(bridge, "Bridge concrete parapet ") == 2, "Bridge must have two collidable concrete parapets")
	assert(count_collision_bodies_with_prefix(bridge, "Bridge steel top rail ") == 2, "Bridge must have two collidable steel top rails")
	assert(count_collision_bodies_with_prefix(bridge, "Bridge pier ") == 6, "Bridge must have six collidable support piers")
	assert(count_collision_bodies_with_prefix(bridge, "Bridge gorge water") == 0, "Decorative gorge water must not create a solid collision obstacle")
	for pier in find_collision_bodies_with_prefix(bridge, "Bridge pier "):
		assert(has_valid_collision_shape(pier), "Every bridge pier must contain a valid collision shape")
		var shape_node := first_collision_shape(pier)
		assert(shape_node != null and shape_node.shape is BoxShape3D, "Every bridge pier must use a box collision shape")
		assert((shape_node.shape as BoxShape3D).size.is_equal_approx(Vector3(1.15, 3.3, 1.8)), "Bridge pier collision dimensions must match its concrete support")

	var culvert: Node3D = world._create_segment(4)
	assert(count_collision_bodies_with_prefix(culvert, "Road culvert headwall ") == 2, "Both culvert headwalls must have collision")
	assert(count_collision_bodies_with_prefix(culvert, "Road culvert lintel ") == 2, "Both culvert lintels must have collision")
	assert(count_collision_bodies_with_prefix(culvert, "Road culvert channel bed ") == 2, "Both culvert channel beds must have collision")
	assert(count_collision_bodies_with_prefix(culvert, "Road culvert wing wall ") == 4, "All four culvert wing walls must have collision")
	assert(count_collision_bodies_with_prefix(culvert, "Road culvert outlet water ") == 0, "Culvert water must remain non-solid")
	for body in find_collision_bodies_with_prefix(culvert, "Road culvert "):
		assert(has_valid_collision_shape(body), "Every culvert collision body must contain a valid collision shape")

	print("BRIDGE_CULVERT_COLLISION_TESTS_PASSED")
	quit(0)


func find_collision_bodies_with_prefix(parent: Node, prefix: String) -> Array[StaticBody3D]:
	var matches: Array[StaticBody3D] = []
	for child in parent.get_children():
		if child is StaticBody3D and str(child.name).begins_with(prefix):
			matches.append(child as StaticBody3D)
		matches.append_array(find_collision_bodies_with_prefix(child, prefix))
	return matches


func count_collision_bodies_with_prefix(parent: Node, prefix: String) -> int:
	return find_collision_bodies_with_prefix(parent, prefix).size()


func first_collision_shape(body: StaticBody3D) -> CollisionShape3D:
	for child in body.get_children():
		if child is CollisionShape3D:
			return child as CollisionShape3D
	return null


func has_valid_collision_shape(body: StaticBody3D) -> bool:
	var shape_node := first_collision_shape(body)
	return shape_node != null and shape_node.shape != null
