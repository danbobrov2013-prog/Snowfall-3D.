extends Node3D

# Snowfall 3D — Winter Update 1
# Godot 4.3+, mobile-friendly procedural 3D scene.

const CRYSTAL_GOAL := 6
const BEACON_COST := 2
const GUARDIAN_MAX_HP := 4
const ROUND_TIME := 240.0
const ARENA := 15.0
const PLAYER_SPEED := 7.2
const SPRINT_SPEED := 10.0

var player: Node3D
var player_visual: Node3D
var cam: Camera3D
var gift: Node3D
var hud: Label
var message: Label
var balls: Array[Node3D] = []
var ball_velocities: Array[Vector3] = []
var snowflakes: CPUParticles3D

var score := 0
var lives := 3
var time_left := ROUND_TIME
var vertical_speed := 0.0
var invulnerable := 0.0
var game_over := false
var touch_id := -1
var touch_origin := Vector2.ZERO
var touch_vector := Vector2.ZERO
var move_direction := Vector2.ZERO
var gift_phase := 0.0
var combo := 0
var combo_timer := 0.0
var camera_target := Vector3.ZERO
var mobile_controls: Control
var camera_mode := 0 # 0 third-person, 1 first-person
var camera_yaw := 0.0
var camera_pitch := -0.12
var look_touch_id := -1
var crystals: Array[Node3D] = []
var snow_projectiles: Array[Node3D] = []
var projectile_velocities: Array[Vector3] = []
var crystals_broken := 0
var throw_cooldown := 0.0
var camera_button: Button
var pause_button: Button
var interaction_button: Button
var menu_overlay: ColorRect
var objective_hint: Label
var beacons: Array[Node3D] = []
var beacon_active: Array[bool] = []
var beacon_lights: Array[OmniLight3D] = []
var guardian: Node3D
var guardian_home := Vector3(0, 0, -12)
var guardian_hp := GUARDIAN_MAX_HP
var guardian_stun_timer := 0.0
var guardian_attack_cooldown := 0.0
var guardian_patrol_phase := 0.0
var crystals_collected := 0
var crystal_energy := 0
var beacons_activated := 0
var game_state := "menu"


func _ready() -> void:
	randomize()
	_build_environment()
	_build_world()
	_build_player()
	_build_beacons()
	_build_guardian()
	_build_camera()
	_build_snow()
	_build_hud()
	_restart_round(false)


func _process(delta: float) -> void:
	if game_state != "playing":
		return

	time_left = maxf(0.0, time_left - delta)
	invulnerable = maxf(0.0, invulnerable - delta)
	guardian_stun_timer = maxf(0.0, guardian_stun_timer - delta)
	guardian_attack_cooldown = maxf(0.0, guardian_attack_cooldown - delta)
	throw_cooldown = maxf(0.0, throw_cooldown - delta)

	_read_movement()
	_move_player(delta)
	_update_camera(delta)
	_update_crystals(delta)
	_update_guardian(delta)
	_update_snowballs(delta)
	_update_projectiles(delta)
	_update_hud()

	if time_left <= 0.0:
		_finish_round("Время вышло!")


func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.12, 0.24, 0.42)
	sky_material.sky_horizon_color = Color(0.64, 0.78, 0.91)
	sky_material.ground_bottom_color = Color(0.18, 0.25, 0.34)
	sky_material.ground_horizon_color = Color(0.64, 0.78, 0.91)
	sky.sky_material = sky_material
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.68, 0.79, 0.96)
	env.ambient_light_energy = 0.85
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.66, 0.77, 0.88)
	env.fog_density = 0.008
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_color = Color(0.78, 0.87, 1.0)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	add_child(sun)


func _build_world() -> void:
	# Broad snowy ground and a darker frozen lake.
	_add_part(self, _box(Vector3(64, 1, 64)), Color(0.86, 0.92, 0.98), Vector3(0, -0.55, 0))
	_build_mountains()
	_build_forest()
	_build_cabin(Vector3(-8.0, 0.0, -10.0))
	_build_frozen_lake(Vector3(8.5, 0.025, 6.5))
	_build_rocks_and_snowdrifts()
	_build_lanterns()


func _build_mountains() -> void:
	for i in range(13):
		var angle := TAU * float(i) / 13.0
		var distance := randf_range(25.0, 31.0)
		var height := randf_range(7.0, 13.0)
		var mountain := _add_part(self, _cone(randf_range(5.0, 8.0), height), Color(0.48, 0.62, 0.76), Vector3(cos(angle) * distance, height * 0.5 - 0.1, sin(angle) * distance))
		mountain.rotation.y = randf_range(0.0, TAU)
		_add_part(self, _cone(randf_range(2.2, 3.8), height * 0.28), Color(0.91, 0.96, 1.0), mountain.position + Vector3(0, height * 0.36, 0))


func _build_forest() -> void:
	for i in range(105):
		var angle := randf_range(0.0, TAU)
		var radius := randf_range(17.0, 25.0)
		var pos := Vector3(cos(angle) * radius, 0, sin(angle) * radius)
		if pos.distance_to(Vector3(-8, 0, -10)) < 5.0:
			continue
		if Vector2(pos.x - 8.5, pos.z - 6.5).length() < 5.0:
			continue
		_build_pine(pos, randf_range(0.72, 1.45))


