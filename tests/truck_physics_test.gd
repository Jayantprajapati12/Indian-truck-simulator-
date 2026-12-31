extends SceneTree

func _initialize() -> void:
	var truck_script = load("res://scripts/truck_controller.gd")
	assert(truck_script != null, "Truck controller script must load")
	assert(is_equal_approx(truck_script.calculate_speed_scaled_steering_limit(0.42, 0.0, 0.42), 0.42), "Full steering authority must remain available at parking speed")
	assert(is_equal_approx(truck_script.calculate_speed_scaled_steering_limit(0.42, 27.78, 0.42), 0.1764), "Steering angle must reduce at 100 km/h")
	assert(is_equal_approx(truck_script.calculate_speed_scaled_steering_limit(0.42, -27.78, 0.42), 0.1764), "Steering fade must use absolute vehicle speed")
	assert(absf(truck_script.calculate_aerodynamic_drag_force(20.0, 5.8) - 1421.0) < 0.1, "Aerodynamic drag must follow the quadratic speed law")
	assert(is_equal_approx(truck_script.calculate_aerodynamic_drag_force(0.0, 5.8), 0.0), "Aerodynamic drag must be zero while stationary")
	assert(absf(truck_script.calculate_rolling_resistance_force(10000.0, 0.012) - 1177.2) < 0.1, "Rolling resistance must scale with gross vehicle mass")
	assert(is_equal_approx(truck_script.calculate_rolling_resistance_force(10000.0, -1.0), 0.0), "Negative rolling resistance coefficients must be rejected")
	assert(truck_script.calculate_surface_traction_slip(0.82, 1.0, 25.0) < truck_script.calculate_surface_traction_slip(0.82, 0.0, 25.0), "Hard throttle on loose dirt must reduce available tyre grip and allow controlled wheel slip")
	assert(is_equal_approx(truck_script.calculate_surface_traction_slip(2.8, 1.0, 25.0), 2.8), "Dry asphalt must retain its baseline grip under throttle")
	var truck = truck_script.new()
	var indian_cab: ArrayMesh = truck._make_tapered_cab_mesh({"region":"India"})
	var european_cab: ArrayMesh = truck._make_tapered_cab_mesh({"region":"Europe"})
	var indian_vertices: PackedVector3Array = indian_cab.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var european_vertices: PackedVector3Array = european_cab.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	assert(indian_vertices.size() == european_vertices.size(), "Truck cab variants must retain compatible mesh topology")
	assert(indian_vertices[0].distance_to(european_vertices[0]) > 0.1, "Indian and European truck cabs must have visibly different profiles")
	truck.set_road_surface("Pothole", 0.62, 0.35)
	assert(is_equal_approx(truck.target_friction_slip, 0.62), "Pothole surface must reduce tyre grip")
	assert(is_equal_approx(truck.target_suspension_scale, 0.35), "Pothole contact must apply the deep-impact suspension profile")
	truck.free()
	var truck_scene: PackedScene = load("res://scenes/truck.tscn")
	assert(truck_scene != null, "Truck scene must load")
	var detailed_truck = truck_scene.instantiate()
	root.add_child(detailed_truck)
	await process_frame
	detailed_truck.apply_truck_profile({"name":"BharatBenz 5528TT","region":"India","axles":4,"torque_nm":1100.0,"power_kw":208.0,"max_speed_kmh":120.0})
	var suspension_nodes := detailed_truck.find_children("SuspensionDamper_*", "MeshInstance3D", true, false)
	assert(suspension_nodes.size() >= 8, "Four-axle truck must show dampers for every axle side")
	detailed_truck.apply_truck_profile({"name":"Volvo FH 540","region":"Europe","axles":3,"torque_nm":2600.0,"power_kw":405.0,"max_speed_kmh":160.0})
	var european_style := detailed_truck.get_node("VisualDetails/EuropeanCabStyling") as Node3D
	assert(european_style != null and european_style.visible, "European truck must show its own cab fairing")
	detailed_truck.queue_free()
	print("TRUCK_PHYSICS_TESTS_PASSED: speed-sensitive steering, aerodynamic drag and rolling resistance")
	quit(0)
