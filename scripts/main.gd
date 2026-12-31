extends Node3D

const CRYSTAL_COUNT := 5
const WORLD_SIZE := 46.0

var player: CharacterBody3D
var camera_pivot: Node3D
var camera: Camera3D
var joystick_vector := Vector2.ZERO
var joystick_touch := -1
var look_touch := -1
var last_look := Vector2.ZERO
var yaw := 0.0
var pitch := -0.18
var collected := 0
var crystal_nodes: Array[Node3D] = []
var hud_label: Label
var message_label: Label
var jump_requested := false

func _ready() -> void:
	_build_world()
	_build_player()
	_build_hud()
	_build_touch_controls()
	_update_hud()

func _process(delta: float) -> void:
	for crystal in crystal_nodes:
		if is_instance_valid(crystal):
			crystal.rotate_y(delta * 1.2)
			crystal.position.y = 1.25 + sin(Time.get_ticks_msec() * 0.002 + crystal.position.x) * 0.12
	if camera_pivot:
		camera_pivot.rotation.y = yaw
		camera.rotation.x = pitch

func _physics_process(delta: float) -> void:
	if not player:
		return
	var input_dir := joystick_vector
	if input_dir.length() < 0.12:
		input_dir = Vector2(float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A)), float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W))).limit_length(1.0)
	var direction := (camera_pivot.global_basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	direction.y = 0
	direction = direction.normalized()
	var speed := 6.0
	if direction.length() > 0.1:
		player.velocity.x = direction.x * speed
		player.velocity.z = direction.z * speed
	else:
		player.velocity.x = move_toward(player.velocity.x, 0.0, speed * 5.0 * delta)
		player.velocity.z = move_toward(player.velocity.z, 0.0, speed * 5.0 * delta)
	if not player.is_on_floor():
		player.velocity.y -= 20.0 * delta
	elif jump_requested or Input.is_key_pressed(KEY_SPACE):
		player.velocity.y = 7.0
	jump_requested = false
	player.move_and_slide()
	_check_crystal_pickups()

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x < get_viewport().size.x * 0.48 and joystick_touch == -1:
				joystick_touch = event.index
			elif look_touch == -1:
				look_touch = event.index
				last_look = event.position
		else:
			if event.index == joystick_touch:
				joystick_touch = -1
				joystick_vector = Vector2.ZERO
			if event.index == look_touch:
				look_touch = -1
	elif event is InputEventScreenDrag:
		if event.index == joystick_touch:
			var center := Vector2(115, get_viewport().size.y - 125)
			joystick_vector = ((event.position - center) / 78.0).limit_length(1.0)
		elif event.index == look_touch:
			var motion: Vector2 = event.position - last_look
			yaw -= motion.x * 0.006
			pitch = clamp(pitch - motion.y * 0.004, -0.85, 0.35)
			last_look = event.position

func _build_world() -> void:
	var env := WorldEnvironment.new()
	var world_env := Environment.new()
	world_env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.20, 0.36, 0.55)
	sky_mat.sky_horizon_color = Color(0.72, 0.83, 0.91)
	sky_mat.ground_bottom_color = Color(0.30, 0.38, 0.45)
	sky_mat.ground_horizon_color = Color(0.72, 0.83, 0.91)
	sky.sky_material = sky_mat
	world_env.sky = sky
	world_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world_env.ambient_light_color = Color(0.68, 0.78, 0.90)
	world_env.ambient_light_energy = 0.8
	world_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = world_env
	add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_color = Color(0.78, 0.87, 1.0)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	add_child(sun)

	var ground := StaticBody3D.new()
	ground.name = "SnowGround"
	add_child(ground)
	var mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(WORLD_SIZE, WORLD_SIZE)
	mesh.mesh = plane
	var snow := StandardMaterial3D.new()
	snow.albedo_color = Color(0.83, 0.90, 0.96)
	snow.roughness = 0.95
	mesh.material_override = snow
	ground.add_child(mesh)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(WORLD_SIZE, 0.5, WORLD_SIZE)
	collision.shape = shape
	collision.position.y = -0.25
	ground.add_child(collision)

	for i in range(42):
		var x := randf_range(-21, 21)
		var z := randf_range(-21, 21)
		if Vector2(x, z).length() < 5.5:
			continue
		_create_tree(Vector3(x, 0, z), randf_range(0.8, 1.35))
	_create_cabin(Vector3(0, 0, -8))
	_create_pond(Vector3(8, 0.03, 4))
	for i in range(CRYSTAL_COUNT):
		var angle := TAU * float(i) / CRYSTAL_COUNT
		var pos := Vector3(cos(angle) * 9.0, 1.25, sin(angle) * 9.0)
		_create_crystal(pos)
	_create_snow_particles()

