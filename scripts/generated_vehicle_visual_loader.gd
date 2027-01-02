extends Node3D
class_name GeneratedVehicleVisualLoader

@export_file("*.glb") var model_path := ""
@export var model_scale := Vector3.ONE
@export var hidden_node_paths: PackedStringArray = []

var loaded_model: Node3D
var load_error := ""
var _load_generation := 0
var _loaded_model_path := ""
var _legacy_visibility_by_path: Dictionary = {}

func _ready() -> void:
	_capture_legacy_visual_visibility()
	set_model_path(model_path)


func _capture_legacy_visual_visibility() -> void:
	_legacy_visibility_by_path.clear()
	var vehicle := get_parent()
	if not is_instance_valid(vehicle):
		return
	for node_path in hidden_node_paths:
		var path_key := str(node_path)
		var legacy_node := vehicle.get_node_or_null(NodePath(path_key)) as Node3D
		if legacy_node != null:
			_legacy_visibility_by_path[path_key] = legacy_node.visible


func set_model_path(path: String) -> void:
	var requested_path := path.strip_edges()
	if requested_path == model_path:
		if requested_path.is_empty() and loaded_model == null:
			return
		if is_instance_valid(loaded_model) and _loaded_model_path == requested_path:
			return
	model_path = requested_path
	_load_generation += 1
	var request_id := _load_generation
	_remove_loaded_model()
	_set_legacy_visuals_visible(true)
	load_error = ""
	if model_path.is_empty():
		return
	call_deferred("_load_generated_model", request_id, model_path)


func _load_generated_model(request_id: int, requested_path: String) -> void:
	if request_id != _load_generation or requested_path != model_path:
		return
	if requested_path.is_empty() or not ResourceLoader.exists(requested_path):
		load_error = "Generated GLB is not present; procedural fallback remains visible."
		return
	var packed := load(requested_path) as PackedScene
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
	add_child(instance)
	loaded_model = instance
	_loaded_model_path = requested_path
	_set_legacy_visuals_visible(false)
	load_error = ""


func _remove_loaded_model() -> void:
	if not is_instance_valid(loaded_model):
		loaded_model = null
		_loaded_model_path = ""
		return
	var previous := loaded_model
	loaded_model = null
	_loaded_model_path = ""
	if previous.get_parent() == self:
		remove_child(previous)
	previous.queue_free()


func _set_legacy_visuals_visible(visible: bool) -> void:
	var vehicle := get_parent()
	if not is_instance_valid(vehicle):
		return
	for node_path in hidden_node_paths:
		var path_key := str(node_path)
		var legacy_node := vehicle.get_node_or_null(NodePath(path_key)) as Node3D
		if legacy_node == null:
			continue
		if visible:
			legacy_node.visible = bool(_legacy_visibility_by_path.get(path_key, true))
		else:
			legacy_node.visible = false
