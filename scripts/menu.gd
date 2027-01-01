extends Node3D

const GAME_SCENE := "res://scenes/main.tscn"
const TRUCK_SCENE := preload("res://scenes/truck.tscn")
const UI_THEME := preload("res://scripts/ui_theme.gd")
const TRUCK_AUDIO_SCRIPT := preload("res://scripts/truck_audio.gd")

const ACCESSORY_CATALOG := [
	{"id":"led_headlights","name":"LED Headlight Upgrade • brighter low beam","price":12000},
	{"id":"high_beam_upgrade","name":"High Beam Projectors • longer throw","price":18000},
	{"id":"fog_lamps","name":"Front Fog Lamps","price":9000},
	{"id":"roof_led_bar","name":"Roof LED Light Bar","price":16000},
	{"id":"side_marker_lights","name":"Side Marker Lights","price":6500},
	{"id":"rear_work_lamps","name":"Rear Work Lights","price":7500},
	{"id":"premium_tires","name":"Premium Tyres","price":32000},
	{"id":"front_bullbar","name":"Front Bull Bar","price":8000},
	{"id":"roof_accessory_bar","name":"Roof Accessory Bar","price":6000},
	{"id":"mirror_upgrade","name":"Mirror Upgrade","price":4000},
	{"id":"mud_flaps","name":"Decorative Mud Flaps","price":3500},
	{"id":"sun_visor","name":"Cabin Sun Visor","price":4500},
	{"id":"chrome_grille","name":"Chrome Front Grille","price":7000},
	{"id":"cab_spotlights","name":"Cab Roof Spotlights","price":11000},
	{"id":"side_steps","name":"Metal Side Steps","price":5500},
	{"id":"air_horns_mount","name":"Chrome Horn Mount","price":5000},
	{"id":"wheel_hub_caps","name":"Chrome Wheel Hub Caps","price":6000},
	{"id":"rear_guard","name":"Rear Underrun Guard","price":8500},
	{"id":"cabin_interior_lights","name":"Cabin Interior Lighting","price":3000},
	{"id":"decorative_roof_lights","name":"Decorative Roof Lamps","price":8000}
]

static func get_accessory_catalog() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for item in ACCESSORY_CATALOG:
		result.append(item.duplicate(true))
	return result


var overlay: Control
var content_panel: PanelContainer
var content_box: VBoxContainer
var status_label: Label
var master_volume_slider: HSlider
var master_volume_label: Label
var pending_sale_truck_id := ""
var listening_action := ""
var binding_capture_label: Label

func _ready() -> void:
	get_tree().root.theme = UI_THEME.create_theme()
	_build_preview_world()
	_build_menu_ui()
	call_deferred("_audit_preview_mesh_resources")


func _audit_preview_mesh_resources() -> void:
	var missing_resources: Array[String] = []
	_collect_missing_mesh_resources(self, missing_resources)
	if not missing_resources.is_empty():
		push_error("Menu preview contains MeshInstance3D nodes without a valid mesh: " + ", ".join(missing_resources))
		get_tree().quit(1)


func _collect_missing_mesh_resources(parent: Node, missing_resources: Array[String]) -> void:
	for child in parent.get_children():
		if child is MeshInstance3D and (child as MeshInstance3D).mesh == null:
			missing_resources.append(str(child.get_path()))
		elif child is MultiMeshInstance3D:
			var multi_mesh_node := child as MultiMeshInstance3D
			if multi_mesh_node.multimesh == null or multi_mesh_node.multimesh.mesh == null:
				missing_resources.append(str(child.get_path()))
		_collect_missing_mesh_resources(child, missing_resources)

func _build_preview_world() -> void:
	var environment_node := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.055, 0.12, 0.23)
	sky_material.sky_horizon_color = Color(0.74, 0.58, 0.39)
	sky_material.ground_bottom_color = Color(0.11, 0.14, 0.13)
	sky_material.ground_horizon_color = Color(0.48, 0.43, 0.34)
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.62, 0.68, 0.76)
	environment.ambient_light_energy = 0.8
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.64, 0.69, 0.73)
	environment.fog_density = 0.0024
	environment_node.environment = environment
	add_child(environment_node)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-28.0, -32.0, 0.0)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	add_child(sun)

	var camera := Camera3D.new()
	camera.name = "MenuCinematicCamera"
	camera.position = Vector3(12.0, 8.5, 19.0)
	camera.rotation_degrees = Vector3(-14.0, 27.0, 0.0)
	camera.fov = 58.0
	camera.current = true
	add_child(camera)

	_add_menu_mountains()
	_add_menu_road()
	var truck := TRUCK_SCENE.instantiate() as TruckController
	truck.name = "MenuTruckPreview"
	truck.position = Vector3(1.4, 0.0, -2.5)
	truck.rotation_degrees.y = 18.0
	add_child(truck)
	truck.freeze = true
	truck.gravity_scale = 0.0
	truck.linear_velocity = Vector3.ZERO
	truck.angular_velocity = Vector3.ZERO
	truck.set_process(false)
	truck.set_physics_process(false)

