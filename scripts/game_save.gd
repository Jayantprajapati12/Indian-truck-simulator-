extends Node

const SAVE_PATH := "user://indian_truck_save.cfg"

var money := 250000
var owned_trucks: Array[String] = ["starter_truck"]
var completed_trips := 0

func _ready() -> void:
	load_game()

func save_game() -> bool:
	var config := ConfigFile.new()
	config.set_value("career", "money", money)
	config.set_value("career", "owned_trucks", owned_trucks)
	config.set_value("career", "completed_trips", completed_trips)
	return config.save(SAVE_PATH) == OK

func load_game() -> bool:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return false
	money = int(config.get_value("career", "money", money))
	owned_trucks = config.get_value("career", "owned_trucks", owned_trucks)
	completed_trips = int(config.get_value("career", "completed_trips", completed_trips))
	return true
