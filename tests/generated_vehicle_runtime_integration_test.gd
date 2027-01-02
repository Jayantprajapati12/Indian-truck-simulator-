extends SceneTree

const CASES := [
	{
		"scene": "res://scenes/truck.tscn",
		"loader": "GeneratedVisualLoader",
		"physics_nodes": ["BodyCollision", "FrontLeftWheel", "FrontRightWheel", "RearLeftWheel", "RearRightWheel"],
		"hidden_visuals": ["Chassis", "Cabin", "FrontBullBar", "LeftMirror", "RightMirror", "RoofAccessoryBar"],
		"minimum_meshes": 100
	},
	{
		"scene": "res://scenes/trailer.tscn",
		"loader": "GeneratedVisualLoader",
		"physics_nodes": ["CollisionShape3D"],
		"hidden_visuals": ["Deck", "CargoVisual", "WheelFrontLeft", "WheelFrontRight", "WheelRearLeft", "WheelRearRight"],
		"minimum_meshes": 70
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
			for node_name in case.physics_nodes:
				if vehicle.get_node_or_null(str(node_name)) == null:
					failures.append("%s lost required physics node %s" % [case.scene, node_name])
			for node_name in case.hidden_visuals:
				var legacy := vehicle.get_node_or_null(str(node_name)) as Node3D
				if legacy == null or legacy.visible:
					failures.append("%s did not hide legacy visual %s" % [case.scene, node_name])
		vehicle.queue_free()
	if failures.is_empty():
		print("GENERATED_VEHICLE_RUNTIME_INTEGRATION_PASSED: truck and trailer GLBs loaded; physics nodes preserved; duplicate visuals hidden")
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