func _add_menu_mountains() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 18618
	for ridge in range(3):
		var mesh := ArrayMesh.new()
		var vertices := PackedVector3Array()
		var indices := PackedInt32Array()
		var normals := PackedVector3Array()
		var base_x := -105.0 - float(ridge) * 18.0
		var steps := 34
		for i in range(steps):
			var z := 68.0 - float(i) * 4.2
			var peak := 17.0 + rng.randf_range(4.0, 23.0) + (8.0 if i % 7 == 0 else 0.0)
			vertices.append(Vector3(base_x, -0.7, z))
			vertices.append(Vector3(base_x, peak, z))
			normals.append(Vector3(1.0, 0.0, 0.0))
			normals.append(Vector3(1.0, 0.0, 0.0))
			if i < steps - 1:
				var p := i * 2
				indices.append_array(PackedInt32Array([p, p + 1, p + 3, p, p + 3, p + 2]))
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_INDEX] = indices
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var mountain := MeshInstance3D.new()
		mountain.name = "MenuMountainRidge_%d" % ridge
		mountain.mesh = mesh
		mountain.position.x = -float(ridge) * 2.0
		var material := StandardMaterial3D.new()
		material.albedo_color = [Color(0.18, 0.25, 0.25), Color(0.25, 0.31, 0.30), Color(0.36, 0.39, 0.37)][ridge]
		material.roughness = 1.0
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		mountain.material_override = material
		mountain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mountain)
	var ground := MeshInstance3D.new()
	var ground_mesh := PlaneMesh.new()
	ground_mesh.size = Vector2(420.0, 420.0)
	ground.mesh = ground_mesh
	ground.position = Vector3(0.0, -0.72, -10.0)
	var ground_material := StandardMaterial3D.new()
	ground_material.albedo_color = Color(0.20, 0.25, 0.17)
	ground_material.roughness = 1.0
	ground.material_override = ground_material
	add_child(ground)

func _add_menu_road() -> void:
	var road := MeshInstance3D.new()
	var road_mesh := BoxMesh.new()
	road_mesh.size = Vector3(12.0, 0.22, 260.0)
	road.mesh = road_mesh
	road.position = Vector3(0.0, -0.56, -68.0)
	var road_material := StandardMaterial3D.new()
	road_material.albedo_color = Color(0.095, 0.105, 0.12)
	road_material.roughness = 0.92
	road.material_override = road_material
	add_child(road)
	for z in range(30, -205, -18):
		var line := MeshInstance3D.new()
		var line_mesh := BoxMesh.new()
		line_mesh.size = Vector3(0.16, 0.035, 7.0)
		line.mesh = line_mesh
		line.position = Vector3(0.0, -0.425, float(z))
		line.material_override = _simple_material(Color(0.9, 0.86, 0.7))
		add_child(line)

func _simple_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	return material

func _build_menu_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	overlay = Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_PASS
	overlay.scale = Vector2.ONE * GameSettings.ui_scale
	layer.add_child(overlay)

	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.015, 0.025, 0.04, 0.38)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(shade)

	var title := Label.new()
	title.text = "INDIAN TRUCK SIMULATOR"
	title.position = Vector2(66.0, 54.0)
	title.theme_type_variation = &"DisplayLabel"
	title.add_theme_color_override("font_color", Color(0.96, 0.95, 0.88))
	overlay.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "HIGHWAYS • MOUNTAINS • FREIGHT • YOUR JOURNEY"
	subtitle.position = Vector2(70.0, 108.0)
	subtitle.theme_type_variation = &"CaptionLabel"
	subtitle.add_theme_color_override("font_color", Color(0.78, 0.84, 0.88))
	overlay.add_child(subtitle)

	var menu_panel := PanelContainer.new()
	menu_panel.position = Vector2(66.0, 190.0)
	menu_panel.custom_minimum_size = Vector2(430.0, 570.0)
	menu_panel.add_theme_stylebox_override("panel", _panel_style())
	overlay.add_child(menu_panel)
	var menu_box := VBoxContainer.new()
	menu_box.add_theme_constant_override("separation", 16)
	menu_box.add_theme_constant_override("margin_left", 24)
	menu_box.add_theme_constant_override("margin_right", 24)
	menu_box.add_theme_constant_override("margin_top", 24)
	menu_box.add_theme_constant_override("margin_bottom", 24)
	menu_panel.add_child(menu_box)
	_add_menu_button(menu_box, "PLAY", "RESUME YOUR JOURNEY", _open_play)
	_add_menu_button(menu_box, "GARAGE", "YOUR TRUCKS & FLEET", _open_garage)
	_add_menu_button(menu_box, "SHOP", "TRUCKS & ACCESSORIES", _open_shop)
	_add_menu_button(menu_box, "SETTINGS", "GRAPHICS & PERFORMANCE", _open_settings)
	_add_menu_button(menu_box, "CLOUD ACCOUNT", "SIGN IN & SYNC YOUR SAVE", _open_cloud_account)
	status_label = Label.new()
	status_label.text = "OFFLINE CAREER  •  ₹%d" % Career.balance
	status_label.theme_type_variation = &"BodyLabel"
	status_label.add_theme_color_override("font_color", Color(0.9, 0.85, 0.68))
	menu_box.add_child(status_label)

	content_panel = PanelContainer.new()
	content_panel.anchor_left = 1.0
	content_panel.anchor_right = 1.0
	content_panel.anchor_top = 0.0
	content_panel.anchor_bottom = 1.0
	content_panel.offset_left = -650.0
	content_panel.offset_right = -44.0
	content_panel.offset_top = 160.0
	content_panel.offset_bottom = -72.0
	content_panel.add_theme_stylebox_override("panel", _panel_style())
	content_panel.visible = false
	overlay.add_child(content_panel)
	content_box = VBoxContainer.new()
	content_box.add_theme_constant_override("separation", 10)
	content_panel.add_child(content_box)

