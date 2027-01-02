extends Node

const SAVE_PATH := "user://indian_truck_save.cfg"
const SAVE_VERSION := 3

var money := 250000
var owned_trucks: Array[String] = ["starter_truck"]
var completed_trips := 0
var total_distance_km := 0.0
var fuel_litres := 280.0
var resume_valid := false
var resume_position := Vector3.ZERO
var resume_rotation := Vector3.ZERO
var resume_was_moving := false
var engine_running := true
var engine_wear := 0.0
var brake_wear := 0.0
var tyre_wear := 0.0
var tyre_quality_multiplier := 1.0
var oil_condition := 100.0
var transmission_condition := 100.0
var suspension_condition := 100.0
var collision_damage := 0.0
var odometer_km := 0.0
var saved_gear := 1
var reverse_selected := false
var manual_transmission := false
var saved_weather_state := "CLEAR"
var saved_night_mode := false
var mud_accumulation := 0.0
var save_updated_at_unix := 0

func _ready() -> void:
	load_game()

func save_game() -> bool:
	# Sanitize in-memory state before writing so corrupted runtime values never
	# become the next persistent save.
	money = clampi(money, 0, 2000000000)
	owned_trucks = _sanitize_owned_trucks(owned_trucks)
	completed_trips = clampi(completed_trips, 0, 2000000000)
	total_distance_km = _safe_number(total_distance_km, 0.0, 0.0, 1000000000.0)
	fuel_litres = _safe_number(fuel_litres, 0.0, 0.0, 280.0)
	engine_wear = _safe_number(engine_wear, 0.0, 0.0, 100.0)
	brake_wear = _safe_number(brake_wear, 0.0, 0.0, 100.0)
	tyre_wear = _safe_number(tyre_wear, 0.0, 0.0, 100.0)
	tyre_quality_multiplier = _safe_number(tyre_quality_multiplier, 1.0, 0.75, 1.35)
	oil_condition = _safe_number(oil_condition, 100.0, 0.0, 100.0)
	transmission_condition = _safe_number(transmission_condition, 100.0, 0.0, 100.0)
	suspension_condition = _safe_number(suspension_condition, 100.0, 0.0, 100.0)
	collision_damage = _safe_number(collision_damage, 0.0, 0.0, 25.0)
	odometer_km = _safe_number(odometer_km, 0.0, 0.0, 1000000000.0)
	mud_accumulation = _safe_number(mud_accumulation, 0.0, 0.0, 1.0)
	saved_gear = clampi(saved_gear, 1, 12)
	resume_position = _safe_vector3(resume_position, Vector3.ZERO, 1000000.0)
	resume_rotation = _safe_vector3(resume_rotation, Vector3.ZERO, 1000000.0)
	if saved_weather_state not in ["CLEAR", "RAIN", "FOG", "COLD", "SNOW"]:
		saved_weather_state = "CLEAR"
	var config := ConfigFile.new()
	save_updated_at_unix = int(Time.get_unix_time_from_system())
	config.set_value("meta", "save_version", SAVE_VERSION)
	config.set_value("meta", "saved_at_unix", save_updated_at_unix)
	config.set_value("career", "money", money)
	config.set_value("career", "owned_trucks", owned_trucks)
	config.set_value("career", "completed_trips", completed_trips)
	config.set_value("career", "total_distance_km", total_distance_km)
	config.set_value("vehicle", "fuel_litres", fuel_litres)
	config.set_value("resume", "valid", resume_valid)
	config.set_value("resume", "position", resume_position)
	config.set_value("resume", "rotation", resume_rotation)
	config.set_value("resume", "was_moving", resume_was_moving)
	config.set_value("vehicle", "engine_running", engine_running)
	config.set_value("vehicle", "engine_wear", engine_wear)
	config.set_value("vehicle", "brake_wear", brake_wear)
	config.set_value("vehicle", "tyre_wear", tyre_wear)
	config.set_value("vehicle", "tyre_quality_multiplier", tyre_quality_multiplier)
	config.set_value("vehicle", "oil_condition", oil_condition)
	config.set_value("vehicle", "transmission_condition", transmission_condition)
	config.set_value("vehicle", "suspension_condition", suspension_condition)
	config.set_value("vehicle", "collision_damage", collision_damage)
	config.set_value("vehicle", "odometer_km", odometer_km)
	config.set_value("vehicle", "saved_gear", saved_gear)
	config.set_value("vehicle", "reverse_selected", reverse_selected)
	config.set_value("vehicle", "manual_transmission", manual_transmission)
	config.set_value("world", "weather_state", saved_weather_state)
	config.set_value("world", "night_mode", saved_night_mode)
	config.set_value("vehicle", "mud_accumulation", mud_accumulation)
	var save_ok := config.save(SAVE_PATH) == OK
	if save_ok and SupabaseClient.is_signed_in():
		SupabaseClient.queue_cloud_sync()
	return save_ok

