extends SceneTree

const GENERATED_ASSETS := [
	"res://assets/models/generated/indian_haulage_truck.glb",
	"res://assets/models/generated/indian_rigid_4x2.glb",
	"res://assets/models/generated/indian_tipper_6x4.glb",
	"res://assets/models/generated/indian_longhaul_6x4.glb",
	"res://assets/models/generated/indian_heavy_8x4.glb",
	"res://assets/models/generated/box_cargo_trailer.glb",
	"res://assets/models/generated/steel_coils.glb",
	"res://assets/models/generated/cement_bags.glb",
	"res://assets/models/generated/timber.glb",
	"res://assets/models/generated/grain.glb",
	"res://assets/models/generated/container.glb",
	"res://assets/models/generated/vehicles.glb",
	"res://assets/models/generated/machinery.glb",
	"res://assets/models/generated/pipes.glb",
	"res://assets/models/generated/bricks.glb",
	"res://assets/models/generated/fertilizer.glb",
	"res://assets/models/generated/electronics.glb",
	"res://assets/models/generated/refrigerated.glb",
]

func _initialize() -> void:
	call_deferred("_run_asset_import_audit")

func _run_asset_import_audit() -> void:
	var failures: Array[String] = []
	for asset_path in GENERATED_ASSETS:
		var packed := load(asset_path) as PackedScene
		if packed == null:
			failures.append("%s did not import as a PackedScene" % asset_path)
			continue
		var instance := packed.instantiate()
		if instance == null:
			failures.append("%s could not be instantiated" % asset_path)
			continue
		var audit := {"meshes": 0, "bad_bounds": 0, "missing_materials": 0, "textured_surfaces": 0, "normal_mapped_surfaces": 0, "roughness_mapped_surfaces": 0, "low_resolution_albedo_surfaces": 0}
		_audit_meshes(instance, audit)
		if audit.meshes == 0:
			failures.append("%s contains no valid MeshInstance3D resources" % asset_path)
		if audit.bad_bounds > 0:
			failures.append("%s contains %d mesh(es) with invalid or zero bounds" % [asset_path, audit.bad_bounds])
		if audit.missing_materials > 0:
			failures.append("%s contains %d surface(s) without imported materials" % [asset_path, audit.missing_materials])
		if audit.textured_surfaces == 0:
			failures.append("%s contains no imported albedo texture surfaces" % asset_path)
		if audit.normal_mapped_surfaces == 0:
			failures.append("%s contains no imported normal-map surfaces" % asset_path)
		if audit.roughness_mapped_surfaces == 0:
			failures.append("%s contains no imported roughness-map surfaces" % asset_path)
		if audit.low_resolution_albedo_surfaces > 0:
			failures.append("%s contains %d albedo surface(s) below the 1024px prototype texture gate" % [asset_path, audit.low_resolution_albedo_surfaces])
		instance.free()

	if not failures.is_empty():
		for failure in failures:
			push_error(failure)
		quit(1)
		return

	print("GENERATED_VEHICLE_ASSETS_TESTS_PASSED: all %d GLB assets have valid meshes, bounds, materials, albedo textures, normal maps, and roughness maps" % GENERATED_ASSETS.size())
	quit(0)

func _audit_meshes(node: Node, audit: Dictionary) -> void:
	for child in node.get_children():
		if child is MeshInstance3D:
			var mesh_instance := child as MeshInstance3D
			var mesh := mesh_instance.mesh
			if mesh == null or mesh.get_surface_count() == 0:
				continue
			audit.meshes += 1
			var bounds := mesh.get_aabb()
			var bounds_size := bounds.size
			if not is_finite(bounds_size.x) or not is_finite(bounds_size.y) or not is_finite(bounds_size.z) or bounds_size.x <= 0.0 or bounds_size.y <= 0.0 or bounds_size.z <= 0.0:
				audit.bad_bounds += 1
			for surface_index in range(mesh.get_surface_count()):
				var surface_material := mesh.surface_get_material(surface_index)
				if surface_material == null:
					surface_material = mesh_instance.material_override
				if surface_material == null:
					audit.missing_materials += 1
				elif surface_material is StandardMaterial3D:
					var standard_material := surface_material as StandardMaterial3D
					if standard_material.albedo_texture != null:
						audit.textured_surfaces += 1
						var texture_size := standard_material.albedo_texture.get_size()
						if texture_size.x < 1024 or texture_size.y < 1024:
							audit.low_resolution_albedo_surfaces += 1
					if standard_material.normal_enabled and standard_material.normal_texture != null:
						audit.normal_mapped_surfaces += 1
					if standard_material.roughness_texture != null:
						audit.roughness_mapped_surfaces += 1
		_audit_meshes(child, audit)