func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.025, 0.045, 0.065, 0.94)
	style.border_color = Color(0.58, 0.42, 0.20, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.content_margin_left = 18.0
	style.content_margin_right = 18.0
	style.content_margin_top = 16.0
	style.content_margin_bottom = 16.0
	return style

func _add_menu_button(parent: VBoxContainer, caption: String, hint: String, callback: Callable) -> void:
	var button := Button.new()
	button.custom_minimum_size = Vector2(370.0, 92.0)
	button.text = caption + "\n" + hint
	button.add_theme_font_size_override("font_size", UI_THEME.FONT_BUTTON)
	button.pressed.connect(callback)
	parent.add_child(button)

func _clear_content(title_text: String) -> VBoxContainer:
	for child in content_box.get_children():
		child.queue_free()
	var heading := Label.new()
	heading.text = title_text
	heading.theme_type_variation = &"SectionLabel"
	content_box.add_child(heading)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_box.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)
	content_panel.visible = true
	_add_menu_button(content_box, "BACK", "RETURN TO MAIN MENU", _close_content)
	return list

func _close_content() -> void:
	content_panel.visible = false
	status_label.text = "OFFLINE CAREER  •  ₹%d" % Career.balance

func _open_play() -> void:
	var list := _clear_content("PLAY • YOUR JOURNEY")
	var has_save := GameSave.resume_valid or not Career.active_trip.is_empty()
	var info := Label.new()
	info.text = "Saved checkpoint found. Your truck, career, delivery, fuel, condition and weather are stored locally." if has_save else "No driving checkpoint yet. Start your first journey. Your career is saved offline."
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	list.add_child(info)
	var play_button := Button.new()
	play_button.text = "RESUME SAVED GAME" if has_save else "START DRIVING"
	play_button.custom_minimum_size.y = 78.0
	play_button.pressed.connect(_start_game.bind(false))
	list.add_child(play_button)
	if has_save:
		var fresh_button := Button.new()
		fresh_button.text = "START FROM BEGINNING OF ROAD"
		fresh_button.custom_minimum_size.y = 66.0
		fresh_button.pressed.connect(_start_game.bind(true))
		list.add_child(fresh_button)

func _start_game(reset_checkpoint: bool) -> void:
	if reset_checkpoint and Career.active_trip.is_empty():
		GameSave.resume_valid = false
		GameSave.resume_position = Vector3.ZERO
		GameSave.resume_rotation = Vector3.ZERO
		GameSave.save_game()
	get_tree().change_scene_to_file(GAME_SCENE)

