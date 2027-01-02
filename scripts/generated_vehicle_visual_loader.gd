extends Node3D
class_name GeneratedVehicleVisualLoader

@export_file("*.glb") var model_path := ""
@export var model_scale := Vector3.ONE
@export var hidden_node_paths: PackedStringArray = []

var loaded_model: Node3D
var load_error := ""

func _ready() -> void:
	call_deferred("_load_generated_model")

func _load_generated_model() -> void:
	if model_path.is_empty() or not ResourceLoader.exists(model_path):
		load_error = "Generated GLB is not present; procedural fallback remains visible."
		return
	var packed := load(model_path) as PackedScene
	if packed == null:
		load_error = "Generated GLB did not import as a PackedScene."
		return
	var instance := packed.instantiate()
	if not instance is Node3D:
		instance.free()
		load_error = "Generated GLB root is not Node3D."
		return
	instance.name = "GeneratedVisualModel"
	instance.scale = model_scale
	for node_path in hidden_node_paths:
		var legacy_node := get_parent().get_node_or_null(NodePath(".." + "/" + node_path)) as Node3D
		if legacy_node != null:
			legacy_node.visible = false
	add_child(instance)
	loaded_model = instance
	load_error = ""