func load_game() -> bool:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return false
	# Never interpret a save written by a newer, potentially incompatible build.
	# Missing version metadata is treated as version 1 for legacy saves.
	var stored_version: Variant = config.get_value("meta", "save_version", 1)
	if not _is_supported_save_version(stored_version):
		return false
	save_updated_at_unix = _safe_integer(config.get_value("meta", "saved_at_unix", 0), 0, 0, 4000000000)
	money = _safe_integer(config.get_value("career", "money", money), money, 0, 2000000000)
	owned_trucks = _sanitize_owned_trucks(config.get_value("career", "owned_trucks", owned_trucks))
	completed_trips = _safe_integer(config.get_value("career", "completed_trips", completed_trips), completed_trips, 0, 2000000000)
	total_distance_km = _safe_number(config.get_value("career", "total_distance_km", total_distance_km), 0.0, 0.0, 1000000000.0)
	fuel_litres = _safe_number(config.get_value("vehicle", "fuel_litres", fuel_litres), 280.0, 0.0, 280.0)
	resume_valid = _safe_boolean(config.get_value("resume", "valid", false), false)
	resume_position = _safe_vector3(config.get_value("resume", "position", resume_position), Vector3.ZERO, 1000000.0)
	resume_rotation = _safe_vector3(config.get_value("resume", "rotation", resume_rotation), Vector3.ZERO, 1000000.0)
	resume_was_moving = _safe_boolean(config.get_value("resume", "was_moving", false), false)
	engine_running = _safe_boolean(config.get_value("vehicle", "engine_running", engine_running), engine_running)
	engine_wear = _safe_number(config.get_value("vehicle", "engine_wear", engine_wear), 0.0, 0.0, 100.0)
	brake_wear = _safe_number(config.get_value("vehicle", "brake_wear", brake_wear), 0.0, 0.0, 100.0)
	tyre_wear = _safe_number(config.get_value("vehicle", "tyre_wear", tyre_wear), 0.0, 0.0, 100.0)
	tyre_quality_multiplier = _safe_number(config.get_value("vehicle", "tyre_quality_multiplier", tyre_quality_multiplier), 1.0, 0.75, 1.35)
	oil_condition = _safe_number(config.get_value("vehicle", "oil_condition", oil_condition), 100.0, 0.0, 100.0)
	transmission_condition = _safe_number(config.get_value("vehicle", "transmission_condition", transmission_condition), 100.0, 0.0, 100.0)
	suspension_condition = _safe_number(config.get_value("vehicle", "suspension_condition", suspension_condition), 100.0, 0.0, 100.0)
	collision_damage = _safe_number(config.get_value("vehicle", "collision_damage", collision_damage), 0.0, 0.0, 25.0)
	odometer_km = _safe_number(config.get_value("vehicle", "odometer_km", odometer_km), 0.0, 0.0, 1000000000.0)
	saved_gear = _safe_integer(config.get_value("vehicle", "saved_gear", saved_gear), saved_gear, 1, 12)
	reverse_selected = _safe_boolean(config.get_value("vehicle", "reverse_selected", false), false)
	manual_transmission = _safe_boolean(config.get_value("vehicle", "manual_transmission", false), false)
	saved_weather_state = str(config.get_value("world", "weather_state", saved_weather_state))
	saved_night_mode = bool(config.get_value("world", "night_mode", saved_night_mode))
	mud_accumulation = _safe_number(config.get_value("vehicle", "mud_accumulation", mud_accumulation), 0.0, 0.0, 1.0)
	# Clamp imported values so older or edited save files cannot inject invalid
	# vehicle state into physics or the HUD.
	fuel_litres = clampf(fuel_litres, 0.0, 280.0)
	engine_wear = clampf(engine_wear, 0.0, 100.0)
	brake_wear = clampf(brake_wear, 0.0, 100.0)
	tyre_wear = clampf(tyre_wear, 0.0, 100.0)
	tyre_quality_multiplier = clampf(tyre_quality_multiplier, 0.75, 1.35)
	oil_condition = clampf(oil_condition, 0.0, 100.0)
	transmission_condition = clampf(transmission_condition, 0.0, 100.0)
	suspension_condition = clampf(suspension_condition, 0.0, 100.0)
	collision_damage = clampf(collision_damage, 0.0, 25.0)
	mud_accumulation = clampf(mud_accumulation, 0.0, 1.0)
	if saved_weather_state not in ["CLEAR", "RAIN", "FOG", "COLD", "SNOW"]:
		saved_weather_state = "CLEAR"
	odometer_km = maxf(0.0, odometer_km)
	# Reject malformed or extreme values before persisting local save data.
	money = clampi(money, 0, 2000000000)
	owned_trucks = _sanitize_owned_trucks(owned_trucks)
	completed_trips = clampi(completed_trips, 0, 2000000000)
	total_distance_km = _safe_number(total_distance_km, 0.0, 0.0, 1000000000.0)
	fuel_litres = _safe_number(fuel_litres, 0.0, 0.0, 280.0)
	engine_wear = _safe_number(engine_wear, 0.0, 0.0, 100.0)
	brake_wear = _safe_number(brake_wear, 0.0, 0.0, 100.0)
	tyre_wear = _safe_number(tyre_wear, 0.0, 0.0, 100.0)
	tyre_quality_multiplier = _safe_number(tyre_quality_multiplier, 1.0, 0.75, 1.35)
	oil_condition = _safe_number(oil_condition, 100.0, 0.0, 100.0)
	transmission_condition = _safe_number(transmission_condition, 100.0, 0.0, 100.0)
	suspension_condition = _safe_number(suspension_condition, 100.0, 0.0, 100.0)
	collision_damage = _safe_number(collision_damage, 0.0, 0.0, 25.0)
	odometer_km = _safe_number(odometer_km, 0.0, 0.0, 1000000000.0)
	mud_accumulation = _safe_number(mud_accumulation, 0.0, 0.0, 1.0)
	saved_gear = clampi(saved_gear, 1, 12)
	resume_position = _safe_vector3(resume_position, Vector3.ZERO, 1000000.0)
	resume_rotation = _safe_vector3(resume_rotation, Vector3.ZERO, 1000000.0)
	if saved_weather_state not in ["CLEAR", "RAIN", "FOG", "COLD", "SNOW"]:
		saved_weather_state = "CLEAR"
	return true


