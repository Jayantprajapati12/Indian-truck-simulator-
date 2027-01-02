extends SceneTree

const CASES := [
	{
		"scene": "res://scenes/truck.tscn",
		"loader": "GeneratedVisualLoader",
		"physics_nodes": ["BodyCollision", "FrontLeftWheel", "FrontRightWheel", "RearLeftWheel", "RearRightWheel"],
		"hidden_visuals": ["Chassis", "Cabin", "FrontBullBar", "LeftMirror", "RightMirror", "RoofAccessoryBar"],
		"minimum_meshes": 100,
		"min_extents": Vector3(1.9, 1.9, 4.0),
		"max_extents": Vector3(2.2, 2.3, 4.6)
	},
	{
		"scene": "res://scenes/trailer.tscn",
		"loader": "GeneratedVisualLoader",
		"physics_nodes": ["CollisionShape3D"],
		"hidden_visuals": ["Deck", "CargoVisual", "WheelFrontLeft", "WheelFrontRight", "WheelRearLeft", "WheelRearRight"],
		"minimum_meshes": 70,
		"min_extents": Vector3(2.3, 3.0, 6.8),
		"max_extents": Vector3(2.8, 3.4, 7.5)
	}
]

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var failures: Array[String] = []
	for case in CASES:
		var packed := load(str(case.scene)) as PackedScene
		if packed == null:
			failures.append("%s failed to load" % case.scene)
			continue
		var vehicle := packed.instantiate() as Node3D
		if vehicle == null:
			failures.append("%s did not instantiate as Node3D" % case.scene)
			continue
		root.add_child(vehicle)
		await process_frame
		await process_frame
		var loader := vehicle.get_node_or_null(str(case.loader)) as GeneratedVehicleVisualLoader
		if loader == null:
			failures.append("%s has no GeneratedVehicleVisualLoader" % case.scene)
		elif loader.loaded_model == null:
			failures.append("%s generated GLB did not load: %s" % [case.scene, loader.load_error])
		else:
			var mesh_count := _count_meshes(loader.loaded_model)
			if mesh_count < int(case.minimum_meshes):
				failures.append("%s generated model has only %d mesh nodes" % [case.scene, mesh_count])
			var bounds := _get_world_mesh_bounds(loader.loaded_model)
			if bounds.size.x < case.min_extents.x or bounds.size.y < case.min_extents.y or bounds.size.z < case.min_extents.z:
				failures.append("%s generated model bounds are too small: %s" % [case.scene, bounds.size])
			if bounds.size.x > case.max_extents.x or bounds.size.y > case.max_extents.y or bounds.size.z > case.max_extents.z:
				failures.append("%s generated model bounds exceed safe scale: %s" % [case.scene, bounds.size])
			for node_name in case.physics_nodes:
				if vehicle.get_node_or_null(str(node_name)) == null:
					failures.append("%s lost required physics node %s" % [case.scene, node_name])
			for node_name in case.hidden_visuals:
				var legacy := vehicle.get_node_or_null(str(node_name)) as Node3D
				if legacy == null or legacy.visible:
					failures.append("%s did not hide legacy visual %s" % [case.scene, node_name])
		vehicle.queue_free()
	if failures.is_empty():
		print("GENERATED_VEHICLE_RUNTIME_INTEGRATION_PASSED: truck and trailer GLBs loaded at validated scale; physics nodes preserved; duplicate visuals hidden")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)

func _count_meshes(node: Node) -> int:
	var count := 1 if node is MeshInstance3D else 0
	for child in node.get_children():
		count += _count_meshes(child)
	return count

func _get_world_mesh_bounds(node: Node) -> AABB:
	var combined := AABB()
	var has_bounds := false
	var pending: Array[Node] = [node]
	while not pending.is_empty():
		var current: Node = pending.pop_back()
		if current is MeshInstance3D and (current as MeshInstance3D).mesh != null:
			var mesh_instance := current as MeshInstance3D
			var world_bounds := mesh_instance.global_transform * mesh_instance.get_aabb()
			if not has_bounds:
				combined = world_bounds
				has_bounds = true
			else:
				combined = combined.merge(world_bounds)
		for child in current.get_children():
			pending.append(child)
	return combined
