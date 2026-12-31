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

	assert(is_equal_approx(truck.sanitize_surface_parameter(NAN, 2.8, 0.55, 3.5), 2.8), "Non-finite surface friction must use a safe fallback")
	assert(is_equal_approx(truck.sanitize_surface_parameter(INF, 1.0, 0.35, 1.15), 1.0), "Non-finite suspension scale must use a safe fallback")
	assert(is_equal_approx(truck.sanitize_surface_parameter(99.0, 1.0, 0.35, 1.15), 1.15), "Suspension scale must be clamped to its supported range")
	truck.enter_surface_contact(606, "Invalid surface", NAN, INF)
	assert(is_equal_approx(truck.target_friction_slip, 2.8), "Invalid contact friction must not corrupt tyre grip")
	assert(is_equal_approx(truck.target_suspension_scale, 1.0), "Invalid contact suspension must not corrupt suspension response")
	truck.exit_surface_contact(606)

	print("SURFACE_CONTACT_TESTS_PASSED: overlapping contacts and invalid surface-parameter guards")
	quit(0)