func _open_garage() -> void:
	var list := _clear_content("GARAGE • OWNED FLEET")
	var info := Label.new()
	info.text = "Select one of your owned trucks. New vehicles are purchased in SHOP. Cash: ₹%d" % Career.balance
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	list.add_child(info)
	for truck_id in Career.owned_trucks:
		if not Career.TRUCK_PROFILES.has(truck_id):
			continue
		var profile: Dictionary = Career.TRUCK_PROFILES[truck_id]
		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var button := Button.new()
		button.text = "%s\n%s class • %.1f t capacity • %d kW%s" % [str(profile.get("name", truck_id)), str(profile.get("category", "D")), float(profile.get("capacity_kg", 0.0)) / 1000.0, int(profile.get("power_kw", 0)), "  •  SELECTED" if truck_id == Career.selected_truck else ""]
		button.custom_minimum_size.y = 76.0
		button.pressed.connect(_select_owned_truck.bind(truck_id))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(button)
		var sell_button := Button.new()
		var resale := int(round(float(profile.get("price", 0)) * 0.55))
		sell_button.text = "SELL\n₹%d" % resale
		sell_button.custom_minimum_size = Vector2(112.0, 76.0)
		sell_button.disabled = truck_id == Career.selected_truck or Career.owned_trucks.size() <= 1 or not Career.active_trip.is_empty()
		for dispatch in Career.driver_dispatches:
			if str(dispatch.get("truck_id", "")) == truck_id:
				sell_button.disabled = true
		sell_button.pressed.connect(_confirm_sell_truck.bind(truck_id))
		row.add_child(sell_button)
		list.add_child(row)
	var selected := Career.get_selected_truck_profile()
	var selected_info := Label.new()
	selected_info.text = "CURRENT TRUCK\n%s\nTop speed: %d km/h • Torque: %d Nm\nAccessories: %s" % [str(selected.get("name", "Truck")), int(selected.get("max_speed_kmh", 0)), int(selected.get("torque_nm", 0)), ", ".join(Career.owned_accessories) if not Career.owned_accessories.is_empty() else "None"]
	selected_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	list.add_child(selected_info)
	_add_garage_horn_section(list)
	_add_garage_accessory_section(list)
	var condition := Label.new()
	condition.text = "VEHICLE CONDITION\nEngine %.0f%% • Oil %.0f%%\nBrakes %.0f%% • Tyres %.0f%%\nGearbox %.0f%% • Suspension %.0f%%" % [100.0 - GameSave.engine_wear, GameSave.oil_condition, 100.0 - GameSave.brake_wear, 100.0 - GameSave.tyre_wear, GameSave.transmission_condition, GameSave.suspension_condition]
	list.add_child(condition)
	var service_title := Label.new()
	service_title.text = "GARAGE SERVICE"
	service_title.theme_type_variation = &"SectionLabel"
	list.add_child(service_title)
	_add_service_button(list, "CHANGE ENGINE OIL • ₹5,000", "oil", 5000)
	_add_service_button(list, "BRAKE SERVICE • ₹7,500", "brakes", 7500)
	_add_service_button(list, "REPLACE TYRES • ₹18,000", "tyres", 18000)
	_add_service_button(list, "FULL ENGINE SERVICE • ₹25,000", "engine", 25000)
	_add_service_button(list, "GEARBOX SERVICE • ₹12,000", "gearbox", 12000)
	_add_service_button(list, "SUSPENSION SERVICE • ₹14,000", "suspension", 14000)


func _add_garage_horn_section(parent: VBoxContainer) -> void:
	var heading := Label.new()
	heading.text = "HORN GARAGE • LOADOUT & COLLECTION"
	heading.theme_type_variation = &"SectionLabel"
	parent.add_child(heading)

	var loadout_title := Label.new()
	loadout_title.text = "EDIT HORN LOADOUT • 5 FITTED SLOTS"
	parent.add_child(loadout_title)
	var catalog: Array[Dictionary] = TRUCK_AUDIO_SCRIPT.get_horn_catalog()
	var owned_ids := Career.get_owned_horn_ids()
	var purchased_ids: Array[String] = []
	for owned_id in owned_ids:
		for horn_item in catalog:
			if str(horn_item.id) == owned_id and int(horn_item.price) > 0:
				purchased_ids.append(owned_id)
				break
	var bucket_title := Label.new()
	bucket_title.text = "MY OWNED PREMIUM HORNS • %d UNLOCKED" % purchased_ids.size()
	parent.add_child(bucket_title)

	for slot_index in range(5):
		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var slot_label := Label.new()
		slot_label.text = "HORN SLOT %d" % (slot_index + 1)
		slot_label.custom_minimum_size.x = 105.0
		row.add_child(slot_label)
		var picker := OptionButton.new()
		picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		picker.add_item("EMPTY / SELECT HORN", 0)
		var selected_item := 0
		for horn_id in owned_ids:
			var display_name := horn_id
			for horn in catalog:
				if str(horn.id) == horn_id:
					display_name = str(horn.name)
					break
			picker.add_item(display_name, picker.item_count)
			picker.set_item_metadata(picker.item_count - 1, horn_id)
			if slot_index < Career.equipped_horn_ids.size() and Career.equipped_horn_ids[slot_index] == horn_id:
				selected_item = picker.item_count - 1
		picker.select(selected_item)
		picker.item_selected.connect(_edit_horn_slot.bind(slot_index, picker))
		row.add_child(picker)
		var active := Button.new()
		active.text = "ACTIVE" if Career.active_horn_slot == slot_index else "USE"
		active.disabled = slot_index >= Career.equipped_horn_ids.size() or Career.equipped_horn_ids[slot_index].is_empty() or Career.active_horn_slot == slot_index
		active.pressed.connect(_set_active_horn_slot.bind(slot_index))
		row.add_child(active)
		parent.add_child(row)

	var bucket_heading := Label.new()
	bucket_heading.text = "OWNED PREMIUM HORNS • SAVED IN YOUR BUCKET"
	parent.add_child(bucket_heading)
	for horn_id in purchased_ids:
		var display_name := horn_id
		for horn in catalog:
			if str(horn.id) == horn_id:
				display_name = str(horn.name)
				break
		var is_fitted := Career.equipped_horn_ids.has(horn_id)
		var owned_label := Label.new()
		var ownership_note := "PURCHASED" if Career.owned_accessories.has("horn_" + horn_id) else "INCLUDED WITH TRUCK"
		owned_label.text = "✓ %s • %s%s" % [display_name, ownership_note, " • FITTED" if is_fitted else " • IN BUCKET"]
		parent.add_child(owned_label)

	var shop_heading := Label.new()
	shop_heading.text = "HORN SHOP • 20 PREMIUM HORNS"
	parent.add_child(shop_heading)
	for item in catalog:
		var horn_id := str(item.id)
		var price := int(item.price)
		if price <= 0 or Career.is_horn_owned(horn_id):
			continue
		var button := Button.new()
		button.text = "%s  •  ₹%d" % [str(item.name), price]
		button.custom_minimum_size.y = 54.0
		button.pressed.connect(_purchase_or_fit_horn.bind(horn_id, price))
		parent.add_child(button)

