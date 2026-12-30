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

func _ready() -> void:
	load_game()

func save_game() -> bool:
	var config := ConfigFile.new()
	config.set_value("meta", "save_version", SAVE_VERSION)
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
	return config.save(SAVE_PATH) == OK

func load_game() -> bool:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return false
	money = int(config.get_value("career", "money", money))
	owned_trucks = config.get_value("career", "owned_trucks", owned_trucks)
	completed_trips = int(config.get_value("career", "completed_trips", completed_trips))
	total_distance_km = float(config.get_value("career", "total_distance_km", total_distance_km))
	fuel_litres = float(config.get_value("vehicle", "fuel_litres", fuel_litres))
	resume_valid = bool(config.get_value("resume", "valid", false))
	resume_position = config.get_value("resume", "position", resume_position)
	resume_rotation = config.get_value("resume", "rotation", resume_rotation)
	resume_was_moving = bool(config.get_value("resume", "was_moving", false))
	engine_running = bool(config.get_value("vehicle", "engine_running", engine_running))
	engine_wear = float(config.get_value("vehicle", "engine_wear", engine_wear))
	brake_wear = float(config.get_value("vehicle", "brake_wear", brake_wear))
	tyre_wear = float(config.get_value("vehicle", "tyre_wear", tyre_wear))
	tyre_quality_multiplier = float(config.get_value("vehicle", "tyre_quality_multiplier", tyre_quality_multiplier))
	oil_condition = float(config.get_value("vehicle", "oil_condition", oil_condition))
	transmission_condition = float(config.get_value("vehicle", "transmission_condition", transmission_condition))
	suspension_condition = float(config.get_value("vehicle", "suspension_condition", suspension_condition))
	collision_damage = float(config.get_value("vehicle", "collision_damage", collision_damage))
	odometer_km = float(config.get_value("vehicle", "odometer_km", odometer_km))
	saved_gear = maxi(1, int(config.get_value("vehicle", "saved_gear", saved_gear)))
	reverse_selected = bool(config.get_value("vehicle", "reverse_selected", false))
	manual_transmission = bool(config.get_value("vehicle", "manual_transmission", false))
	saved_weather_state = str(config.get_value("world", "weather_state", saved_weather_state))
	saved_night_mode = bool(config.get_value("world", "night_mode", saved_night_mode))
	mud_accumulation = float(config.get_value("vehicle", "mud_accumulation", mud_accumulation))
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
	return true
