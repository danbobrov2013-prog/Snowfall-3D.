extends Node3D

const WALK_SPEED := 4.0
const MOUSE_SENSITIVITY := 0.0022

var player: CharacterBody3D
var camera: Camera3D
var pitch := 0.0
var status_label: Label
var mobile_move := Vector2.ZERO
var look_touch_id := -1
var last_look_position := Vector2.ZERO

func _ready() -> void:
	_build_room()
	_build_player()
	_build_ui()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and event.position.x > get_viewport().get_visible_rect().size.x * 0.42:
			look_touch_id = event.index
			last_look_position = event.position
		elif not event.pressed and event.index == look_touch_id:
			look_touch_id = -1
	elif event is InputEventScreenDrag and event.index == look_touch_id:
		var delta := event.position - last_look_position
		last_look_position = event.position
		player.rotate_y(-delta.x * MOUSE_SENSITIVITY * 1.7)
		pitch = clampf(pitch - delta.y * MOUSE_SENSITIVITY * 1.7, -1.25, 1.25)
		camera.rotation.x = pitch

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
	) + mobile_move
	input_dir = input_dir.limit_length(1.0)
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
	_add_mobile_button(layer, "↑", Vector2(112, -158), "move_forward")
	_add_mobile_button(layer, "↓", Vector2(112, -48), "move_back")
	_add_mobile_button(layer, "←", Vector2(54, -103), "move_left")
	_add_mobile_button(layer, "→", Vector2(170, -103), "move_right")
	var hint := Label.new()
	hint.text = "ТЕЛЕФОН: кнопки слева — ходьба, проводи пальцем справа — обзор"
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	hint.position.y = -34
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_color_override("font_color", Color(0.65, 0.68, 0.74))
	layer.add_child(hint)

func _add_mobile_button(layer: CanvasLayer, caption: String, offset: Vector2, action: String) -> void:
	var button := Button.new()
	button.text = caption
	button.size = Vector2(54, 54)
	button.position = Vector2(28, get_viewport().get_visible_rect().size.y - 220) + offset
	button.add_theme_font_size_override("font_size", 25)
	button.modulate = Color(1, 1, 1, 0.72)
	button.button_down.connect(_set_mobile_action.bind(action, true))
	button.button_up.connect(_set_mobile_action.bind(action, false))
	layer.add_child(button)

func _set_mobile_action(action: String, pressed: bool) -> void:
	match action:
		"move_forward": mobile_move.y = -1.0 if pressed else 0.0
		"move_back": mobile_move.y = 1.0 if pressed else 0.0
		"move_left": mobile_move.x = -1.0 if pressed else 0.0
		"move_right": mobile_move.x = 1.0 if pressed else 0.0