func _edit_horn_slot(selected_index: int, slot_index: int, picker: OptionButton) -> void:
	if selected_index <= 0:
		status_label.text = "Five horn slots must each contain an owned horn."
		_open_garage()
		return
	var horn_id := str(picker.get_item_metadata(selected_index))
	if not Career.equip_horn_to_slot(slot_index, horn_id):
		status_label.text = "That horn is already fitted in another slot."
	else:
		status_label.text = "Horn slot %d updated." % (slot_index + 1)
	_open_garage()

func _set_active_horn_slot(slot_index: int) -> void:
	if Career.set_active_horn_slot(slot_index):
		status_label.text = "Active horn: slot %d." % (slot_index + 1)
	else:
		status_label.text = "This horn slot is empty."
	_open_garage()

func _purchase_or_fit_horn(horn_id: String, price: int) -> void:
	if Career.is_horn_owned(horn_id):
		status_label.text = "Horn already exists in your bucket."
	elif Career.buy_horn(horn_id, price):
		status_label.text = "Purchased %s. Edit a loadout slot to fit it." % horn_id
	else:
		status_label.text = "Horn purchase failed: insufficient cash or invalid price."
	_open_garage()

func _add_garage_accessory_section(parent: VBoxContainer) -> void:
	var heading := Label.new()
	heading.text = "TRUCK ACCESSORIES & LIGHTING"
	heading.theme_type_variation = &"SectionLabel"
	parent.add_child(heading)
	for item in ACCESSORY_CATALOG:
		var accessory_id := str(item.id)
		var owned := Career.owned_accessories.has(accessory_id)
		var button := Button.new()
		button.text = "%s  •  ₹%d%s" % [str(item.name), int(item.price), " • INSTALLED" if owned else ""]
		button.disabled = owned
		button.custom_minimum_size.y = 56.0
		button.pressed.connect(_purchase_accessory.bind(accessory_id, int(item.price), true))
		parent.add_child(button)

func _add_service_button(parent: VBoxContainer, caption: String, service_id: String, cost: int) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.y = 58.0
	button.pressed.connect(_perform_garage_service.bind(service_id, cost))
	parent.add_child(button)

func _perform_garage_service(service_id: String, cost: int) -> void:
	if not Career.pay_maintenance(cost):
		status_label.text = "Service unavailable: insufficient cash."
		return
	match service_id:
		"oil":
			GameSave.oil_condition = 100.0
			GameSave.engine_wear = maxf(0.0, GameSave.engine_wear - 12.0)
		"brakes":
			GameSave.brake_wear = 0.0
		"tyres":
			GameSave.tyre_wear = 0.0
		"engine":
			GameSave.engine_wear = maxf(0.0, GameSave.engine_wear - 55.0)
			GameSave.oil_condition = 100.0
			GameSave.collision_damage = 0.0
		"gearbox":
			GameSave.transmission_condition = 100.0
		"suspension":
			GameSave.suspension_condition = 100.0
	GameSave.save_game()
	Career.save_career()
	status_label.text = "Garage service completed: %s." % service_id
	_open_garage()