func _build_pine(pos: Vector3, scale_factor: float) -> void:
	var pine := Node3D.new()
	pine.position = pos
	pine.scale = Vector3.ONE * scale_factor
	add_child(pine)
	_add_part(pine, _cylinder(0.18, 0.25, 1.45), Color(0.28, 0.17, 0.11), Vector3(0, 0.72, 0))
	for layer in range(3):
		var radius := 1.35 - float(layer) * 0.24
		var y := 1.45 + float(layer) * 0.88
		_add_part(pine, _cone(radius, 1.95), Color(0.045, 0.22 + float(layer) * 0.025, 0.16), Vector3(0, y, 0))
		_add_part(pine, _cone(radius * 0.88, 0.22), Color(0.91, 0.96, 1.0), Vector3(0, y + 0.88, 0))


func _build_cabin(pos: Vector3) -> void:
	var cabin := Node3D.new()
	cabin.position = pos
	add_child(cabin)
	_add_part(cabin, _box(Vector3(5.0, 3.0, 4.2)), Color(0.31, 0.18, 0.12), Vector3(0, 1.5, 0))
	_add_part(cabin, _box(Vector3(5.35, 0.18, 4.5)), Color(0.18, 0.11, 0.08), Vector3(0, 2.95, 0))
	var roof := _add_part(cabin, _prism(Vector3(5.8, 1.8, 5.0)), Color(0.83, 0.9, 0.97), Vector3(0, 3.65, 0))
	roof.rotation.z = PI
	_add_part(cabin, _box(Vector3(1.0, 2.0, 0.12)), Color(0.12, 0.075, 0.05), Vector3(0, 1.0, 2.12))
	for x in [-1.55, 1.55]:
		_add_part(cabin, _box(Vector3(0.8, 0.8, 0.12)), Color(0.22, 0.65, 0.86), Vector3(x, 2.0, 2.12))
		var window_light := OmniLight3D.new()
		window_light.position = Vector3(x, 2.0, 2.6)
		window_light.light_color = Color(1.0, 0.62, 0.28)
		window_light.light_energy = 0.65
		window_light.omni_range = 3.0
		cabin.add_child(window_light)
	var chimney := _add_part(cabin, _box(Vector3(0.65, 1.5, 0.65)), Color(0.34, 0.29, 0.27), Vector3(1.7, 4.0, -1.1))
	_add_part(cabin, _cone(0.5, 0.3), Color(0.95, 0.98, 1.0), chimney.position + Vector3(0, 0.8, 0))
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, 2.3, 2.8)
	lamp.light_color = Color(1.0, 0.58, 0.22)
	lamp.light_energy = 1.8
	lamp.omni_range = 8.0
	cabin.add_child(lamp)


func _build_frozen_lake(pos: Vector3) -> void:
	var ice_material := StandardMaterial3D.new()
	ice_material.albedo_color = Color(0.34, 0.62, 0.78)
	ice_material.metallic = 0.28
	ice_material.roughness = 0.18
	ice_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ice_material.albedo_color.a = 0.92
	var ice := MeshInstance3D.new()
	var disk := CylinderMesh.new()
	disk.top_radius = 4.5
	disk.bottom_radius = 4.5
	disk.height = 0.09
	ice.mesh = disk
	ice.material_override = ice_material
	ice.position = pos
	add_child(ice)
	for i in range(8):
		var crack := _add_part(self, _box(Vector3(randf_range(0.7, 2.0), 0.018, 0.035)), Color(0.75, 0.9, 1.0), pos + Vector3(randf_range(-2.8, 2.8), 0.06, randf_range(-2.8, 2.8)))
		crack.rotation.y = randf_range(0.0, TAU)


func _build_rocks_and_snowdrifts() -> void:
	for i in range(30):
		var pos := Vector3(randf_range(-14, 14), 0, randf_range(-14, 14))
		if pos.length() < 5.0 or pos.distance_to(Vector3(-8, 0, -10)) < 5.0:
			continue
		var rock := _add_part(self, _sphere(randf_range(0.35, 0.8)), Color(0.48, 0.57, 0.66), pos + Vector3(0, 0.25, 0))
		rock.scale = Vector3(1.3, 0.7, 1.0)
		_add_part(self, _sphere(0.48), Color(0.94, 0.97, 1.0), pos + Vector3(0, 0.55, 0))


func _build_lanterns() -> void:
	for pos in [Vector3(-3.5, 0, -5.0), Vector3(-11.5, 0, -5.0), Vector3(2.5, 0, -12.0)]:
		_add_part(self, _cylinder(0.07, 0.09, 2.5), Color(0.12, 0.15, 0.2), pos + Vector3(0, 1.25, 0))
		_add_part(self, _box(Vector3(0.45, 0.55, 0.45)), Color(0.16, 0.2, 0.26), pos + Vector3(0, 2.65, 0))
		_add_part(self, _sphere(0.16), Color(1.0, 0.72, 0.34), pos + Vector3(0, 2.65, 0))
		var glow := OmniLight3D.new()
		glow.position = pos + Vector3(0, 2.65, 0)
		glow.light_color = Color(1.0, 0.66, 0.32)
		glow.light_energy = 1.0
		glow.omni_range = 5.0
		add_child(glow)


