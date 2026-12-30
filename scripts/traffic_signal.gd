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
	red_seconds = sanitize_phase_duration(red_seconds)
	amber_seconds = sanitize_phase_duration(amber_seconds)
	green_seconds = sanitize_phase_duration(green_seconds)
	cycle_offset_seconds = cycle_offset_seconds if is_finite(cycle_offset_seconds) else 0.0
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

static func sanitize_phase_duration(value: float) -> float:
	if not is_finite(value):
		return 1.0
	return clampf(value, 1.0, 120.0)

static func get_phase_for_elapsed(elapsed: float, red_duration: float, amber_duration: float, green_duration: float) -> String:
	var safe_red := sanitize_phase_duration(red_duration)
	var safe_amber := sanitize_phase_duration(amber_duration)
	var safe_green := sanitize_phase_duration(green_duration)
	var safe_elapsed := elapsed if is_finite(elapsed) else 0.0
	var cycle_length := safe_red + safe_amber + safe_green
	var phase_time := fposmod(safe_elapsed, cycle_length)
	if phase_time < safe_red:
		return "RED"
	if phase_time < safe_red + safe_amber:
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
