extends Node3D
class_name TrafficSignalController

@export var controlled_direction := Vector3(0.0, 0.0, -1.0)
@export var cycle_offset_seconds := 0.0
@export var red_seconds := 12.0
@export var amber_seconds := 2.0
@export var green_seconds := 8.0

var state := "RED"
var _lamps: Dictionary = {}

func _ready() -> void:
	add_to_group("traffic_signals")
	for lamp_name in ["RED", "AMBER", "GREEN"]:
		var lamp := get_node_or_null(lamp_name) as MeshInstance3D
		if lamp != null:
			_lamps[lamp_name] = lamp
	_update_signal_state()

func _process(_delta: float) -> void:
	var elapsed := fposmod(float(Time.get_ticks_msec()) / 1000.0 + cycle_offset_seconds, red_seconds + amber_seconds + green_seconds)
	var next_state := get_phase_for_elapsed(elapsed, red_seconds, amber_seconds, green_seconds)
	if next_state != state:
		state = next_state
		_update_signal_state()

static func get_phase_for_elapsed(elapsed: float, red_duration: float, amber_duration: float, green_duration: float) -> String:
	var cycle_length := maxf(red_duration + amber_duration + green_duration, 1.0)
	var phase_time := fposmod(elapsed, cycle_length)
	if phase_time < red_duration:
		return "RED"
	if phase_time < red_duration + amber_duration:
		return "AMBER"
	return "GREEN"

func _update_signal_state() -> void:
	for lamp_name in _lamps:
		var lamp := _lamps[lamp_name] as MeshInstance3D
		var material := lamp.material_override as StandardMaterial3D
		if material == null:
			continue
		var active := str(lamp_name) == state
		material.emission_energy_multiplier = 2.2 if active else 0.12