func _build_player() -> void:
	player = Node3D.new()
	player.name = "SnowmanPlayer"
	add_child(player)
	player_visual = Node3D.new()
	player.add_child(player_visual)

	_add_part(player_visual, _sphere(0.62), Color(0.96, 0.98, 1.0), Vector3(0, 0.62, 0))
	_add_part(player_visual, _sphere(0.43), Color(0.98, 0.99, 1.0), Vector3(0, 1.43, 0))
	_add_part(player_visual, _sphere(0.31), Color(0.98, 0.99, 1.0), Vector3(0, 2.02, 0))
	_add_part(player_visual, _cone(0.09, 0.42), Color(1.0, 0.42, 0.06), Vector3(0, 2.0, 0.42)).rotation_degrees.x = 90

	for x in [-0.12, 0.12]:
		_add_part(player_visual, _sphere(0.052), Color(0.025, 0.035, 0.05), Vector3(x, 2.12, 0.285))
	for y in [0.42, 0.65, 0.88]:
		_add_part(player_visual, _sphere(0.065), Color(0.08, 0.12, 0.18), Vector3(0, y, 0.59))

	# Bright scarf, hat and twig arms give the snowman a readable silhouette.
	_add_part(player_visual, _cylinder(0.43, 0.43, 0.16), Color(0.78, 0.08, 0.16), Vector3(0, 1.72, 0))
	_add_part(player_visual, _box(Vector3(0.18, 0.62, 0.12)), Color(0.86, 0.12, 0.18), Vector3(0.22, 1.43, 0.39))
	_add_part(player_visual, _cylinder(0.25, 0.25, 0.12), Color(0.08, 0.1, 0.15), Vector3(0, 2.37, 0))
	_add_part(player_visual, _cylinder(0.17, 0.17, 0.48), Color(0.08, 0.1, 0.15), Vector3(0, 2.65, 0))
	for side in [-1.0, 1.0]:
		var arm := _add_part(player_visual, _cylinder(0.055, 0.07, 1.25), Color(0.32, 0.2, 0.12), Vector3(side * 0.73, 1.32, 0))
		arm.rotation.z = side * -0.55
		_add_part(player_visual, _sphere(0.075), Color(0.3, 0.18, 0.1), Vector3(side * 1.18, 1.66, 0))


func _build_gift() -> void:
	gift = Node3D.new()
	add_child(gift)
	_add_part(gift, _box(Vector3(0.9, 0.82, 0.9)), Color(0.82, 0.08, 0.14), Vector3.ZERO)
	_add_part(gift, _box(Vector3(0.16, 0.9, 0.94)), Color(1.0, 0.82, 0.25), Vector3.ZERO)
	_add_part(gift, _box(Vector3(0.94, 0.9, 0.16)), Color(1.0, 0.82, 0.25), Vector3.ZERO)
	_add_part(gift, _torus(0.24, 0.055), Color(1.0, 0.82, 0.25), Vector3(0, 0.55, 0))
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.62, 0.18)
	glow.light_energy = 0.9
	glow.omni_range = 3.5
	gift.add_child(glow)


func _build_camera() -> void:
	cam = Camera3D.new()
	cam.current = true
	cam.fov = 72.0
	cam.position = Vector3(0, 4.0, 7.5)
	add_child(cam)
	cam.look_at(Vector3(0, 1.4, 0))


