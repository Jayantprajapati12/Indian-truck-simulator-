extends Node3D

# First milestone: lightweight 3D road and placeholder truck.
# This is a prototype scaffold, not the finished simulator.

var truck: CharacterBody3D
var camera: Camera3D
var speed := 0.0
var steering := 0.0
var hud: Label

const MAX_SPEED := 34.0
const ACCELERATION := 12.0
const BRAKING := 22.0
const STEERING_RATE := 1.7

func _ready() -> void:
	_setup_input()
	_build_world()
	_build_truck()
	_build_camera()
	_build_hud()

func _setup_input() -> void:
	_add_key_action("accelerate", KEY_W)
	_add_key_action("accelerate", KEY_UP)
	_add_key_action("brake", KEY_S)
	_add_key_action("brake", KEY_DOWN)
	_add_key_action("steer_left", KEY_A)
	_add_key_action("steer_left", KEY_LEFT)
	_add_key_action("steer_right", KEY_D)
	_add_key_action("steer_right", KEY_RIGHT)

func _add_key_action(action_name: String, key: Key) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	var event := InputEventKey.new()
	event.physical_keycode = key
	InputMap.action_add_event(action_name, event)

func _build_world() -> void:
	var world_environment := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = Sky.new()
	environment.sky.sky_material = ProceduralSkyMaterial.new()
	world_environment.environment = environment
	add_child(world_environment)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -25.0, 0.0)
	sun.light_energy = 1.0
	add_child(sun)

	var road := MeshInstance3D.new()
	var road_mesh := BoxMesh.new()
	road_mesh.size = Vector3(9.0, 0.18, 240.0)
	road.mesh = road_mesh
	road.position = Vector3(0.0, -0.12, -90.0)
	road.material_override = _material(Color(0.12, 0.13, 0.14))
	add_child(road)

	for side in [-1.0, 1.0]:
		var shoulder := MeshInstance3D.new()
		var shoulder_mesh := BoxMesh.new()
		shoulder_mesh.size = Vector3(18.0, 0.1, 240.0)
		shoulder.mesh = shoulder_mesh
		shoulder.position = Vector3(side * 13.5, -0.22, -90.0)
		shoulder.material_override = _material(Color(0.25, 0.42, 0.20))
		add_child(shoulder)

	for z in range(0, -210, -12):
		var marker := MeshInstance3D.new()
		var marker_mesh := BoxMesh.new()
		marker_mesh.size = Vector3(0.12, 0.025, 5.0)
		marker.mesh = marker_mesh
		marker.position = Vector3(0.0, -0.015, float(z))
		marker.material_override = _material(Color(0.9, 0.9, 0.82))
		add_child(marker)

func _build_truck() -> void:
	truck = CharacterBody3D.new()
	truck.position = Vector3(0.0, 0.8, 5.0)
	add_child(truck)

	var chassis := MeshInstance3D.new()
	var chassis_mesh := BoxMesh.new()
	chassis_mesh.size = Vector3(2.2, 0.65, 4.2)
	chassis.mesh = chassis_mesh
	chassis.position = Vector3(0.0, 0.0, 0.0)
	chassis.material_override = _material(Color(0.72, 0.16, 0.08))
	truck.add_child(chassis)

	var cabin := MeshInstance3D.new()
	var cabin_mesh := BoxMesh.new()
	cabin_mesh.size = Vector3(2.0, 1.45, 1.65)
	cabin.mesh = cabin_mesh
	cabin.position = Vector3(0.0, 0.95, -0.75)
	cabin.material_override = _material(Color(0.82, 0.78, 0.62))
	truck.add_child(cabin)

	for x in [-1.12, 1.12]:
		for z in [-1.35, 1.35]:
			var wheel := MeshInstance3D.new()
			var wheel_mesh := CylinderMesh.new()
			wheel_mesh.top_radius = 0.48
			wheel_mesh.bottom_radius = 0.48
			wheel_mesh.height = 0.28
			wheel.mesh = wheel_mesh
			wheel.rotation_degrees.z = 90.0
			wheel.position = Vector3(x, -0.28, z)
			wheel.material_override = _material(Color(0.07, 0.07, 0.07))
			truck.add_child(wheel)

func _build_camera() -> void:
	camera = Camera3D.new()
	camera.position = Vector3(0.0, 5.5, 11.5)
	camera.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
	camera.current = true
	truck.add_child(camera)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Label.new()
	hud.position = Vector2(18, 18)
	hud.add_theme_font_size_override("font_size", 22)
	hud.add_theme_color_override("font_color", Color.WHITE)
	layer.add_child(hud)

func _material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	return mat

func _physics_process(delta: float) -> void:
	if not is_instance_valid(truck):
		return

	if Input.is_action_pressed("accelerate"):
		speed = move_toward(speed, MAX_SPEED, ACCELERATION * delta)
	elif Input.is_action_pressed("brake"):
		speed = move_toward(speed, 0.0, BRAKING * delta)
	else:
		speed = move_toward(speed, 0.0, 2.0 * delta)

	var steer_input := Input.get_axis("steer_left", "steer_right")
	steering = move_toward(steering, steer_input, STEERING_RATE * delta)

	truck.rotation.y -= steering * delta * clamp(speed / 12.0, 0.0, 1.0)
	var forward := -truck.global_transform.basis.z
	truck.velocity = forward * speed
	truck.velocity.y = 0.0
	truck.move_and_slide()

	hud.text = "INDIAN TRUCK SIMULATOR  |  Speed: %d km/h\nW/↑ Accelerate   S/↓ Brake   A/D/←/→ Steer" % int(speed * 3.6)