func get_cloud_save_data() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"saved_at_unix": save_updated_at_unix,
		"career_data": Career.get_cloud_save_data(),
		"money": money,
		"owned_trucks": owned_trucks.duplicate(),
		"completed_trips": completed_trips,
		"total_distance_km": total_distance_km,
		"fuel_litres": fuel_litres,
		"resume_valid": resume_valid,
		"resume_position": [resume_position.x, resume_position.y, resume_position.z],
		"resume_rotation": [resume_rotation.x, resume_rotation.y, resume_rotation.z],
		"resume_was_moving": resume_was_moving,
		"engine_running": engine_running,
		"engine_wear": engine_wear,
		"brake_wear": brake_wear,
		"tyre_wear": tyre_wear,
		"tyre_quality_multiplier": tyre_quality_multiplier,
		"oil_condition": oil_condition,
		"transmission_condition": transmission_condition,
		"suspension_condition": suspension_condition,
		"collision_damage": collision_damage,
		"odometer_km": odometer_km,
		"saved_gear": saved_gear,
		"reverse_selected": reverse_selected,
		"manual_transmission": manual_transmission,
		"saved_weather_state": saved_weather_state,
		"saved_night_mode": saved_night_mode,
		"mud_accumulation": mud_accumulation
	}

func apply_cloud_save_data(data: Variant) -> bool:
	if not data is Dictionary:
		return false
	var cloud_version: Variant = data.get("version", 0)
	if typeof(cloud_version) != TYPE_INT or not _is_supported_save_version(cloud_version):
		return false
	if data.has("career_data"):
		var career_data: Variant = data["career_data"]
		if not career_data is Dictionary:
			return false
		var career_version: Variant = career_data.get("version", 0)
		if typeof(career_version) != TYPE_INT or not Career.is_supported_career_save_version(career_version):
			return false
	# Apply the nested career payload before touching the game-level fields.
	# If the career save cannot be committed, reject the cloud payload without
	# partially replacing money, vehicle condition, or resume state.
	if data.has("career_data") and not Career.apply_cloud_save_data(data["career_data"]):
		return false
	save_updated_at_unix = _safe_integer(data.get("saved_at_unix", save_updated_at_unix), save_updated_at_unix, 0, 4000000000)
	money = _safe_integer(data.get("money", money), money, 0, 2000000000)
	owned_trucks = _sanitize_owned_trucks(data.get("owned_trucks", owned_trucks))
	completed_trips = _safe_integer(data.get("completed_trips", completed_trips), completed_trips, 0, 2000000000)
	total_distance_km = _safe_number(data.get("total_distance_km", total_distance_km), total_distance_km, 0.0, 1000000000.0)
	fuel_litres = _safe_number(data.get("fuel_litres", fuel_litres), fuel_litres, 0.0, 280.0)
	resume_valid = _safe_boolean(data.get("resume_valid", resume_valid), resume_valid)
	resume_position = _cloud_vector3(data.get("resume_position", []), resume_position)
	resume_rotation = _cloud_vector3(data.get("resume_rotation", []), resume_rotation)
	resume_was_moving = _safe_boolean(data.get("resume_was_moving", resume_was_moving), resume_was_moving)
	engine_running = _safe_boolean(data.get("engine_running", engine_running), engine_running)
	engine_wear = _safe_number(data.get("engine_wear", engine_wear), engine_wear, 0.0, 100.0)
	brake_wear = _safe_number(data.get("brake_wear", brake_wear), brake_wear, 0.0, 100.0)
	tyre_wear = _safe_number(data.get("tyre_wear", tyre_wear), tyre_wear, 0.0, 100.0)
	tyre_quality_multiplier = _safe_number(data.get("tyre_quality_multiplier", tyre_quality_multiplier), tyre_quality_multiplier, 0.75, 1.35)
	oil_condition = _safe_number(data.get("oil_condition", oil_condition), oil_condition, 0.0, 100.0)
	transmission_condition = _safe_number(data.get("transmission_condition", transmission_condition), transmission_condition, 0.0, 100.0)
	suspension_condition = _safe_number(data.get("suspension_condition", suspension_condition), suspension_condition, 0.0, 100.0)
	collision_damage = _safe_number(data.get("collision_damage", collision_damage), collision_damage, 0.0, 25.0)
	odometer_km = _safe_number(data.get("odometer_km", odometer_km), odometer_km, 0.0, 1000000000.0)
	saved_gear = _safe_integer(data.get("saved_gear", saved_gear), saved_gear, 1, 12)
	reverse_selected = _safe_boolean(data.get("reverse_selected", reverse_selected), reverse_selected)
	manual_transmission = _safe_boolean(data.get("manual_transmission", manual_transmission), manual_transmission)
	saved_weather_state = str(data.get("saved_weather_state", saved_weather_state))
	if saved_weather_state not in ["CLEAR", "RAIN", "FOG", "COLD", "SNOW"]:
		saved_weather_state = "CLEAR"
	saved_night_mode = _safe_boolean(data.get("saved_night_mode", saved_night_mode), saved_night_mode)
	mud_accumulation = _safe_number(data.get("mud_accumulation", mud_accumulation), mud_accumulation, 0.0, 1.0)
	return true