func _build_snow() -> void:
	snowflakes = CPUParticles3D.new()
	snowflakes.mesh = _sphere(0.035)
	snowflakes.amount = 650
	snowflakes.lifetime = 8.0
	snowflakes.preprocess = 8.0
	snowflakes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	snowflakes.emission_box_extents = Vector3(24, 0.5, 24)
	snowflakes.direction = Vector3(0.05, -1.0, 0.02)
	snowflakes.spread = 12.0
	snowflakes.gravity = Vector3(0, -0.15, 0)
	snowflakes.initial_velocity_min = 0.7
	snowflakes.initial_velocity_max = 1.8
	snowflakes.position.y = 11
	add_child(snowflakes)


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Label.new()
	hud.position = Vector2(26, 22)
	hud.add_theme_font_size_override("font_size", 27)
	hud.add_theme_color_override("font_color", Color(1, 1, 1))
	hud.add_theme_color_override("font_outline_color", Color(0.04, 0.09, 0.17))
	hud.add_theme_constant_override("outline_size", 7)
	layer.add_child(hud)

	message = Label.new()
	message.set_anchors_preset(Control.PRESET_FULL_RECT)
	message.mouse_filter = Control.MOUSE_FILTER_IGNORE
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	message.add_theme_font_size_override("font_size", 38)
	message.add_theme_color_override("font_color", Color(1, 1, 1))
	message.add_theme_color_override("font_outline_color", Color(0.03, 0.08, 0.16))
	message.add_theme_constant_override("outline_size", 9)
	layer.add_child(message)

	var hint := Label.new()
	hint.text = "ЛЕВАЯ СТОРОНА — ДВИЖЕНИЕ   •   СПРАВА — ОБЗОР   •   E — МАЯК"
	hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	hint.position.y = -42
	hint.custom_minimum_size.y = 34
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 15)
	hint.add_theme_color_override("font_color", Color(0.88, 0.94, 1.0))
	hint.add_theme_color_override("font_outline_color", Color(0.05, 0.1, 0.18))
	hint.add_theme_constant_override("outline_size", 5)
	layer.add_child(hint)
	objective_hint = hint

	camera_button = Button.new()
	camera_button.text = "КАМЕРА: 3 ЛИЦО"
	camera_button.position = Vector2(-220, 24)
	camera_button.size = Vector2(195, 58)
	camera_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	camera_button.add_theme_font_size_override("font_size", 18)
	camera_button.pressed.connect(_toggle_camera)
	layer.add_child(camera_button)

	var throw_button := Button.new()
	throw_button.text = "❄ СНЕЖОК"
	throw_button.position = Vector2(-190, -155)
	throw_button.size = Vector2(165, 64)
	throw_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	throw_button.add_theme_font_size_override("font_size", 20)
	throw_button.pressed.connect(_throw_snowball)
	layer.add_child(throw_button)

	var jump_button := Button.new()
	jump_button.text = "ПРЫЖОК"
	jump_button.position = Vector2(-190, -78)
	jump_button.size = Vector2(165, 58)
	jump_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	jump_button.add_theme_font_size_override("font_size", 18)
	jump_button.pressed.connect(_jump)
	layer.add_child(jump_button)

	interaction_button = Button.new()
	interaction_button.text = "АКТИВИРОВАТЬ"
	interaction_button.position = Vector2(-190, -232)
	interaction_button.size = Vector2(165, 64)
	interaction_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	interaction_button.add_theme_font_size_override("font_size", 16)
	interaction_button.pressed.connect(_activate_nearby_beacon)
	layer.add_child(interaction_button)

	pause_button = Button.new()
	pause_button.text = "ПАУЗА"
	pause_button.position = Vector2(-220, 92)
	pause_button.size = Vector2(195, 54)
	pause_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	pause_button.add_theme_font_size_override("font_size", 18)
	pause_button.pressed.connect(_toggle_pause)
	layer.add_child(pause_button)

	menu_overlay = ColorRect.new()
	menu_overlay.color = Color(0.015, 0.045, 0.09, 0.94)
	menu_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(menu_overlay)

	var menu_box := VBoxContainer.new()
	menu_box.set_anchors_preset(Control.PRESET_CENTER)
	menu_box.offset_left = -250
	menu_box.offset_top = -205
	menu_box.offset_right = 250
	menu_box.offset_bottom = 205
	menu_box.alignment = BoxContainer.ALIGNMENT_CENTER
	menu_box.add_theme_constant_override("separation", 16)
	menu_overlay.add_child(menu_box)

	var title := Label.new()
	title.text = "SNOWFALL"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 54)
	title.add_theme_color_override("font_color", Color(0.78, 0.91, 1.0))
	menu_box.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "ПОСЛЕДНИЙ МАЯК"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 27)
	subtitle.add_theme_color_override("font_color", Color(1.0, 0.76, 0.33))
	menu_box.add_child(subtitle)

	var story := Label.new()
	story.text = "Собери 6 кристаллов.\nЗаряди 3 маяка. Победи ледяного стража."
	story.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	story.add_theme_font_size_override("font_size", 19)
	story.add_theme_color_override("font_color", Color(0.88, 0.93, 1.0))
	menu_box.add_child(story)

	var start_button := Button.new()
	start_button.text = "ИГРАТЬ"
	start_button.custom_minimum_size = Vector2(320, 64)
	start_button.add_theme_font_size_override("font_size", 25)
	start_button.pressed.connect(_start_game)
	menu_box.add_child(start_button)

	var exit_button := Button.new()
	exit_button.text = "ВЫХОД"
	exit_button.custom_minimum_size = Vector2(320, 54)
	exit_button.add_theme_font_size_override("font_size", 19)
	exit_button.pressed.connect(func(): get_tree().quit())
	menu_box.add_child(exit_button)


