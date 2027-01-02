extends SceneTree

func _initialize() -> void:
	call_deferred("_run_scene_mesh_audit")

func _run_scene_mesh_audit() -> void:
	var packed_scene := load("res://scenes/main.tscn") as PackedScene
	assert(packed_scene != null, "Main scene must load for mesh integrity audit")
	var instance := packed_scene.instantiate()
	root.add_child(instance)
	await process_frame
	await process_frame
	var missing_meshes: Array[String] = []
	_collect_missing_meshes(instance, missing_meshes)
	if not missing_meshes.is_empty():
		for node_path in missing_meshes:
			push_error("Main scene contains MeshInstance3D without a mesh: %s" % node_path)
		quit(1)
		return
	print("MAIN_SCENE_MESH_INTEGRITY_TESTS_PASSED: all visible mesh instances have resources")
	quit(0)

func _collect_missing_meshes(parent: Node, output: Array[String]) -> void:
	for child in parent.get_children():
		if child is MeshInstance3D:
			var mesh_instance := child as MeshInstance3D
			if mesh_instance.mesh == null:
				output.append("MeshInstance3D without mesh: %s" % child.get_path())
		elif child is MultiMeshInstance3D:
			var multi_instance := child as MultiMeshInstance3D
			if multi_instance.multimesh == null:
				output.append("MultiMeshInstance3D without MultiMesh: %s" % child.get_path())
			elif multi_instance.multimesh.mesh == null:
				output.append("MultiMeshInstance3D with null source mesh: %s" % child.get_path())
		elif child is GPUParticles3D:
			var particles := child as GPUParticles3D
			for pass_index in range(particles.draw_passes):
				if particles.get_draw_pass_mesh(pass_index) == null:
					output.append("GPUParticles3D draw pass %d without mesh: %s" % [pass_index, child.get_path()])
		_collect_missing_meshes(child, output)