func _create_tree(pos: Vector3, scale_factor: float) -> void:
	var tree := Node3D.new()
	tree.position = pos
	tree.scale = Vector3.ONE * scale_factor
	add_child(tree)
	var trunk := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.18
	cylinder.bottom_radius = 0.25
	cylinder.height = 1.4
	trunk.mesh = cylinder
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.24, 0.16, 0.12)
	trunk.material_override = wood
	trunk.position.y = 0.7
	tree.add_child(trunk)
	for layer in range(3):
		var crown := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 1.25 - layer * 0.22
		cone.height = 2.0
		crown.mesh = cone
		var green := StandardMaterial3D.new()
		green.albedo_color = Color(0.055, 0.20 + layer * 0.025, 0.16)
		crown.material_override = green
		crown.position.y = 1.55 + layer * 0.9
		tree.add_child(crown)
		var snow_cap := MeshInstance3D.new()
		var cap := CylinderMesh.new()
		cap.top_radius = 0.0
		cap.bottom_radius = 1.12 - layer * 0.22
		cap.height = 0.24
		snow_cap.mesh = cap
		var white := StandardMaterial3D.new()
		white.albedo_color = Color(0.91, 0.96, 1.0)
		snow_cap.material_override = white
		snow_cap.position.y = 2.42 + layer * 0.9
		tree.add_child(snow_cap)

func _create_cabin(pos: Vector3) -> void:
	var cabin := Node3D.new()
	cabin.position = pos
	add_child(cabin)
	var body := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(5.0, 3.0, 4.0)
	body.mesh = box
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.30, 0.18, 0.12)
	body.material_override = wood
	body.position.y = 1.5
	cabin.add_child(body)
	var roof := MeshInstance3D.new()
	var roof_mesh := PrismMesh.new()
	roof_mesh.size = Vector3(5.8, 1.5, 4.8)
	roof.mesh = roof_mesh
	var roof_mat := StandardMaterial3D.new()
	roof_mat.albedo_color = Color(0.78, 0.86, 0.92)
	roof.material_override = roof_mat
	roof.position = Vector3(0, 3.45, 0)
	cabin.add_child(roof)
	var door := MeshInstance3D.new()
	var door_mesh := BoxMesh.new()
	door_mesh.size = Vector3(1.0, 2.1, 0.12)
	door.mesh = door_mesh
	var door_mat := StandardMaterial3D.new()
	door_mat.albedo_color = Color(0.12, 0.075, 0.05)
	door.material_override = door_mat
	door.position = Vector3(0, 1.05, 2.06)
	cabin.add_child(door)
	var glow := OmniLight3D.new()
	glow.add_to_group("cabin_lights")
	glow.visible = false
	glow.position = Vector3(0, 2.2, 2.6)
	glow.light_color = Color(1.0, 0.62, 0.25)
	glow.light_energy = 1.8
	glow.omni_range = 7
	cabin.add_child(glow)

func _create_pond(pos: Vector3) -> void:
	var water := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 3.0
	mesh.bottom_radius = 3.0
	mesh.height = 0.08
	water.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.34, 0.62, 0.77)
	mat.metallic = 0.25
	mat.roughness = 0.2
	water.material_override = mat
	water.position = pos
	add_child(water)