func _confirm_sell_truck(truck_id: String) -> void:
	if not Career.active_trip.is_empty():
		status_label.text = "Finish the active delivery before selling a truck."
		return
	if truck_id == Career.selected_truck or Career.owned_trucks.size() <= 1:
		status_label.text = "Select another truck first; keep at least one truck."
		return
	pending_sale_truck_id = truck_id
	var profile: Dictionary = Career.TRUCK_PROFILES.get(truck_id, {})
	var resale := int(round(float(profile.get("price", 0)) * 0.55))
	var dialog := ConfirmationDialog.new()
	dialog.title = "Confirm truck sale"
	dialog.dialog_text = "Sell %s for ₹%d? This cannot be undone." % [str(profile.get("name", truck_id)), resale]
	add_child(dialog)
	dialog.confirmed.connect(_execute_truck_sale)
	dialog.canceled.connect(func() -> void: pending_sale_truck_id = "")
	dialog.close_requested.connect(func() -> void: pending_sale_truck_id = "")
	dialog.confirmed.connect(dialog.queue_free)
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered(Vector2i(420, 180))

func _execute_truck_sale() -> void:
	var truck_id := pending_sale_truck_id
	pending_sale_truck_id = ""
	if truck_id.is_empty():
		return
	var resale := Career.sell_truck(truck_id)
	if resale <= 0:
		status_label.text = "Truck sale failed: it may be selected or assigned to a driver."
	else:
		status_label.text = "Truck sold for ₹%d." % resale
	_open_garage()

func _select_owned_truck(truck_id: String) -> void:
	if not Career.active_trip.is_empty():
		status_label.text = "Finish the active delivery before changing trucks."
		return
	if Career.select_truck(truck_id):
		status_label.text = "Selected: %s" % str(Career.get_selected_truck_profile().get("name", truck_id))
		_open_garage()

func _open_shop() -> void:
	var list := _clear_content("SHOP • TRUCKS & ACCESSORIES")
	var balance := Label.new()
	balance.text = "AVAILABLE CASH: ₹%d" % Career.balance
	list.add_child(balance)
	var heading := Label.new()
	heading.text = "TRUCK DEALERSHIP"
	heading.theme_type_variation = &"SectionLabel"
	list.add_child(heading)
	for truck_id in Career.TRUCK_PROFILES.keys():
		if truck_id in Career.owned_trucks:
			continue
		var profile: Dictionary = Career.TRUCK_PROFILES[truck_id]
		var button := Button.new()
		button.text = "%s  •  ₹%d\nClass %s • %.1f t • %d kW • %d km/h" % [str(profile.get("name", truck_id)), int(profile.get("price", 0)), str(profile.get("category", "D")), float(profile.get("capacity_kg", 0.0)) / 1000.0, int(profile.get("power_kw", 0)), int(profile.get("max_speed_kmh", 0))]
		button.custom_minimum_size.y = 74.0
		button.pressed.connect(_purchase_truck.bind(truck_id))
		list.add_child(button)
	var accessories_heading := Label.new()
	accessories_heading.text = "ACCESSORIES"
	accessories_heading.theme_type_variation = &"SectionLabel"
	list.add_child(accessories_heading)
	var accessories := [
		["premium_tires", "Premium tyres", 32000],
		["led_headlights", "LED headlights", 12000],
		["front_bullbar", "Front bull bar", 8000],
		["roof_accessory_bar", "Roof accessory bar", 6000],
		["mirror_upgrade", "Mirror upgrade", 4000]
	]
	for item in accessories:
		var accessory_id := str(item[0])
		var button := Button.new()
		button.text = "%s  •  ₹%d%s" % [str(item[1]), int(item[2]), "  •  OWNED" if accessory_id in Career.owned_accessories else ""]
		button.disabled = accessory_id in Career.owned_accessories
		button.custom_minimum_size.y = 62.0
		button.pressed.connect(_purchase_accessory.bind(accessory_id, int(item[2])))
		list.add_child(button)

func _purchase_truck(truck_id: String) -> void:
	if not Career.active_trip.is_empty():
		status_label.text = "Complete the current delivery before buying/selecting another truck."
		return
	var profile: Dictionary = Career.TRUCK_PROFILES.get(truck_id, {})
	var price := int(profile.get("price", -1))
	if profile.is_empty() or not Career.buy_truck(truck_id, price):
		status_label.text = "Purchase failed: check cash or ownership."
	else:
		status_label.text = "Purchased %s." % str(profile.get("name", truck_id))
		_open_shop()