func _restart_round(start_playing: bool = true) -> void:
	score = 0
	lives = 3
	time_left = ROUND_TIME
	vertical_speed = 0.0
	invulnerable = 1.6
	game_over = false
	combo = 0
	combo_timer = 0.0
	crystals_collected = 0
	crystal_energy = 0
	beacons_activated = 0
	guardian_hp = GUARDIAN_MAX_HP
	guardian_stun_timer = 0.0
	guardian_attack_cooldown = 0.0
	guardian_patrol_phase = 0.0

	for projectile in snow_projectiles:
		if is_instance_valid(projectile):
			projectile.queue_free()
	snow_projectiles.clear()
	projectile_velocities.clear()

	for crystal in crystals:
		if is_instance_valid(crystal):
			crystal.queue_free()
	crystals.clear()
	_build_crystals()

	for i in range(beacons.size()):
		beacon_active[i] = false
		var core := beacons[i].get_node("BeaconCore") as MeshInstance3D
		var material := core.material_override as StandardMaterial3D
		material.albedo_color = Color(0.25, 0.82, 1.0)
		material.emission = Color(0.1, 0.45, 0.9)
		beacon_lights[i].light_color = Color(0.2, 0.65, 1.0)
		beacon_lights[i].light_energy = 0.8

	player.position = Vector3(0, 0, 4)
	player.visible = true
	player_visual.position = Vector3.ZERO
	guardian.position = guardian_home
	guardian.visible = true
	camera_mode = 0
	camera_yaw = 0.0
	camera_pitch = -0.12
	cam.position = player.position + Vector3(0, 8.5, 11.5)
	cam.look_at(player.position + Vector3(0, 1.0, 0))
	camera_button.text = "КАМЕРА: 3 ЛИЦО"

	for ball_node in balls:
		if is_instance_valid(ball_node):
			ball_node.queue_free()
	balls.clear()
	ball_velocities.clear()
	_spawn_snowball()

	game_state = "playing" if start_playing else "menu"
	hud.visible = start_playing
	menu_overlay.visible = not start_playing
	message.text = ""
	message.visible = false
	if pause_button:
		pause_button.text = "ПАУЗА"
	_update_hud()


func _start_game() -> void:
	menu_overlay.visible = false
	message.visible = false
	_restart_round(true)


func _toggle_pause() -> void:
	if game_state == "playing":
		game_state = "paused"
		message.text = "ПАУЗА\nНажми ПРОДОЛЖИТЬ, чтобы вернуться"
		message.visible = true
		pause_button.text = "ПРОДОЛЖИТЬ"
	elif game_state == "paused":
		game_state = "playing"
		message.visible = false
		pause_button.text = "ПАУЗА"


func _place_gift() -> void:
	var candidate := Vector3.ZERO
	for attempt in range(30):
		candidate = Vector3(randf_range(-12.0, 12.0), 0.95, randf_range(-12.0, 12.0))
		if candidate.distance_to(player.position) > 6.0 and candidate.distance_to(Vector3(8.5, 0, 6.5)) > 5.0:
			break
	gift.position = candidate
	gift_phase = randf_range(0.0, TAU)


func _spawn_snowball() -> void:
	var node := Node3D.new()
	add_child(node)
	_add_part(node, _sphere(0.68), Color(0.68, 0.81, 0.96), Vector3.ZERO)
	_add_part(node, _sphere(0.19), Color(0.9, 0.96, 1.0), Vector3(0.0, 0.12, 0.48))
	var start_x := 14.0 if randf() > 0.5 else -14.0
	node.position = Vector3(start_x, 0.68, randf_range(-12.0, 12.0))
	var direction := Vector3(-signf(start_x), 0, randf_range(-0.5, 0.5)).normalized()
	var speed := 4.0 + float(score) * 0.22 + float(balls.size()) * 0.25
	balls.append(node)
	ball_velocities.append(direction * speed)


func _read_movement() -> void:
	var keyboard := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var horizontal := int(Input.is_key_pressed(KEY_D)) - int(Input.is_key_pressed(KEY_A))
	var vertical := int(Input.is_key_pressed(KEY_S)) - int(Input.is_key_pressed(KEY_W))
	var wasd := Vector2(horizontal, vertical).limit_length(1.0)
	if wasd.length() > 0.08:
		keyboard = wasd
	move_direction = touch_vector if touch_vector.length() > 0.08 else keyboard


func _move_player(delta: float) -> void:
	var speed := SPRINT_SPEED if Input.is_key_pressed(KEY_SHIFT) or Input.is_action_pressed("ui_accept") else PLAYER_SPEED
	var move_3d := Vector3(move_direction.x, 0, move_direction.y).rotated(Vector3.UP, camera_yaw)
	var target := move_3d * speed
	player.position.x = clampf(player.position.x + target.x * delta, -ARENA, ARENA)
	player.position.z = clampf(player.position.z + target.z * delta, -ARENA, ARENA)

	if move_direction.length() > 0.08:
		player.rotation.y = lerp_angle(player.rotation.y, atan2(move_3d.x, move_3d.z), minf(delta * 10.0, 1.0))
		player_visual.position.y = 0.035 + absf(sin(Time.get_ticks_msec() * 0.012)) * 0.055 * move_direction.length()
	else:
		player_visual.position.y = lerpf(player_visual.position.y, 0.0, minf(delta * 8.0, 1.0))

	vertical_speed -= 21.0 * delta
	player.position.y = maxf(0.0, player.position.y + vertical_speed * delta)
	if player.position.y <= 0.0:
		vertical_speed = 0.0

	if invulnerable > 0.0:
		player.visible = int(invulnerable * 12.0) % 2 == 0
	else:
		player.visible = true


