extends SceneTree

func _initialize() -> void:
	var world_script = load("res://scripts/world_streamer.gd")
	assert(world_script != null, "World streamer must load")
	var world: Node3D = world_script.new()
	root.add_child(world)
	await physics_frame
	var segment: Node3D = world._create_segment(0)
	assert(segment.get_node_or_null("TerrainCollision") != null, "Terrain needs a collision body")
	var player := CharacterBody3D.new()
	player.name = "GroundContactProbe"
	player.collision_layer = 2
	player.collision_mask = 1
	player.floor_snap_length = 0.5
	var capsule := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.3
	shape.height = 1.6
	capsule.shape = shape
	capsule.position.y = 0.8
	player.add_child(capsule)
	player.global_position = Vector3(24.0, 2.0, -60.0)
	root.add_child(player)
	for frame in range(120):
		player.velocity.y -= 9.8 / 60.0
		player.move_and_slide()
		await physics_frame
	assert(player.global_position.y > -1.0, "Player must not fall through streamed terrain")
	assert(player.is_on_floor(), "Player must settle on the terrain collision surface")
	print("GROUND_COLLISION_TESTS_PASSED: off-road character remains supported")
	quit(0)
