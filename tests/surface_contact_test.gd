extends SceneTree

func _initialize() -> void:
	var truck_scene: PackedScene = load("res://scenes/truck.tscn")
	assert(truck_scene != null, "Truck scene must load")
	var truck = truck_scene.instantiate()
	root.add_child(truck)
	await process_frame

	truck.enter_surface_contact(1, "Grass shoulder", 1.05, 0.78)
	assert(truck.road_surface_name == "Grass shoulder", "Off-road terrain must use grass friction")
	truck.enter_surface_contact(101, "Asphalt", 2.8, 1.0)
	assert(truck.road_surface_name == "Asphalt", "First road sensor must set the asphalt surface")
	truck.enter_surface_contact(202, "Pothole", 0.72, 0.42)
	assert(truck.road_surface_name == "Pothole", "A newer pothole contact must override the road surface")
	truck.exit_surface_contact(202)
	assert(truck.road_surface_name == "Asphalt", "Leaving a pothole must restore the still-active asphalt contact")

	truck.enter_surface_contact(303, "Kachha dirt", 1.2, 0.66)
	assert(truck.road_surface_name == "Kachha dirt", "Entering a dirt connector must update surface physics")
	truck.exit_surface_contact(101)
	assert(truck.road_surface_name == "Kachha dirt", "Exiting an older overlapping road sensor must not erase the newer dirt surface")
	truck.exit_surface_contact(303)
	assert(truck.road_surface_name == "Grass shoulder", "Leaving all road lanes must restore off-road terrain physics")

	truck.enter_surface_contact(404, "Wet mud", 0.95, 0.7)
	truck.enter_surface_contact(505, "Pothole", 0.72, 0.42)
	truck.exit_surface_contact(404)
	assert(truck.road_surface_name == "Pothole", "Exiting a lower-priority sensor must preserve the active pothole")
	truck.exit_surface_contact(505)
	assert(truck.road_surface_name == "Grass shoulder", "All road contacts must restore the underlying terrain surface")
	truck.exit_surface_contact(1)
	assert(truck.road_surface_name == "Asphalt", "Clearing the final terrain contact must restore the safe default")

	print("SURFACE_CONTACT_TESTS_PASSED: overlapping road, dirt, mud and pothole sensor transitions")
	quit(0)