func _update_camera(delta: float) -> void:
	if camera_mode == 1:
		var eye := player.position + Vector3(0, 1.72, 0)
		var forward := Vector3(-sin(camera_yaw), camera_pitch, -cos(camera_yaw)).normalized()
		cam.position = cam.position.lerp(eye, minf(delta * 12.0, 1.0))
		cam.look_at(eye + forward * 12.0)
		player_visual.visible = false
	else:
		player_visual.visible = invulnerable <= 0.0 or int(invulnerable * 12.0) % 2 == 0
		var offset := Vector3(0, 4.2, 7.6).rotated(Vector3.UP, camera_yaw)
		var desired := player.position + offset
		cam.position = cam.position.lerp(desired, minf(delta * 5.5, 1.0))
		cam.look_at(player.position + Vector3(0, 1.35, 0))


func _update_crystals(delta: float) -> void:
	for i in range(crystals.size() - 1, -1, -1):
		var crystal := crystals[i]
		if not is_instance_valid(crystal):
			crystals.remove_at(i)
			continue
		crystal.rotation.y += delta * 1.25
		crystal.position.y = 1.0 + sin(Time.get_ticks_msec() * 0.002 + float(i)) * 0.16
		var distance := Vector2(player.position.x - crystal.position.x, player.position.z - crystal.position.z).length()
		if distance < 1.45 and player.position.y < 1.2:
			_collect_crystal(crystal)


func _collect_crystal(crystal: Node3D) -> void:
	if game_state != "playing" or not is_instance_valid(crystal) or not crystals.has(crystal):
		return
	crystals.erase(crystal)
	crystals_collected = mini(CRYSTAL_GOAL, crystals_collected + 1)
	crystal_energy += 1
	crystal.queue_free()
	if crystals_collected >= CRYSTAL_GOAL:
		objective_hint.text = "ВСЕ КРИСТАЛЛЫ СОБРАНЫ — ЗАРЯДИ 3 МАЯКА"
	_update_hud()


func _update_guardian(delta: float) -> void:
	if guardian_hp <= 0 or not is_instance_valid(guardian):
		return
	if guardian_stun_timer > 0.0:
		guardian.rotate_y(delta * 2.0)
		return

	guardian_patrol_phase += delta * 0.55
	var to_player := player.position - guardian.position
	var distance := Vector2(to_player.x, to_player.z).length()
	var target := guardian_home + Vector3(cos(guardian_patrol_phase) * 3.5, 0, sin(guardian_patrol_phase) * 3.5)
	if distance < 18.0:
		target = player.position
	var direction := Vector3(target.x - guardian.position.x, 0, target.z - guardian.position.z)
	if direction.length() > 0.25:
		direction = direction.normalized()
		guardian.position += direction * (2.45 if distance < 18.0 else 1.15) * delta
		guardian.rotation.y = atan2(direction.x, direction.z)
	guardian.position.y = sin(Time.get_ticks_msec() * 0.002) * 0.10

	if distance < 1.75 and guardian_attack_cooldown <= 0.0 and invulnerable <= 0.0:
		lives -= 1
		invulnerable = 1.8
		guardian_attack_cooldown = 1.9
		var escape := Vector3(player.position.x - guardian.position.x, 0, player.position.z - guardian.position.z).normalized()
		player.position += escape * 2.4
		if lives <= 0:
			_finish_round("Ледяной страж настиг тебя!")


func _damage_guardian() -> void:
	if game_state != "playing" or guardian_hp <= 0:
		return
	guardian_hp -= 1
	guardian_stun_timer = 2.0
	if guardian_hp <= 0:
		guardian.visible = false
		message.text = "ЛЕДЯНОЙ СТРАЖ ПОВЕРЖЕН!"
		message.visible = true
	_check_win_condition()
	_update_hud()


func _check_win_condition() -> void:
	if game_state == "playing" and beacons_activated >= 3 and guardian_hp <= 0:
		_finish_round("ПОБЕДА! Последний маяк снова горит!", true)


func _build_beacons() -> void:
	var spots := [Vector3(-11, 0, 8), Vector3(11, 0, -8), Vector3(10, 0, 11)]
	for i in range(spots.size()):
		var beacon := Node3D.new()
		beacon.name = "Beacon_%d" % (i + 1)
		beacon.position = spots[i]
		add_child(beacon)
		_add_part(beacon, _cylinder(0.95, 1.15, 0.35), Color(0.16, 0.23, 0.31), Vector3(0, 0.18, 0))
		_add_part(beacon, _cylinder(0.12, 0.18, 2.1), Color(0.24, 0.34, 0.43), Vector3(0, 1.3, 0))
		var core := _add_part(beacon, _sphere(0.34), Color(0.25, 0.82, 1.0), Vector3(0, 2.45, 0))
		core.name = "BeaconCore"
		var core_material := core.material_override as StandardMaterial3D
		core_material.emission_enabled = true
		core_material.emission = Color(0.1, 0.45, 0.9)
		var light := OmniLight3D.new()
		light.name = "BeaconLight"
		light.position = Vector3(0, 2.45, 0)
		light.light_color = Color(0.2, 0.65, 1.0)
		light.light_energy = 0.8
		light.omni_range = 5.0
		beacon.add_child(light)
		beacons.append(beacon)
		beacon_active.append(false)
		beacon_lights.append(light)