func _purchase_accessory(accessory_id: String, price: int, return_to_garage: bool = false) -> void:
	if Career.install_accessory(accessory_id, price):
		status_label.text = "Accessory purchased: %s." % accessory_id
	else:
		status_label.text = "Purchase failed: check cash or ownership."
	if return_to_garage:
		_open_garage()
	else:
		_open_shop()

func _open_settings() -> void:
	var list := _clear_content("SETTINGS")
	var quality_label := Label.new()
	quality_label.text = "GRAPHICS QUALITY"
	list.add_child(quality_label)
	var quality := OptionButton.new()
	for value in ["LOW", "MEDIUM", "HIGH", "ULTRA"]:
		quality.add_item(value)
	quality.select(maxi(0, ["LOW", "MEDIUM", "HIGH", "ULTRA"].find(GameSettings.graphics_quality)))
	quality.item_selected.connect(func(index: int) -> void: GameSettings.set_graphics_quality(["LOW", "MEDIUM", "HIGH", "ULTRA"][index]))
	list.add_child(quality)
	var fps_label := Label.new()
	fps_label.text = "FRAME RATE LIMIT"
	list.add_child(fps_label)
	var fps := OptionButton.new()
	fps.add_item("30 FPS")
	fps.add_item("60 FPS")
	fps.select(1 if GameSettings.target_fps >= 60 else 0)
	fps.item_selected.connect(func(index: int) -> void: GameSettings.set_target_fps(60 if index == 1 else 30))
	list.add_child(fps)
	var volume_title := Label.new()
	volume_title.text = "MASTER VOLUME"
	list.add_child(volume_title)
	master_volume_slider = HSlider.new()
	master_volume_slider.min_value = 0.0
	master_volume_slider.max_value = 1.0
	master_volume_slider.step = 0.05
	master_volume_slider.value = GameSettings.master_volume
	master_volume_slider.value_changed.connect(_on_volume_changed)
	list.add_child(master_volume_slider)
	master_volume_label = Label.new()
	master_volume_label.text = "%d%%" % int(GameSettings.master_volume * 100.0)
	list.add_child(master_volume_label)
	var ui_scale_title := Label.new()
	ui_scale_title.text = "UI SIZE"
	list.add_child(ui_scale_title)
	var ui_scale := HSlider.new()
	ui_scale.min_value = 0.85
	ui_scale.max_value = 1.35
	ui_scale.step = 0.05
	ui_scale.value = GameSettings.ui_scale
	ui_scale.value_changed.connect(func(value: float) -> void:
		GameSettings.set_ui_scale(value)
		overlay.scale = Vector2.ONE * value
	)
	list.add_child(ui_scale)
	var ui_scale_value := Label.new()
	ui_scale_value.text = "%d%%" % int(GameSettings.ui_scale * 100.0)
	ui_scale.value_changed.connect(func(value: float) -> void:
		ui_scale_value.text = "%d%%" % int(value * 100.0)
	)
	list.add_child(ui_scale_value)
	var controls_title := Label.new()
	controls_title.text = "CONTROL REMAPPING"
	controls_title.theme_type_variation = &"SectionLabel"
	list.add_child(controls_title)
	var actions := OptionButton.new()
	var action_names: Array[String] = []
	for action_variant in InputMap.get_actions():
		var action_name := str(action_variant)
		if action_name.begins_with("ui_"):
			continue
		if InputMap.action_get_events(action_name).is_empty():
			continue
		action_names.append(action_name)
	action_names.sort()
	for action_name in action_names:
		actions.add_item(action_name)
	list.add_child(actions)
	var capture_button := Button.new()
	capture_button.text = "CHANGE SELECTED KEY"
	capture_button.pressed.connect(func() -> void:
		if actions.item_count <= 0:
			return
		listening_action = actions.get_item_text(actions.selected)
		binding_capture_label.text = "Press a key for: %s (Esc cancels)" % listening_action
	)
	list.add_child(capture_button)
	binding_capture_label = Label.new()
	binding_capture_label.text = "Select an action, then choose CHANGE SELECTED KEY."
	binding_capture_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	list.add_child(binding_capture_label)
	var reset_controls := Button.new()
	reset_controls.text = "RESET ALL CONTROLS TO DEFAULT"
	reset_controls.pressed.connect(func() -> void:
		listening_action = ""
		GameSettings.reset_all_input_bindings()
		binding_capture_label.text = "Default project controls restored."
	)
	list.add_child(reset_controls)
	var note := Label.new()
	note.text = "Changes are saved locally. Graphics presets adjust 3D render scale, shadows, effects and anti-aliasing."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	list.add_child(note)