func _cloud_vector3(value: Variant, fallback: Vector3) -> Vector3:
	if not value is Array or value.size() != 3:
		return fallback
	for component in value:
		if (typeof(component) != TYPE_INT and typeof(component) != TYPE_FLOAT) or not is_finite(float(component)):
			return fallback
	return _safe_vector3(Vector3(float(value[0]), float(value[1]), float(value[2])), fallback, 1000000.0)

func _is_supported_save_version(value: Variant) -> bool:
	if typeof(value) != TYPE_INT:
		return false
	var version := int(value)
	return version >= 1 and version <= SAVE_VERSION

func _safe_integer(value: Variant, fallback: int, minimum: int, maximum: int) -> int:
	if typeof(value) != TYPE_INT:
		return fallback
	return clampi(int(value), minimum, maximum)

func _safe_boolean(value: Variant, fallback: bool) -> bool:
	if typeof(value) != TYPE_BOOL:
		return fallback
	return value

func _safe_number(value: Variant, fallback: float, minimum: float, maximum: float) -> float:
	if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT:
		return fallback
	var number := float(value)
	if not is_finite(number):
		return fallback
	return clampf(number, minimum, maximum)

func _safe_vector3(value: Variant, fallback: Vector3, limit: float) -> Vector3:
	if typeof(value) != TYPE_VECTOR3:
		return fallback
	var candidate: Vector3 = value
	if not is_finite(candidate.x) or not is_finite(candidate.y) or not is_finite(candidate.z):
		return fallback
	return Vector3(
		clampf(candidate.x, -limit, limit),
		clampf(candidate.y, -limit, limit),
		clampf(candidate.z, -limit, limit)
	)

func _sanitize_owned_trucks(value: Variant) -> Array[String]:
	var clean: Array[String] = []
	if value is Array:
		for item in value:
			if item is String:
				var truck_id: String = item.strip_edges()
				if not truck_id.is_empty() and truck_id.length() <= 64 and not clean.has(truck_id):
					clean.append(truck_id)
	if clean.is_empty():
		clean.append("starter_truck")
	return clean
