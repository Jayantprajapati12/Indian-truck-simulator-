extends SceneTree

const GENERATED_ASSETS := [
	"res://assets/models/generated/indian_haulage_truck.glb",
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
		var mesh_count := _count_valid_meshes(instance)
		if mesh_count <= 0:
			failures.append("%s contains no valid MeshInstance3D resources" % asset_path)
		instance.free()

	if not failures.is_empty():
		for failure in failures:
			push_error(failure)
		quit(1)
		return

	print("GENERATED_VEHICLE_ASSETS_TESTS_PASSED: all %d GLB assets imported with valid meshes" % GENERATED_ASSETS.size())
	quit(0)

func _count_valid_meshes(node: Node) -> int:
	var count := 0
	for child in node.get_children():
		if child is MeshInstance3D:
			var mesh_instance := child as MeshInstance3D
			if mesh_instance.mesh != null and mesh_instance.mesh.get_surface_count() > 0:
				count += 1
		count += _count_valid_meshes(child)
	return count
