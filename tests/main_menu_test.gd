extends SceneTree

func _initialize() -> void:
	var menu_scene: PackedScene = load("res://scenes/menu.tscn")
	assert(menu_scene != null, "Main menu scene must load")
	var menu = menu_scene.instantiate()
	root.add_child(menu)
	await process_frame
	assert(menu.get_node_or_null("MenuCinematicCamera") != null, "Main menu must create its cinematic camera")
	assert(menu.find_child("MenuMountainRidge_0", true, false) != null, "Main menu must show mountain scenery")
	assert(menu.find_child("MenuTruckPreview", true, false) != null, "Main menu must show a truck preview")
	print("MAIN_MENU_TESTS_PASSED: cinematic camera, mountain backdrop and truck preview")
	quit(0)