func _activate_nearby_beacon() -> void:
	if game_state != "playing":
		return
	for i in range(beacons.size()):
		if beacon_active[i]:
			continue
		if player.global_position.distance_to(beacons[i].global_position) > 3.4:
			continue
		if crystal_energy < BEACON_COST:
			objective_hint.text = "НУЖНО ЕЩЁ %d КРИСТАЛЛ(А) ДЛЯ МАЯКА" % (BEACON_COST - crystal_energy)
			return
		crystal_energy -= BEACON_COST
		beacon_active[i] = true
		beacons_activated += 1
		var core := beacons[i].get_node("BeaconCore") as MeshInstance3D
		var material := core.material_override as StandardMaterial3D
		material.albedo_color = Color(1.0, 0.76, 0.28)
		material.emission = Color(1.0, 0.48, 0.12)
		beacon_lights[i].light_color = Color(1.0, 0.62, 0.2)
		beacon_lights[i].light_energy = 1.8
		objective_hint.text = "МАЯКИ: %d/3 — ИЩИ СЛЕДУЮЩИЙ" % beacons_activated
		_check_win_condition()
		_update_hud()
		return


func _build_guardian() -> void:
	guardian = Node3D.new()
	guardian.name = "IceGuardian"
	guardian.position = guardian_home
	add_child(guardian)
	_add_part(guardian, _sphere(0.92), Color(0.18, 0.31, 0.45), Vector3(0, 1.05, 0))
	_add_part(guardian, _sphere(0.62), Color(0.28, 0.48, 0.64), Vector3(0, 2.12, 0))
	_add_part(guardian, _cone(0.25, 0.95), Color(0.62, 0.86, 0.98), Vector3(-0.48, 2.62, 0))
	_add_part(guardian, _cone(0.25, 0.95), Color(0.62, 0.86, 0.98), Vector3(0.48, 2.62, 0))
	for side in [-1.0, 1.0]:
		var eye := _add_part(guardian, _sphere(0.09), Color(0.95, 0.32, 0.16), Vector3(side * 0.22, 2.18, 0.52))
		var eye_material := eye.material_override as StandardMaterial3D
		eye_material.emission_enabled = true
		eye_material.emission = Color(0.8, 0.12, 0.04)



func _update_snowballs(delta: float) -> void:
	for i in range(balls.size()):
		var node := balls[i]
		var velocity := ball_velocities[i]
		node.position += velocity * delta
		node.rotate_x(delta * 2.2)
		node.rotate_z(delta * 1.4)
		if absf(node.position.x) > 14.0:
			velocity.x = -velocity.x
		if absf(node.position.z) > 14.0:
			velocity.z = -velocity.z
		ball_velocities[i] = velocity

		var distance := Vector2(node.position.x - player.position.x, node.position.z - player.position.z).length()
		if invulnerable <= 0.0 and player.position.y < 0.85 and distance < 1.2:
			lives -= 1
			invulnerable = 2.0
			combo = 0
			combo_timer = 0.0
			if lives <= 0:
				_finish_round("Снежки поймали тебя!")
				return


func _update_hud() -> void:
	hud.text = "❄ %d/6   ⚡ %d   МАЯКИ %d/3   СТРАЖ %d/4   ♥ %d   ⏱ %d" % [crystals_collected, crystal_energy, beacons_activated, guardian_hp, lives, int(ceil(time_left))]
	if objective_hint:
		if crystals_collected < CRYSTAL_GOAL:
			objective_hint.text = "ЦЕЛЬ: СОБЕРИ КРИСТАЛЛЫ %d/6 — ИЩИ ГОЛУБОЕ СИЯНИЕ" % crystals_collected
		elif beacons_activated < 3:
			objective_hint.text = "ЦЕЛЬ: ЗАРЯДИ МАЯКИ %d/3 — ПО 2 КРИСТАЛЛА НА КАЖДЫЙ" % beacons_activated
		elif guardian_hp > 0:
			objective_hint.text = "ЦЕЛЬ: ПОБЕДИ ЛЕДЯНОГО СТРАЖА — ПОПАДАЙ СНЕЖКАМИ"
		else:
			objective_hint.text = "ВСЕ ЦЕЛИ ВЫПОЛНЕНЫ"
	if interaction_button:
		interaction_button.visible = game_state == "playing" and beacons_activated < 3


func _finish_round(title: String, victory: bool = false) -> void:
	game_over = true
	game_state = "won" if victory else "lost"
	touch_id = -1
	look_touch_id = -1
	touch_vector = Vector2.ZERO
	var result := "КРИСТАЛЛЫ: %d/6   МАЯКИ: %d/3" % [crystals_collected, beacons_activated]
	message.text = title + "\n" + result + "\nКоснись экрана или нажми ПРОБЕЛ, чтобы начать заново"
	message.visible = true
	if pause_button:
		pause_button.text = "ПАУЗА"