func _unhandled_key_input(event: InputEvent) -> void:
	if listening_action.is_empty() or not event is InputEventKey:
		return
	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return
	if key_event.keycode == KEY_ESCAPE:
		listening_action = ""
		if is_instance_valid(binding_capture_label):
			binding_capture_label.text = "Key change cancelled."
		get_viewport().set_input_as_handled()
		return
	var replacement := InputEventKey.new()
	replacement.keycode = key_event.keycode
	replacement.physical_keycode = key_event.physical_keycode
	replacement.shift_pressed = key_event.shift_pressed
	replacement.alt_pressed = key_event.alt_pressed
	replacement.ctrl_pressed = key_event.ctrl_pressed
	replacement.meta_pressed = key_event.meta_pressed
	var action := listening_action
	listening_action = ""
	if GameSettings.set_input_binding(action, replacement):
		if is_instance_valid(binding_capture_label):
			binding_capture_label.text = "%s updated. Saved locally." % action
	else:
		if is_instance_valid(binding_capture_label):
			binding_capture_label.text = "Could not update %s." % action
	get_viewport().set_input_as_handled()

func _on_volume_changed(value: float) -> void:
	GameSettings.set_master_volume(value)
	if is_instance_valid(master_volume_label):
		master_volume_label.text = "%d%%" % int(value * 100.0)


func _open_cloud_account() -> void:
	var list := _clear_content("CLOUD ACCOUNT")
	var description := Label.new()
	description.text = "Internet is needed only to create an account or sign in and to sync cloud saves. After sign-in, you can play offline; career progress and balance save locally and sync when internet is available again."
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	list.add_child(description)
	var email_input := LineEdit.new()
	email_input.placeholder_text = "Email address"
	email_input.custom_minimum_size.y = 56.0
	list.add_child(email_input)
	var password_input := LineEdit.new()
	password_input.placeholder_text = "Password (8+ characters)"
	password_input.secret = true
	password_input.custom_minimum_size.y = 56.0
	list.add_child(password_input)
	var info := Label.new()
	info.text = "Not signed in. Local save is active."
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	list.add_child(info)
	var sign_in_button := Button.new()
	sign_in_button.text = "SIGN IN"
	sign_in_button.custom_minimum_size.y = 58.0
	sign_in_button.pressed.connect(func() -> void: _cloud_sign_in(email_input, password_input, info))
	list.add_child(sign_in_button)
	var sign_up_button := Button.new()
	sign_up_button.text = "CREATE ACCOUNT"
	sign_up_button.custom_minimum_size.y = 58.0
	sign_up_button.pressed.connect(func() -> void: _cloud_sign_up(email_input, password_input, info))
	list.add_child(sign_up_button)
	var sync_button := Button.new()
	sync_button.text = "SYNC SAVE NOW"
	sync_button.custom_minimum_size.y = 58.0
	sync_button.disabled = not SupabaseClient.is_signed_in()
	sync_button.pressed.connect(func() -> void: _cloud_sync(info))
	list.add_child(sync_button)
	var sign_out_button := Button.new()
	sign_out_button.text = "SIGN OUT"
	sign_out_button.custom_minimum_size.y = 58.0
	sign_out_button.disabled = not SupabaseClient.is_signed_in()
	sign_out_button.pressed.connect(func() -> void: _cloud_sign_out(info, sync_button, sign_out_button))
	list.add_child(sign_out_button)
	if SupabaseClient.is_signed_in():
		info.text = "Signed in: %s" % SupabaseClient.user_email

func _cloud_sign_in(email_input: LineEdit, password_input: LineEdit, info: Label) -> void:
	info.text = "Signing in…"
	var ok: bool = await SupabaseClient.sign_in(email_input.text, password_input.text)
	if ok:
		_open_cloud_account()
	elif is_instance_valid(info):
		info.text = SupabaseClient.last_status

func _cloud_sign_up(email_input: LineEdit, password_input: LineEdit, info: Label) -> void:
	info.text = "Creating account…"
	var ok: bool = await SupabaseClient.sign_up(email_input.text, password_input.text)
	if ok and SupabaseClient.is_signed_in():
		_open_cloud_account()
	elif is_instance_valid(info):
		info.text = SupabaseClient.last_status

func _cloud_sync(info: Label) -> void:
	info.text = "Syncing save…"
	await SupabaseClient.sync_save()
	if is_instance_valid(info):
		info.text = SupabaseClient.last_status

func _cloud_sign_out(info: Label, sync_button: Button, sign_out_button: Button) -> void:
	if is_instance_valid(info):
		info.text = "Saving latest career data before sign out…"
	await SupabaseClient.sign_out()
	var still_signed_in := SupabaseClient.is_signed_in()
	if is_instance_valid(info):
		info.text = SupabaseClient.last_status
	if is_instance_valid(sync_button):
		sync_button.disabled = not still_signed_in
	if is_instance_valid(sign_out_button):
		sign_out_button.disabled = not still_signed_in