func _create_crystal(pos: Vector3) -> void:
	var crystal := Node3D.new()
	crystal.position = pos
	add_child(crystal)
	var gem := MeshInstance3D.new()
	var mesh := PrismMesh.new()
	mesh.size = Vector3(0.75, 1.35, 0.75)
	gem.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.22, 0.88, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(0.10, 0.65, 1.0)
	mat.emission_energy_multiplier = 2.2
	gem.material_override = mat
	crystal.add_child(gem)
	var light := OmniLight3D.new()
	light.light_color = Color(0.15, 0.72, 1.0)
	light.light_energy = 1.2
	light.omni_range = 4
	crystal.add_child(light)
	crystal_nodes.append(crystal)

func _create_snow_particles() -> void:
	var particles := GPUParticles3D.new()
	particles.amount = 900
	particles.lifetime = 8.0
	particles.position = Vector3(0, 9, 0)
	particles.visibility_aabb = AABB(Vector3(-25, -10, -25), Vector3(50, 25, 50))
	var process := ParticleProcessMaterial.new()
	process.direction = Vector3(0.1, -1.0, 0.05)
	process.spread = 18.0
	process.initial_velocity_min = 0.7
	process.initial_velocity_max = 1.8
	process.gravity = Vector3(0, -0.35, 0)
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(22, 8, 22)
	particles.process_material = process
	var quad := QuadMesh.new()
	quad.size = Vector2(0.055, 0.055)
	var snow_mat := StandardMaterial3D.new()
	snow_mat.albedo_color = Color(1, 1, 1, 0.9)
	snow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	quad.material = snow_mat
	particles.draw_pass_1 = quad
	add_child(particles)

func _build_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	player.position = Vector3(0, 1.1, 5)
	add_child(player)
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.42
	capsule.height = 1.8
	collision.shape = capsule
	player.add_child(collision)
	var model := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.42
	mesh.height = 1.8
	model.mesh = mesh
	var coat := StandardMaterial3D.new()
	coat.albedo_color = Color(0.12, 0.30, 0.52)
	model.material_override = coat
	player.add_child(model)
	camera_pivot = Node3D.new()
	camera_pivot.position.y = 0.55
	player.add_child(camera_pivot)
	camera = Camera3D.new()
	camera.position = Vector3(0, 2.0, 6.5)
	camera.rotation.x = -0.18
	camera.current = true
	camera_pivot.add_child(camera)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(18, 16)
	panel.custom_minimum_size = Vector2(240, 54)
	layer.add_child(panel)
	hud_label = Label.new()
	hud_label.add_theme_font_size_override("font_size", 24)
	hud_label.text = "Кристаллы: 0 / 5"
	panel.add_child(hud_label)
	message_label = Label.new()
	message_label.position = Vector2(0, 76)
	message_label.size = Vector2(1280, 42)
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.add_theme_font_size_override("font_size", 27)
	message_label.add_theme_color_override("font_color", Color(0.72, 0.95, 1.0))
	layer.add_child(message_label)

func _build_touch_controls() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var jump := Button.new()
	jump.text = "ПРЫЖОК"
	jump.position = Vector2(1080, 575)
	jump.size = Vector2(155, 90)
	jump.add_theme_font_size_override("font_size", 22)
	jump.pressed.connect(func() -> void: jump_requested = true)
	layer.add_child(jump)
	var hint := Label.new()
	hint.text = "ЛЕВАЯ СТОРОНА — ДВИЖЕНИЕ     ПРАВАЯ — ОБЗОР"
	hint.position = Vector2(300, 660)
	hint.size = Vector2(680, 32)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 16)
	layer.add_child(hint)

func _check_crystal_pickups() -> void:
	for crystal in crystal_nodes:
		if is_instance_valid(crystal) and player.global_position.distance_to(crystal.global_position) < 1.55:
			crystal.queue_free()
			collected += 1
			_update_hud()
			if collected == CRYSTAL_COUNT:
				message_label.text = "Все кристаллы собраны! Домик зажёгся!"
				var lights := get_tree().get_nodes_in_group("cabin_lights")
				for light in lights:
					light.visible = true

func _update_hud() -> void:
	if hud_label:
		hud_label.text = "Кристаллы: %d / %d" % [collected, CRYSTAL_COUNT]