func _unhandled_input(event: InputEvent) -> void:
	var screen_width := get_viewport().get_visible_rect().size.x
	if event is InputEventScreenTouch:
		if event.pressed:
			if game_state == "won" or game_state == "lost":
				_restart_round()
			elif game_state == "playing" and event.position.x < screen_width * 0.46 and touch_id == -1:
				touch_id = event.index
				touch_origin = event.position
			elif game_state == "playing" and event.position.x >= screen_width * 0.46:
				look_touch_id = event.index
		else:
			if event.index == touch_id:
				touch_id = -1
				touch_vector = Vector2.ZERO
			if event.index == look_touch_id:
				look_touch_id = -1
	elif event is InputEventScreenDrag:
		if event.index == touch_id:
			touch_vector = ((event.position - touch_origin) / 85.0).limit_length(1.0)
		elif event.index == look_touch_id:
			camera_yaw -= event.relative.x * 0.006
			camera_pitch = clampf(camera_pitch - event.relative.y * 0.003, -0.55, 0.25)
	elif event is InputEventKey and event.pressed and not event.echo:
		if game_state == "menu" and (event.keycode == KEY_SPACE or event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER):
			_start_game()
			return
		if event.keycode == KEY_V:
			_toggle_camera()
		elif event.keycode == KEY_F:
			_throw_snowball()
		elif event.keycode == KEY_E:
			_activate_nearby_beacon()
		elif event.keycode == KEY_ESCAPE or event.keycode == KEY_P:
			_toggle_pause()
		elif event.keycode == KEY_SPACE:
			if game_state == "won" or game_state == "lost":
				_restart_round()
			elif game_state == "playing":
				_jump()



func _toggle_camera() -> void:
	camera_mode = 1 - camera_mode
	if camera_button:
		camera_button.text = "КАМЕРА: 1 ЛИЦО" if camera_mode == 1 else "КАМЕРА: 3 ЛИЦО"
	if camera_mode == 0:
		player_visual.visible = true


func _build_crystals() -> void:
	var spots := [Vector3(-12, 0, 2), Vector3(12, 0, -3), Vector3(-5, 0, 13), Vector3(5, 0, -13), Vector3(13, 0, 11), Vector3(-13, 0, -12)]
	for pos in spots:
		var crystal := Node3D.new()
		crystal.position = pos
		add_child(crystal)
		var shard := _add_part(crystal, _cone(0.72, 2.0), Color(0.25, 0.82, 1.0), Vector3(0, 1.0, 0))
		shard.rotation.z = PI
		_add_part(crystal, _sphere(0.48), Color(0.62, 0.91, 1.0), Vector3(0, 0.45, 0))
		var glow := OmniLight3D.new()
		glow.position = Vector3(0, 1.0, 0)
		glow.light_color = Color(0.2, 0.72, 1.0)
		glow.light_energy = 0.85
		glow.omni_range = 3.2
		crystal.add_child(glow)
		crystals.append(crystal)


func _throw_snowball() -> void:
	if game_over or throw_cooldown > 0.0:
		return
	throw_cooldown = 0.55
	var projectile := Node3D.new()
	add_child(projectile)
	_add_part(projectile, _sphere(0.22), Color(0.96, 0.99, 1.0), Vector3.ZERO)
	var direction := -cam.global_transform.basis.z
	direction.y = clampf(direction.y, -0.12, 0.22)
	direction = direction.normalized()
	projectile.position = player.position + Vector3(0, 1.45, 0) + direction * 0.9
	snow_projectiles.append(projectile)
	projectile_velocities.append(direction * 18.0)


func _update_projectiles(delta: float) -> void:
	for i in range(snow_projectiles.size() - 1, -1, -1):
		var projectile := snow_projectiles[i]
		if not is_instance_valid(projectile):
			snow_projectiles.remove_at(i)
			projectile_velocities.remove_at(i)
			continue
		projectile.position += projectile_velocities[i] * delta
		projectile.rotate_x(delta * 8.0)
		if guardian_hp > 0 and is_instance_valid(guardian) and projectile.position.distance_to(guardian.position + Vector3(0, 1.3, 0)) < 1.45:
			_damage_guardian()
			projectile.queue_free()
			snow_projectiles.remove_at(i)
			projectile_velocities.remove_at(i)
			continue
		if projectile.position.length() > 42.0 or projectile.position.y < -2.0:
			projectile.queue_free()
			snow_projectiles.remove_at(i)
			projectile_velocities.remove_at(i)


func _jump() -> void:
	if player.position.y <= 0.02 and game_state == "playing":
		vertical_speed = 8.2


func _add_part(parent: Node, mesh: Mesh, color: Color, pos: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.82
	instance.material_override = material
	instance.position = pos
	parent.add_child(instance)
	return instance


func _box(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


func _sphere(radius: float) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 16
	mesh.rings = 8
	return mesh


func _cone(radius: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 10
	return mesh


func _cylinder(top_radius: float, bottom_radius: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top_radius
	mesh.bottom_radius = bottom_radius
	mesh.height = height
	mesh.radial_segments = 12
	return mesh


func _prism(size: Vector3) -> PrismMesh:
	var mesh := PrismMesh.new()
	mesh.size = size
	return mesh


func _torus(radius: float, ring_radius: float) -> TorusMesh:
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius - ring_radius
	mesh.outer_radius = radius + ring_radius
	mesh.rings = 12
	mesh.ring_segments = 8
	return mesh
