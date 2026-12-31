extends Node3D

const WALK_SPEED := 4.0
const MOUSE_SENSITIVITY := 0.0022

var player: CharacterBody3D
var camera: Camera3D
var pitch := 0.0
var status_label: Label

func _ready() -> void:
	_build_room()
	_build_player()
	_build_ui()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		player.rotate_y(-event.relative.x * MOUSE_SENSITIVITY)
		pitch = clampf(pitch - event.relative.y * MOUSE_SENSITIVITY, -1.25, 1.25)
		camera.rotation.x = pitch

func _physics_process(delta: float) -> void:
	if player == null:
		return
	var input_dir := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
	)
	var direction := (player.transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()
	player.velocity.x = direction.x * WALK_SPEED
	player.velocity.z = direction.z * WALK_SPEED
	if not player.is_on_floor():
		player.velocity.y -= 18.0 * delta
	else:
		player.velocity.y = 0.0
	player.move_and_slide()

func _build_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	player.position = Vector3(0, 1.0, 3.0)
	add_child(player)
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.height = 1.8
	capsule.radius = 0.32
	collision.shape = capsule
	player.add_child(collision)
	camera = Camera3D.new()
	camera.position = Vector3(0, 0.62, 0)
	camera.current = true
	player.add_child(camera)
	var light := SpotLight3D.new()
	light.name = "Flashlight"
	light.position = Vector3(0, -0.08, -0.12)
	light.rotation.x = -0.08
	light.light_energy = 3.2
	light.spot_range = 17.0
	light.spot_angle = 38.0
	light.shadow_enabled = true
	camera.add_child(light)

func _build_room() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.008, 0.009, 0.016)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.12, 0.13, 0.17)
	env.ambient_light_energy = 0.22
	world.environment = env
	add_child(world)
	_add_box("Floor", Vector3(0, -0.15, 0), Vector3(12, 0.3, 12), Color(0.12, 0.11, 0.10))
	_add_box("Ceiling", Vector3(0, 3.2, 0), Vector3(12, 0.25, 12), Color(0.07, 0.07, 0.08))
	_add_box("BackWall", Vector3(0, 1.5, -6), Vector3(12, 3.2, 0.25), Color(0.15, 0.13, 0.12))
	_add_box("FrontWall", Vector3(0, 1.5, 6), Vector3(12, 3.2, 0.25), Color(0.13, 0.12, 0.12))
	_add_box("LeftWall", Vector3(-6, 1.5, 0), Vector3(0.25, 3.2, 12), Color(0.12, 0.11, 0.12))
	_add_box("RightWall", Vector3(6, 1.5, 0), Vector3(0.25, 3.2, 12), Color(0.12, 0.11, 0.12))
	_add_box("Door", Vector3(0, 1.15, -5.82), Vector3(1.5, 2.3, 0.12), Color(0.07, 0.035, 0.025))
	_add_box("OldTable", Vector3(2.5, 0.65, -1.8), Vector3(1.8, 0.12, 0.9), Color(0.10, 0.055, 0.03))
	_add_box("TableLeg1", Vector3(1.8, 0.3, -1.45), Vector3(0.12, 0.6, 0.12), Color(0.07, 0.04, 0.025))
	_add_box("TableLeg2", Vector3(3.2, 0.3, -1.45), Vector3(0.12, 0.6, 0.12), Color(0.07, 0.04, 0.025))
	var red_light := OmniLight3D.new()
	red_light.position = Vector3(-3.5, 2.6, -3.5)
	red_light.light_color = Color(0.45, 0.035, 0.025)
	red_light.light_energy = 0.55
	red_light.omni_range = 5.0
	add_child(red_light)

func _add_box(box_name: String, pos: Vector3, size: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	body.name = box_name
	body.position = pos
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.95
	mesh.material_override = material
	body.add_child(mesh)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	add_child(body)

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := Label.new()
	panel.text = "HOUSE HORROR  |  ПРОТОТИП\nWASD — движение   Мышь — обзор   ESC — отпустить курсор"
	panel.position = Vector2(22, 18)
	panel.add_theme_color_override("font_color", Color(0.78, 0.82, 0.9))
	panel.add_theme_font_size_override("font_size", 18)
	layer.add_child(panel)
	status_label = Label.new()
	status_label.text = "Найди выход..."
	status_label.position = Vector2(22, 88)
	status_label.add_theme_color_override("font_color", Color(0.9, 0.25, 0.2))
	status_label.add_theme_font_size_override("font_size", 22)
	layer.add_child(status_label)
