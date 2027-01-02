extends SceneTree

const CASES := [
	{
		"scene": "res://scenes/truck.tscn",
		"loader": "GeneratedVisualLoader",
		"physics_nodes": ["BodyCollision", "FrontLeftWheel", "FrontRightWheel", "RearLeftWheel", "RearRightWheel"],
		"hidden_visuals": ["Chassis", "Cabin", "VisualDetails", "FrontBullBar", "LeftMirror", "RightMirror", "RoofAccessoryBar"]
	},
	{
		"scene": "res://scenes/trailer.tscn",
		"loader": "GeneratedVisualLoader",
		"physics_nodes": ["CollisionShape3D"],
		"hidden_visuals": ["Deck", "CargoVisual", "WheelFrontLeft", "WheelFrontRight", "WheelRearLeft", "WheelRearRight"]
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
		elif loader.loaded_model.get_child_count() == 0:
			failures.append("%s generated GLB root has no imported visual children" % case.scene)
		elif not loader.loaded_model.scale.is_equal_approx(loader.model_scale):
			failures.append("%s generated GLB did not retain its configured model scale" % case.scene)
		elif loader.loaded_model.get_parent() != loader:
			failures.append("%s generated GLB is not parented to its visual loader" % case.scene)
		for node_name in case.physics_nodes:
			if vehicle.get_node_or_null(str(node_name)) == null:
				failures.append("%s lost required physics node %s" % [case.scene, node_name])
		for node_name in case.hidden_visuals:
			var legacy := vehicle.get_node_or_null(str(node_name)) as Node3D
			if legacy == null or legacy.visible:
				failures.append("%s did not hide legacy visual %s" % [case.scene, node_name])
		if case.scene == "res://scenes/truck.tscn" and loader != null:
			loader.set_model_path("")
			await process_frame
			if loader.loaded_model != null:
				failures.append("Truck fallback selection did not unload the previous GLB")
			for fallback_name in ["Chassis", "Cabin", "VisualDetails"]:
				var fallback_node := vehicle.get_node_or_null(fallback_name) as Node3D
				if fallback_node == null or not fallback_node.visible:
					failures.append("Truck fallback did not restore %s" % fallback_name)
			for accessory_name in ["FrontBullBar", "LeftMirror", "RightMirror", "RoofAccessoryBar"]:
				var accessory_node := vehicle.get_node_or_null(accessory_name) as Node3D
				if accessory_node == null or accessory_node.visible:
					failures.append("Truck fallback changed the original hidden state of %s" % accessory_name)
			for wheel_path in ["FrontLeftWheel/WheelVisual", "FrontRightWheel/WheelVisual", "RearLeftWheel/WheelVisual", "RearRightWheel/WheelVisual"]:
				var wheel_visual := vehicle.get_node_or_null(wheel_path) as Node3D
				if wheel_visual == null or not wheel_visual.visible:
					failures.append("Truck fallback did not restore wheel visual %s" % wheel_path)
			loader.set_model_path("res://assets/models/generated/indian_rigid_4x2.glb")
			await process_frame
			await process_frame
			if loader.loaded_model == null:
				failures.append("Truck profile switch failed to load indian_rigid_4x2.glb: %s" % loader.load_error)
			for hidden_name in ["Chassis", "Cabin", "VisualDetails"]:
				var hidden_node := vehicle.get_node_or_null(hidden_name) as Node3D
				if hidden_node == null or hidden_node.visible:
					failures.append("Truck GLB switch did not hide fallback %s" % hidden_name)
		vehicle.queue_free()
	if failures.is_empty():
		print("GENERATED_VEHICLE_RUNTIME_INTEGRATION_TESTS_PASSED: truck and trailer GLBs instantiated; physics nodes preserved; original fallback visibility restored")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)
