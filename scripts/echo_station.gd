extends Node3D

# ECHO: Station 13 — a self-contained first-person puzzle adventure.
# Godot 4.8 / GL Compatibility / Android touch + desktop input.

const TERMINAL_CODES: Array = [[1, 3, 2], [2, 1, 3], [3, 2, 1]]
const ARCHIVE_POSITIONS: Array = [Vector3(-4.25, 0.82, 17.0), Vector3(4.25, 0.82, 0.0), Vector3(-4.25, 0.82, -12.5)]
const ARCHIVE_MESSAGES: Array[String] = [
	"АРХИВ 01: Экипаж отключил связь не ради спасения станции. Они пытались удержать ЭХО внутри ядра.",
	"АРХИВ 02: Система повторяет голоса тех, кто уже покинул комплекс. Не отвечай ей.",
	"АРХИВ 03: Ядро можно отключить только снаружи. Если ты читаешь это — лифт уже активен."
]
const TERMINAL_Z: Array[float] = [12.0, -2.0, -16.0]
const DOOR_Z: Array[float] = [6.0, -9.0, -23.0]
const SYMBOLS: Array[String] = ["△", "○", "□"]
const ECHO_DURATION := 5.0
const ECHO_COOLDOWN := 1.25
const PLAYER_SPEED := 5.4
const PLAYER_SPRINT := 7.6
const GRAVITY := 22.0
const BOSS_HOME_POSITION := Vector3(0.0, 2.15, -45.0)
const BOSS_ARENA_SPAWN := Vector3(0.0, 0.95, -35.7)
const CORE_CONSOLE_POSITION := Vector3(0.0, 0.0, -57.2)

var game_state := "menu"
var player: CharacterBody3D
var camera: Camera3D
var terminals: Array[Node3D] = []
var terminal_codes: Array = [[1, 3, 2], [2, 1, 3], [3, 2, 1]]
var terminal_solved: Array[bool] = [false, false, false]
var doors: Array[StaticBody3D] = []
var code_labels: Array[Node3D] = []
var hologram_markers: Array[MeshInstance3D] = []
var archive_shards: Array[Node3D] = []
var archive_collected: Array[bool] = [false, false, false]
var headlamp: SpotLight3D
var flashlight_button: Button
var boss: Node3D
var boss_core: MeshInstance3D
var boss_wave: MeshInstance3D
var reactor_console: Node3D
var boss_active := false
var boss_defeated := false
var boss_health := 3
var boss_vulnerability_timer := 0.0
var boss_attack_timer := 4.2
var boss_warning_shown := false
var boss_wave_timer := 0.0
var drones: Array[Node3D] = []
var drone_phase: Array[float] = []
var drone_z: Array[float] = [8.5, -6.5, -20.5]
var checkpoints: Array[Vector3] = [
	Vector3(0, 0.95, 20),
	Vector3(0, 0.95, 3.2),
	Vector3(0, 0.95, -10.8),
	Vector3(0, 0.95, -24.5),
	Vector3(0, 0.95, -35.7)
]
var checkpoint_index := 0
var exit_position := Vector3(0, 0.95, -28.5)
var exit_unlocked := false
var terminals_completed := 0
var signal_integrity := 3
var active_terminal_index := -1
var entered_sequence: Array[int] = []
var echo_timer := 0.0
var echo_cooldown := 0.0
var echo_ring: MeshInstance3D
var echo_ring_timer := 0.0
var drone_hit_cooldown := 0.0
var elapsed_time := 0.0
var message_timer := 0.0

var hud_label: Label
var objective_label: Label
var message_label: Label
var menu_overlay: ColorRect
var puzzle_overlay: ColorRect
var puzzle_label: Label
var puzzle_progress: Label
var echo_button: Button
var interact_button: Button
var pause_button: Button
var touch_id := -1
var look_touch_id := -1
var touch_origin := Vector2.ZERO
var touch_vector := Vector2.ZERO
var camera_yaw := 0.0
var camera_pitch := -0.08
var look_sensitivity := 0.0045


func _ready() -> void:
	_build_environment()
	_build_station()
	_build_player()
	_build_echo_effect()
	_build_drones()
	_build_interface()
	_reset_world()
	game_state = "menu"


func _process(delta: float) -> void:
	if game_state != "playing":
		return

	elapsed_time += delta
	message_timer = maxf(0.0, message_timer - delta)
	if message_timer <= 0.0 and message_label.visible:
		message_label.visible = false
	echo_cooldown = maxf(0.0, echo_cooldown - delta)
	drone_hit_cooldown = maxf(0.0, drone_hit_cooldown - delta)

	if echo_timer > 0.0:
		echo_timer = maxf(0.0, echo_timer - delta)
		if echo_timer <= 0.0:
			_set_echo_visibility(false)

	if echo_ring_timer > 0.0:
		echo_ring_timer = maxf(0.0, echo_ring_timer - delta)
		var progress := 1.0 - (echo_ring_timer / 0.72)
		echo_ring.scale = Vector3.ONE * lerpf(0.12, 8.0, progress)
		echo_ring.transparency = clampf(progress, 0.0, 1.0)
		echo_ring.visible = true
	else:
		echo_ring.visible = false

	_update_drones(delta)
	_update_boss(delta)
	_update_hud()


func _physics_process(delta: float) -> void:
	if game_state != "playing" or not is_instance_valid(player):
		return

	var input_vector := touch_vector
	if input_vector.length() < 0.08:
		var horizontal := int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
		var vertical := int(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - int(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
		input_vector = Vector2(horizontal, vertical).limit_length(1.0)

	var movement := Vector3(input_vector.x, 0.0, input_vector.y).rotated(Vector3.UP, camera_yaw)
	var speed := PLAYER_SPRINT if Input.is_key_pressed(KEY_SHIFT) else PLAYER_SPEED
	player.velocity.x = movement.x * speed
	player.velocity.z = movement.z * speed
	if not player.is_on_floor():
		player.velocity.y -= GRAVITY * delta
	else:
		player.velocity.y = 0.0

	player.move_and_slide()
	_check_drone_contacts()


func _build_environment() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.012, 0.022, 0.04)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.18, 0.28, 0.38)
	environment.ambient_light_energy = 0.72
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.035, 0.075, 0.11)
	environment.fog_density = 0.012
	var world_environment := WorldEnvironment.new()
	world_environment.environment = environment
	add_child(world_environment)

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-68, -25, 0)
	light.light_color = Color(0.35, 0.55, 0.72)
	light.light_energy = 0.28
	light.shadow_enabled = true
	add_child(light)


func _build_station() -> void:
	# One connected industrial corridor with three sealed sectors.
	_add_solid_box(self, Vector3(12.0, 0.5, 56.0), Vector3(0, -0.25, -3.5), Color(0.075, 0.105, 0.13), 0.35)
	_add_solid_box(self, Vector3(0.5, 5.2, 56.0), Vector3(-6.1, 2.6, -3.5), Color(0.12, 0.17, 0.2), 0.68)
	_add_solid_box(self, Vector3(0.5, 5.2, 56.0), Vector3(6.1, 2.6, -3.5), Color(0.12, 0.17, 0.2), 0.68)
	_add_solid_box(self, Vector3(12.0, 5.2, 0.5), Vector3(0, 2.6, 24.5), Color(0.12, 0.17, 0.2), 0.68)
	_add_solid_box(self, Vector3(12.0, 5.2, 0.5), Vector3(0, 2.6, -31.5), Color(0.12, 0.17, 0.2), 0.68)

	_add_box(self, Vector3(12.0, 0.22, 56.0), Vector3(0, 4.9, -3.5), Color(0.055, 0.075, 0.09))
	for z in range(-29, 23, 4):
		_add_box(self, Vector3(11.7, 0.045, 0.08), Vector3(0, 0.012, float(z)), Color(0.17, 0.25, 0.29), true)
		_add_box(self, Vector3(0.12, 0.045, 3.7), Vector3(-5.55, 0.025, float(z) + 1.8), Color(0.03, 0.56, 0.66), true)
		_add_box(self, Vector3(0.12, 0.045, 3.7), Vector3(5.55, 0.025, float(z) + 1.8), Color(0.03, 0.56, 0.66), true)

	# Ceiling ribs and utility pipes.
	for z in range(-28, 23, 4):
		_add_box(self, Vector3(0.22, 0.34, 0.5), Vector3(-5.25, 4.7, float(z)), Color(0.16, 0.22, 0.25))
		_add_box(self, Vector3(0.22, 0.34, 0.5), Vector3(5.25, 4.7, float(z)), Color(0.16, 0.22, 0.25))
		_add_box(self, Vector3(2.1, 0.12, 0.28), Vector3(0, 4.55, float(z)), Color(0.025, 0.38, 0.48), true)
	_add_cylinder(self, 0.12, 0.12, 54.0, Vector3(-4.7, 4.25, -3.5), Color(0.22, 0.28, 0.31), Vector3(PI * 0.5, 0, 0))
	_add_cylinder(self, 0.09, 0.09, 54.0, Vector3(4.7, 4.35, -3.5), Color(0.25, 0.19, 0.14), Vector3(PI * 0.5, 0, 0))

	for z in [-25.0, -18.0, -11.0, -4.0, 3.0, 10.0, 17.0]:
		_add_box(self, Vector3(1.25, 0.08, 0.22), Vector3(0, 4.7, z), Color(0.04, 0.48, 0.58), true)
		_add_point_light(self, Vector3(0, 4.35, z), Color(0.12, 0.62, 0.78), 1.25, 7.5)

	# Three doors split the station into readable chapters.
	for i in range(3):
		var z := DOOR_Z[i]
		_add_solid_box(self, Vector3(3.8, 4.3, 0.45), Vector3(-4.1, 2.15, z), Color(0.1, 0.15, 0.18), 0.7)
		_add_solid_box(self, Vector3(3.8, 4.3, 0.45), Vector3(4.1, 2.15, z), Color(0.1, 0.15, 0.18), 0.7)
		var door := StaticBody3D.new()
		door.name = "Bulkhead_%d" % (i + 1)
		door.position = Vector3(0, 0, z)
		var door_mesh := _box(Vector3(4.2, 3.9, 0.42), Vector3(0, 1.95, 0), Color(0.12, 0.2, 0.24))
		door.add_child(door_mesh)
		var door_line := _box(Vector3(0.12, 3.5, 0.08), Vector3(0, 1.95, -0.25), Color(0.02, 0.58, 0.7), true)
		door.add_child(door_line)
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(4.2, 3.9, 0.42)
		collision.shape = shape
		collision.position = Vector3(0, 1.95, 0)
		door.add_child(collision)
		add_child(door)
		doors.append(door)
		for side in [-1.0, 1.0]:
			_add_box(self, Vector3(0.2, 4.4, 0.65), Vector3(side * 2.25, 2.2, z), Color(0.02, 0.52, 0.62), true)

	# Exit bulkhead and elevator markings.
	_add_box(self, Vector3(4.3, 4.0, 0.35), Vector3(0, 2.0, -29.0), Color(0.13, 0.2, 0.22))
	_add_box(self, Vector3(0.16, 3.7, 0.1), Vector3(0, 2.0, -29.22), Color(0.8, 0.52, 0.16), true)
	_add_box(self, Vector3(2.6, 0.08, 0.25), Vector3(0, 4.65, -28.6), Color(0.78, 0.45, 0.12), true)
	_add_point_light(self, Vector3(0, 3.5, -27.0), Color(0.95, 0.48, 0.12), 1.5, 7.0)

	for i in range(3):
		_build_terminal(i)
		_build_hologram_marker(i)
		_build_archive_shard(i)

	# Small industrial details make each section visually distinct.
	for z in [18.0, 14.0, 2.0, -4.0, -12.0, -18.0]:
		for side in [-1.0, 1.0]:
			_add_box(self, Vector3(0.28, 1.0, 0.42), Vector3(side * 5.65, 0.55, z), Color(0.16, 0.21, 0.23))
			_add_box(self, Vector3(0.08, 0.48, 0.1), Vector3(side * 5.48, 0.55, z), Color(0.95, 0.48, 0.12), true)

	_build_reactor_arena()


func _build_reactor_arena() -> void:
	# A separate final chamber beyond the elevator bulkhead.
	_add_solid_box(self, Vector3(18.0, 0.5, 29.0), Vector3(0, -0.25, -46.8), Color(0.055, 0.085, 0.11), 0.65)
	_add_solid_box(self, Vector3(0.5, 5.8, 29.0), Vector3(-9.25, 2.9, -46.8), Color(0.10, 0.15, 0.19), 0.7)
	_add_solid_box(self, Vector3(0.5, 5.8, 29.0), Vector3(9.25, 2.9, -46.8), Color(0.10, 0.15, 0.19), 0.7)
	_add_solid_box(self, Vector3(18.0, 5.8, 0.5), Vector3(0, 2.9, -61.4), Color(0.10, 0.15, 0.19), 0.7)
	_add_solid_box(self, Vector3(18.0, 5.8, 0.5), Vector3(0, 2.9, -32.2), Color(0.10, 0.15, 0.19), 0.7)
	_add_box(self, Vector3(18.0, 0.25, 29.0), Vector3(0, 5.65, -46.8), Color(0.025, 0.045, 0.065))

	for z in [-35.0, -40.0, -45.0, -50.0, -55.0, -59.0]:
		_add_box(self, Vector3(17.2, 0.045, 0.11), Vector3(0, 0.025, z), Color(0.03, 0.52, 0.66), true)
		_add_box(self, Vector3(0.10, 5.1, 0.12), Vector3(-8.75, 2.7, z), Color(0.02, 0.24, 0.34), true)
		_add_box(self, Vector3(0.10, 5.1, 0.12), Vector3(8.75, 2.7, z), Color(0.02, 0.24, 0.34), true)

	for x in [-6.6, 6.6]:
		for z in [-39.0, -54.0]:
			_add_solid_box(self, Vector3(0.9, 4.5, 0.9), Vector3(x, 2.25, z), Color(0.12, 0.19, 0.22), 0.75)
			_add_box(self, Vector3(0.98, 0.14, 0.98), Vector3(x, 4.45, z), Color(0.04, 0.64, 0.78), true)
			_add_point_light(self, Vector3(x, 3.6, z), Color(0.04, 0.54, 0.72), 0.8, 4.0)

	_add_cylinder(self, 0.20, 0.20, 24.0, Vector3(-7.8, 4.9, -46.8), Color(0.20, 0.29, 0.34), Vector3(PI * 0.5, 0, 0))
	_add_cylinder(self, 0.20, 0.20, 24.0, Vector3(7.8, 4.9, -46.8), Color(0.20, 0.29, 0.34), Vector3(PI * 0.5, 0, 0))
	_add_point_light(self, Vector3(0, 4.8, -46.8), Color(0.04, 0.62, 0.82), 2.2, 18.0)
	_add_point_light(self, Vector3(0, 1.0, -58.0), Color(1.0, 0.22, 0.08), 1.6, 7.0)

	boss = Node3D.new()
	boss.name = "WARDEN_13"
	boss.position = BOSS_HOME_POSITION
	_add_sphere(boss, 1.2, Vector3.ZERO, Color(0.055, 0.09, 0.13))
	boss_core = _add_sphere(boss, 0.43, Vector3(0, 0, -1.0), Color(0.95, 0.20, 0.08), true)
	var armor_ring := MeshInstance3D.new()
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 1.12
	ring_mesh.outer_radius = 1.28
	ring_mesh.rings = 24
	ring_mesh.ring_segments = 10
	armor_ring.mesh = ring_mesh
	armor_ring.rotation.x = PI * 0.5
	armor_ring.material_override = _material(Color(0.04, 0.48, 0.66), true)
	boss.add_child(armor_ring)
	for arm_sign in [-1.0, 1.0]:
		_add_cylinder(boss, 0.10, 0.18, 1.45, Vector3(arm_sign * 1.15, 0.0, 0.0), Color(0.18, 0.28, 0.34), Vector3(0, 0, arm_sign * 0.52))
	_add_point_light(boss, Vector3(0, 0, -1.0), Color(1.0, 0.16, 0.06), 1.4, 4.8)
	add_child(boss)
	boss.visible = false

	boss_wave = MeshInstance3D.new()
	boss_wave.name = "GuardianShockwave"
	var wave_mesh := TorusMesh.new()
	wave_mesh.inner_radius = 1.0
	wave_mesh.outer_radius = 1.25
	wave_mesh.rings = 28
	wave_mesh.ring_segments = 10
	boss_wave.mesh = wave_mesh
	boss_wave.material_override = _material(Color(1.0, 0.22, 0.08, 0.7), true)
	boss_wave.transparency = 0.35
	boss_wave.visible = false
	add_child(boss_wave)

	reactor_console = Node3D.new()
	reactor_console.name = "ReactorShutdownConsole"
	reactor_console.position = CORE_CONSOLE_POSITION
	_add_solid_box(reactor_console, Vector3(2.2, 0.38, 1.1), Vector3(0, 0.2, 0.0), Color(0.10, 0.15, 0.18), 0.8)
	_add_box(reactor_console, Vector3(1.8, 1.6, 0.16), Vector3(0, 1.15, 0.38), Color(0.025, 0.08, 0.1))
	_add_box(reactor_console, Vector3(1.35, 0.95, 0.07), Vector3(0, 1.15, 0.28), Color(0.08, 0.78, 0.9), true)
	_add_point_light(reactor_console, Vector3(0, 1.4, 1.0), Color(0.04, 0.72, 0.92), 1.5, 5.5)
	add_child(reactor_console)
	reactor_console.visible = false


func _build_terminal(index: int) -> void:
	var terminal := Node3D.new()
	terminal.name = "ResonanceTerminal_%d" % (index + 1)
	terminal.position = Vector3(0, 0, TERMINAL_Z[index])
	add_child(terminal)
	var accent: Color = [Color(0.04, 0.68, 0.78), Color(0.48, 0.24, 0.82), Color(0.92, 0.52, 0.12)][index]
	_add_box(terminal, Vector3(2.4, 0.35, 1.1), Vector3(0, 0.18, -0.35), Color(0.09, 0.14, 0.17))
	_add_box(terminal, Vector3(0.34, 2.25, 0.34), Vector3(0, 1.25, -0.35), Color(0.18, 0.25, 0.28))
	_add_box(terminal, Vector3(1.9, 1.15, 0.18), Vector3(0, 2.45, -0.35), Color(0.025, 0.055, 0.075))
	_add_box(terminal, Vector3(1.6, 0.84, 0.06), Vector3(0, 2.45, -0.47), accent, true)
	_add_box(terminal, Vector3(0.15, 0.9, 0.08), Vector3(-0.74, 2.45, -0.52), Color(0.84, 0.95, 0.98), true)
	_add_box(terminal, Vector3(0.15, 0.9, 0.08), Vector3(0.74, 2.45, -0.52), Color(0.84, 0.95, 0.98), true)
	_add_point_light(terminal, Vector3(0, 2.45, -1.15), accent, 1.2, 4.5)

	var clue_display := Node3D.new()
	clue_display.name = "EchoCodeDisplay"
	clue_display.position = Vector3(0, 3.55, 0.0)
	clue_display.visible = false
	for slot in range(3):
		var symbol_value := int(terminal_codes[index][slot])
		var glyph := MeshInstance3D.new()
		glyph.position = Vector3((float(slot) - 1.0) * 0.95, 0, 0)
		if symbol_value == 1:
			var triangle := CylinderMesh.new()
			triangle.top_radius = 0.0
			triangle.bottom_radius = 0.36
			triangle.height = 0.72
			triangle.radial_segments = 3
			glyph.mesh = triangle
		elif symbol_value == 2:
			var circle := TorusMesh.new()
			circle.inner_radius = 0.22
			circle.outer_radius = 0.34
			circle.rings = 20
			circle.ring_segments = 8
			glyph.mesh = circle
			glyph.rotation.x = PI * 0.5
		else:
			var square := BoxMesh.new()
			square.size = Vector3(0.58, 0.58, 0.14)
			glyph.mesh = square
		glyph.material_override = _material(accent, true)
		clue_display.add_child(glyph)
	terminal.add_child(clue_display)
	code_labels.append(clue_display)
	terminals.append(terminal)


func _build_hologram_marker(index: int) -> void:
	var marker := _add_box(self, Vector3(2.1, 0.045, 0.55), Vector3(0, 0.035, TERMINAL_Z[index] - 2.8), Color(0.02, 0.68, 0.82), true)
	marker.visible = false
	hologram_markers.append(marker)


func _build_archive_shard(index: int) -> void:
	var shard := Node3D.new()
	shard.name = "ArchiveFragment_%02d" % (index + 1)
	shard.position = ARCHIVE_POSITIONS[index]
	_add_sphere(shard, 0.24, Vector3.ZERO, Color(0.08, 0.86, 1.0), true)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.31
	torus.outer_radius = 0.37
	torus.rings = 16
	torus.ring_segments = 8
	ring.mesh = torus
	ring.rotation.x = PI * 0.5
	ring.material_override = _material(Color(0.16, 0.72, 1.0), true)
	shard.add_child(ring)
	_add_point_light(shard, Vector3.ZERO, Color(0.05, 0.58, 0.92), 0.7, 3.2)
	shard.visible = false
	add_child(shard)
	archive_shards.append(shard)


func _build_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Explorer"
	player.position = checkpoints[0]
	player.floor_snap_length = 0.25
	player.safe_margin = 0.03

	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.38
	capsule.height = 1.85
	collider.shape = capsule
	player.add_child(collider)

	camera = Camera3D.new()
	camera.position = Vector3(0, 0.64, 0)
	camera.current = true
	camera.fov = 78.0
	player.add_child(camera)
	headlamp = SpotLight3D.new()
	headlamp.name = "ExplorerHeadlamp"
	headlamp.light_color = Color(0.58, 0.82, 1.0)
	headlamp.light_energy = 1.85
	headlamp.spot_range = 22.0
	headlamp.spot_angle = 34.0
	headlamp.shadow_enabled = false
	camera.add_child(headlamp)
	add_child(player)


func _build_echo_effect() -> void:
	echo_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.86
	torus.outer_radius = 1.0
	torus.rings = 24
	torus.ring_segments = 8
	echo_ring.mesh = torus
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.12, 0.86, 1.0, 0.72)
	material.emission_enabled = true
	material.emission = Color(0.08, 0.62, 0.95)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	echo_ring.material_override = material
	echo_ring.visible = false
	add_child(echo_ring)


func _build_drones() -> void:
	for i in range(3):
		var drone := Node3D.new()
		drone.name = "SecurityDrone_%d" % (i + 1)
		drone.position = Vector3(0, 1.75, drone_z[i])
		_add_sphere(drone, 0.48, Vector3.ZERO, Color(0.11, 0.18, 0.22))
		_add_sphere(drone, 0.19, Vector3(0, 0, -0.43), Color(0.95, 0.22, 0.12), true)
		_add_cylinder(drone, 0.08, 0.08, 1.1, Vector3(0, -0.55, 0), Color(0.2, 0.65, 0.76), Vector3.ZERO)
		_add_point_light(drone, Vector3(0, 0, -0.55), Color(0.95, 0.16, 0.08), 1.0, 3.2)
		add_child(drone)
		drones.append(drone)
		drone_phase.append(float(i) * 2.1)


func _build_interface() -> void:
	var layer := CanvasLayer.new()
	layer.name = "Interface"
	add_child(layer)

	hud_label = Label.new()
	hud_label.position = Vector2(26, 20)
	hud_label.add_theme_font_size_override("font_size", 18)
	hud_label.add_theme_color_override("font_color", Color(0.82, 0.94, 1.0))
	hud_label.add_theme_color_override("font_outline_color", Color(0.005, 0.02, 0.04))
	hud_label.add_theme_constant_override("outline_size", 6)
	layer.add_child(hud_label)

	objective_label = Label.new()
	objective_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	objective_label.position = Vector2(25, -52)
	objective_label.custom_minimum_size = Vector2(700, 34)
	objective_label.add_theme_font_size_override("font_size", 18)
	objective_label.add_theme_color_override("font_color", Color(0.7, 0.88, 0.96))
	objective_label.add_theme_color_override("font_outline_color", Color(0.005, 0.02, 0.04))
	objective_label.add_theme_constant_override("outline_size", 5)
	layer.add_child(objective_label)

	message_label = Label.new()
	message_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	message_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	message_label.add_theme_font_size_override("font_size", 34)
	message_label.add_theme_color_override("font_color", Color(0.9, 0.96, 1.0))
	message_label.add_theme_color_override("font_outline_color", Color(0.005, 0.015, 0.025))
	message_label.add_theme_constant_override("outline_size", 8)
	layer.add_child(message_label)

	echo_button = _ui_button(layer, "ЭХО", Vector2(-190, -156), Vector2(160, 60), Control.PRESET_BOTTOM_RIGHT, 20)
	echo_button.pressed.connect(_pulse_echo)
	interact_button = _ui_button(layer, "E • ВЗАИМОД.", Vector2(-190, -84), Vector2(160, 60), Control.PRESET_BOTTOM_RIGHT, 16)
	interact_button.pressed.connect(_try_interact)
	flashlight_button = _ui_button(layer, "СВЕТ: ВКЛ", Vector2(-190, -228), Vector2(160, 60), Control.PRESET_BOTTOM_RIGHT, 16)
	flashlight_button.pressed.connect(_toggle_flashlight)
	pause_button = _ui_button(layer, "Ⅱ", Vector2(-84, 22), Vector2(58, 54), Control.PRESET_TOP_RIGHT, 24)
	pause_button.pressed.connect(_toggle_pause)

	menu_overlay = ColorRect.new()
	menu_overlay.color = Color(0.008, 0.018, 0.032, 0.95)
	menu_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(menu_overlay)
	var menu := VBoxContainer.new()
	menu.set_anchors_preset(Control.PRESET_CENTER)
	menu.offset_left = -290
	menu.offset_top = -215
	menu.offset_right = 290
	menu.offset_bottom = 215
	menu.alignment = BoxContainer.ALIGNMENT_CENTER
	menu.add_theme_constant_override("separation", 16)
	menu_overlay.add_child(menu)

	var title := Label.new()
	title.text = "Э Х О"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 68)
	title.add_theme_color_override("font_color", Color(0.3, 0.88, 1.0))
	menu.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "СТАНЦИЯ 13"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 30)
	subtitle.add_theme_color_override("font_color", Color(0.88, 0.94, 1.0))
	menu.add_child(subtitle)

	var story := Label.new()
	story.text = "ГЛУБИНА 1300 М • СВЯЗЬ ПОТЕРЯНА\nНайди три кода, проберись в реакторное ядро и останови Стража 13.\nСобери архив, чтобы раскрыть скрытую концовку."
	story.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	story.add_theme_font_size_override("font_size", 18)
	story.add_theme_color_override("font_color", Color(0.63, 0.77, 0.86))
	menu.add_child(story)

	var start := Button.new()
	start.text = "НАЧАТЬ ИССЛЕДОВАНИЕ"
	start.custom_minimum_size = Vector2(360, 64)
	start.add_theme_font_size_override("font_size", 22)
	start.pressed.connect(_start_game)
	menu.add_child(start)

	var controls := Label.new()
	controls.text = "WASD — движение • Q — ЭХО • E — действие • F — фонарь\nНа телефоне: левая сторона — ходьба, правая — обзор"
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls.add_theme_font_size_override("font_size", 14)
	controls.add_theme_color_override("font_color", Color(0.46, 0.6, 0.68))
	menu.add_child(controls)

	puzzle_overlay = ColorRect.new()
	puzzle_overlay.color = Color(0.005, 0.02, 0.035, 0.93)
	puzzle_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	puzzle_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	puzzle_overlay.visible = false
	layer.add_child(puzzle_overlay)

	var puzzle_box := VBoxContainer.new()
	puzzle_box.set_anchors_preset(Control.PRESET_CENTER)
	puzzle_box.offset_left = -255
	puzzle_box.offset_top = -170
	puzzle_box.offset_right = 255
	puzzle_box.offset_bottom = 170
	puzzle_box.alignment = BoxContainer.ALIGNMENT_CENTER
	puzzle_box.add_theme_constant_override("separation", 18)
	puzzle_overlay.add_child(puzzle_box)

	puzzle_label = Label.new()
	puzzle_label.text = "РЕЗОНАНСНЫЙ ТЕРМИНАЛ"
	puzzle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	puzzle_label.add_theme_font_size_override("font_size", 26)
	puzzle_label.add_theme_color_override("font_color", Color(0.35, 0.86, 1.0))
	puzzle_box.add_child(puzzle_label)

	var instruction := Label.new()
	instruction.text = "Воспроизведи символы в том же порядке"
	instruction.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	instruction.add_theme_font_size_override("font_size", 18)
	puzzle_box.add_child(instruction)

	puzzle_progress = Label.new()
	puzzle_progress.text = "_  _  _"
	puzzle_progress.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	puzzle_progress.add_theme_font_size_override("font_size", 36)
	puzzle_progress.add_theme_color_override("font_color", Color(0.95, 0.72, 0.32))
	puzzle_box.add_child(puzzle_progress)

	var symbol_row := HBoxContainer.new()
	symbol_row.alignment = BoxContainer.ALIGNMENT_CENTER
	symbol_row.add_theme_constant_override("separation", 14)
	puzzle_box.add_child(symbol_row)
	for symbol in [1, 2, 3]:
		var symbol_button := Button.new()
		symbol_button.text = SYMBOLS[symbol - 1]
		symbol_button.custom_minimum_size = Vector2(110, 82)
		symbol_button.add_theme_font_size_override("font_size", 38)
		symbol_button.pressed.connect(_submit_symbol.bind(symbol))
		symbol_row.add_child(symbol_button)

	var cancel := Button.new()
	cancel.text = "ОТМЕНА"
	cancel.custom_minimum_size = Vector2(230, 50)
	cancel.pressed.connect(_cancel_puzzle)
	puzzle_box.add_child(cancel)

	_set_game_ui_visible(false)


func _ui_button(parent: Node, text_value: String, offset: Vector2, size_value: Vector2, anchor: Control.LayoutPreset, font_size: int) -> Button:
	var button := Button.new()
	button.text = text_value
	button.position = offset
	button.size = size_value
	button.set_anchors_preset(anchor)
	button.add_theme_font_size_override("font_size", font_size)
	parent.add_child(button)
	return button


func _reset_world() -> void:
	game_state = "menu"
	signal_integrity = 3
	terminals_completed = 0
	terminal_solved = [false, false, false]
	archive_collected = [false, false, false]
	exit_unlocked = false
	boss_active = false
	boss_defeated = false
	boss_health = 3
	boss_vulnerability_timer = 0.0
	boss_attack_timer = 4.2
	boss_warning_shown = false
	boss_wave_timer = 0.0
	boss.visible = false
	boss.position = BOSS_HOME_POSITION
	boss_wave.visible = false
	reactor_console.visible = false
	boss_core.material_override = _material(Color(0.95, 0.20, 0.08), true)
	checkpoint_index = 0
	active_terminal_index = -1
	entered_sequence.clear()
	echo_timer = 0.0
	echo_cooldown = 0.0
	drone_hit_cooldown = 0.0
	elapsed_time = 0.0
	message_timer = 0.0
	_set_echo_visibility(false)
	for shard in archive_shards:
		shard.visible = false
	headlamp.visible = true
	flashlight_button.text = "СВЕТ: ВКЛ"
	for i in range(drones.size()):
		drones[i].position = Vector3(0, 1.75, drone_z[i])
	for i in range(doors.size()):
		doors[i].collision_layer = 1
		doors[i].visible = true
	for drone in drones:
		drone.visible = true
		var accent := drone.get_child(1) as MeshInstance3D
		accent.visible = true
	player.global_position = checkpoints[0]
	player.velocity = Vector3.ZERO
	camera_yaw = 0.0
	camera_pitch = -0.08
	camera.rotation = Vector3(camera_pitch, camera_yaw, 0)
	message_label.text = ""
	message_label.visible = false
	puzzle_overlay.visible = false
	menu_overlay.visible = true
	_set_game_ui_visible(false)
	_update_hud()


func _set_game_ui_visible(value: bool) -> void:
	hud_label.visible = value
	objective_label.visible = value
	if echo_button:
		echo_button.visible = value
	if interact_button:
		interact_button.visible = value
	if flashlight_button:
		flashlight_button.visible = value
	if pause_button:
		pause_button.visible = value


func _start_game() -> void:
	_reset_world()
	game_state = "playing"
	menu_overlay.visible = false
	_set_game_ui_visible(true)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_set_message("ИССЛЕДОВАНИЕ НАЧАТО", 1.8)
	_update_hud()


func _restart_game() -> void:
	_reset_world()
	game_state = "playing"
	menu_overlay.visible = false
	_set_game_ui_visible(true)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_set_message("СИГНАЛ ВОССТАНОВЛЕН • КОНТРОЛЬНАЯ ТОЧКА: 01", 2.2)
	_update_hud()


func _toggle_pause() -> void:
	if game_state == "playing":
		game_state = "paused"
		message_label.text = "ПАУЗА\nНажми ПРОДОЛЖИТЬ"
		message_label.visible = true
		pause_button.text = "▶"
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif game_state == "paused":
		game_state = "playing"
		message_label.visible = false
		pause_button.text = "Ⅱ"
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _toggle_flashlight() -> void:
	if not is_instance_valid(headlamp):
		return
	headlamp.visible = not headlamp.visible
	flashlight_button.text = "СВЕТ: ВКЛ" if headlamp.visible else "СВЕТ: ВЫКЛ"
	_set_message("ФОНАРЬ ВКЛЮЧЁН" if headlamp.visible else "ФОНАРЬ ВЫКЛЮЧЕН", 1.0)


func _pulse_echo() -> void:
	if game_state != "playing" or echo_cooldown > 0.0:
		return
	echo_cooldown = ECHO_COOLDOWN
	echo_timer = ECHO_DURATION
	if boss_active:
		boss_vulnerability_timer = 3.0
		_set_boss_vulnerable(true)
	echo_ring.global_position = player.global_position + Vector3(0, -0.72, 0)
	echo_ring.scale = Vector3.ONE * 0.12
	echo_ring_timer = 0.72
	echo_ring.visible = true
	_set_echo_visibility(true)
	if boss_active:
		_set_message("ЭХО • СЛАБОЕ МЕСТО СТРАЖА ОТКРЫТО", 1.6)
	else:
		_set_message("ЭХО • СКРЫТАЯ СТРУКТУРА ОБНАРУЖЕНА", 1.6)


func _set_boss_vulnerable(value: bool) -> void:
	if not is_instance_valid(boss_core):
		return
	if value:
		boss_core.material_override = _material(Color(0.08, 0.92, 1.0), true)
	else:
		boss_core.material_override = _material(Color(0.95, 0.20, 0.08), true)


func _set_echo_visibility(value: bool) -> void:
	for label in code_labels:
		label.visible = value
	for marker in hologram_markers:
		marker.visible = value
	for i in range(archive_shards.size()):
		archive_shards[i].visible = value and not archive_collected[i]


func _begin_terminal(index: int) -> void:
	if game_state != "playing" or index < 0 or index >= terminals.size():
		return
	if terminal_solved[index]:
		_set_message("ТЕРМИНАЛ УЖЕ АКТИВИРОВАН", 1.4)
		return
	if index > 0 and not terminal_solved[index - 1]:
		_set_message("СНАЧАЛА АКТИВИРУЙ ПРЕДЫДУЩИЙ СЕКТОР", 1.8)
		return
	var delta := player.global_position - terminals[index].global_position
	if Vector2(delta.x, delta.z).length() > 3.6:
		_set_message("ПОДОЙДИ БЛИЖЕ К ТЕРМИНАЛУ", 1.3)
		return
	if echo_timer <= 0.0:
		_set_message("НУЖЕН ИМПУЛЬС ЭХО • НАЖМИ Q", 1.8)
		return

	active_terminal_index = index
	entered_sequence.clear()
	game_state = "puzzle"
	message_label.visible = false
	message_timer = 0.0
	puzzle_label.text = "СЕКТОР %02d • РЕЗОНАНСНЫЙ КОД" % (index + 1)
	puzzle_progress.text = "_   _   _"
	puzzle_overlay.visible = true


func _submit_symbol(symbol: int) -> void:
	if game_state != "puzzle" or symbol < 1 or symbol > 3 or active_terminal_index < 0:
		return
	entered_sequence.append(symbol)
	var expected: Array = terminal_codes[active_terminal_index]
	var current_index := entered_sequence.size() - 1
	if entered_sequence[current_index] != expected[current_index]:
		entered_sequence.clear()
		active_terminal_index = -1
		game_state = "playing"
		puzzle_overlay.visible = false
		echo_timer = 0.0
		_set_echo_visibility(false)
		_set_message("ОШИБКА КОДА • ПОВТОРИ ИМПУЛЬС ЭХО", 2.0)
		return

	var progress_text := _format_code(entered_sequence)
	for placeholder_index in range(entered_sequence.size(), 3):
		progress_text += "   _"
	puzzle_progress.text = progress_text
	if entered_sequence.size() >= expected.size():
		_solve_terminal(active_terminal_index)


func _solve_terminal(index: int) -> void:
	if index < 0 or index >= terminal_solved.size() or terminal_solved[index]:
		return
	terminal_solved[index] = true
	terminals_completed += 1
	active_terminal_index = -1
	entered_sequence.clear()
	game_state = "playing"
	puzzle_overlay.visible = false
	echo_timer = 0.0
	_set_echo_visibility(false)
	doors[index].collision_layer = 0
	doors[index].visible = false
	checkpoint_index = index + 1
	if terminals_completed >= 3:
		exit_unlocked = true
		_set_message("ВСЕ СЕКТОРЫ СИНХРОНИЗИРОВАНЫ • ЛИФТ ОТКРЫТ", 3.0)
	else:
		_set_message("СЕКТОР %02d АКТИВИРОВАН • ГЕРМОДВЕРЬ ОТКРЫТА" % (index + 1), 2.3)
	_update_hud()


func _cancel_puzzle() -> void:
	if game_state != "puzzle":
		return
	game_state = "playing"
	active_terminal_index = -1
	entered_sequence.clear()
	puzzle_overlay.visible = false
	_set_message("ТЕРМИНАЛ ОЖИДАЕТ ИМПУЛЬСА ЭХО", 1.5)


func _try_interact() -> void:
	if game_state != "playing":
		return
	if boss_active:
		_try_hit_boss()
		return
	if boss_defeated:
		_interact_reactor_console()
		return
	for i in range(archive_shards.size()):
		if archive_collected[i] or not archive_shards[i].visible:
			continue
		var shard_delta := player.global_position - archive_shards[i].global_position
		if Vector2(shard_delta.x, shard_delta.z).length() <= 2.7:
			archive_collected[i] = true
			archive_shards[i].visible = false
			var archive_total := _count_archive_fragments()
			var archive_text := ARCHIVE_MESSAGES[i]
			if archive_total >= 3:
				archive_text += "\nСКРЫТЫЙ ФИНАЛ ДОСТУПЕН • ВСЕ ФРАГМЕНТЫ СОБРАНЫ"
			_set_message(archive_text, 3.6)
			_update_hud()
			return
	for i in range(terminals.size()):
		var delta := player.global_position - terminals[i].global_position
		if Vector2(delta.x, delta.z).length() <= 3.6:
			_begin_terminal(i)
			return
	_interact_exit()


func _interact_exit() -> void:
	if game_state != "playing":
		return
	if not exit_unlocked:
		_set_message("ЦЕНТРАЛЬНЫЙ ЛИФТ ЗАБЛОКИРОВАН • НУЖНЫ 3 СЕКТОРА", 2.0)
		return
	var delta := player.global_position - exit_position
	if Vector2(delta.x, delta.z).length() > 4.2:
		_set_message("ПОДОЙДИ К ЛИФТУ", 1.2)
		return
	_enter_reactor_arena()


func _enter_reactor_arena() -> void:
	boss_active = true
	boss_defeated = false
	boss_health = 3
	boss_vulnerability_timer = 0.0
	boss_attack_timer = 4.2
	boss_warning_shown = false
	boss_wave_timer = 0.0
	boss.position = BOSS_HOME_POSITION
	boss.visible = true
	boss_wave.visible = false
	reactor_console.visible = false
	_set_boss_vulnerable(false)
	checkpoint_index = 4
	player.global_position = BOSS_ARENA_SPAWN
	player.velocity = Vector3.ZERO
	camera_yaw = 0.0
	camera_pitch = -0.08
	camera.rotation = Vector3(camera_pitch, camera_yaw, 0)
	echo_timer = 0.0
	_set_echo_visibility(false)
	_set_message("РЕАКТОРНОЕ ЯДРО • СТРАЖ 13 АКТИВЕН\nИСПОЛЬЗУЙ ЭХО, ЧТОБЫ ОТКРЫТЬ ЕГО ЯДРО", 3.0)
	_update_hud()


func _try_hit_boss() -> void:
	if not boss_active:
		return
	var delta := player.global_position - boss.global_position
	if Vector2(delta.x, delta.z).length() > 4.2:
		_set_message("ПОДОЙДИ БЛИЖЕ К СТРАЖУ", 1.2)
		return
	if boss_vulnerability_timer <= 0.0:
		_set_message("БРОНЯ ЗАКРЫТА • СНАЧАЛА ИМПУЛЬС ЭХО", 1.6)
		return
	boss_health = maxi(0, boss_health - 1)
	boss_vulnerability_timer = 0.0
	_set_boss_vulnerable(false)
	if boss_health <= 0:
		_defeat_boss()
	else:
		boss_attack_timer = 2.4
		boss_warning_shown = false
		_set_message("ЯДРО СТРАЖА ПОВРЕЖДЕНО • ОСТАЛОСЬ %d/3" % boss_health, 2.0)
	_update_hud()


func _defeat_boss() -> void:
	boss_active = false
	boss_defeated = true
	boss.visible = false
	boss_wave.visible = false
	boss_vulnerability_timer = 0.0
	reactor_console.visible = true
	_set_message("СТРАЖ 13 ОТКЛЮЧЁН • ДОБЕРИСЬ ДО КОНСОЛИ ЯДРА", 2.8)
	_update_hud()


func _interact_reactor_console() -> void:
	if not boss_defeated:
		return
	var delta := player.global_position - reactor_console.global_position
	if Vector2(delta.x, delta.z).length() > 3.8:
		_set_message("ДОБЕРИСЬ ДО КОНСОЛИ • ОСТАНОВИ РЕАКТОР", 1.6)
		return
	_finish_mission()


func _finish_mission() -> void:
	game_state = "won"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if _count_archive_fragments() >= 3:
		message_label.text = "ПАМЯТЬ ВОССТАНОВЛЕНА\nСТРАЖ 13 ПОВЕРЖЕН\nСКРЫТАЯ КОНЦОВКА • РЕАКТОР ОСТАНОВЛЕН\n\nКоснись экрана или нажми Enter для повтора"
	else:
		message_label.text = "РЕАКТОР ОСТАНОВЛЕН\nСТРАЖ 13 ПОВЕРЖЕН\nСТАНЦИЯ 13 • МИССИЯ ВЫПОЛНЕНА\n\nКоснись экрана или нажми Enter для повтора"
	message_label.visible = true
	interact_button.text = "РЕСТАРТ"


func _trigger_boss_attack() -> void:
	if game_state != "playing" or not boss_active or drone_hit_cooldown > 0.0:
		return
	drone_hit_cooldown = 1.5
	signal_integrity = maxi(0, signal_integrity - 1)
	player.global_position = checkpoints[checkpoint_index]
	player.velocity = Vector3.ZERO
	if signal_integrity <= 0:
		game_state = "lost"
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		message_label.text = "СИГНАЛ ПОТЕРЯН\nСТРАЖ 13 РАЗРУШИЛ ТВОЮ СИНХРОНИЗАЦИЮ\nНажми Enter, чтобы начать заново"
		message_label.visible = true
	else:
		_set_message("ЭНЕРГОИМПУЛЬС СТРАЖА • СИГНАЛ %d/3\nОТСТУПИ ОТ ВОЛНЫ И ПЕРЕГРУЗИ ЕГО ЯДРО", 2.2)
	_update_hud()


func _update_boss(delta: float) -> void:
	if not boss_active:
		return
	var boss_position := boss.position
	boss_position.x = sin(elapsed_time * 0.78) * 2.1
	boss_position.y = 2.15 + sin(elapsed_time * 1.65) * 0.22
	boss.position = boss_position
	boss.rotation.y = sin(elapsed_time * 0.9) * 0.22

	if boss_vulnerability_timer > 0.0:
		boss_vulnerability_timer = maxf(0.0, boss_vulnerability_timer - delta)
		if boss_vulnerability_timer <= 0.0:
			_set_boss_vulnerable(false)

	boss_attack_timer -= delta
	if boss_attack_timer <= 1.0 and not boss_warning_shown:
		boss_warning_shown = true
		_set_message("СТРАЖ ЗАРЯЖАЕТ ИМПУЛЬС • УКЛОНИСЬ", 1.0)
	if boss_attack_timer <= 0.0:
		boss_attack_timer = 4.6
		boss_warning_shown = false
		boss_wave_timer = 0.85
		boss_wave.global_position = Vector3(boss.global_position.x, 0.08, boss.global_position.z)
		var player_delta := player.global_position - boss.global_position
		if Vector2(player_delta.x, player_delta.z).length() <= 5.2:
			_trigger_boss_attack()
		else:
			_set_message("ИМПУЛЬС СТРАЖА ПРОМАХНУЛСЯ", 1.0)

	if boss_wave_timer > 0.0:
		boss_wave_timer = maxf(0.0, boss_wave_timer - delta)
		var progress := 1.0 - boss_wave_timer / 0.85
		var wave_scale := lerpf(0.12, 5.8, progress)
		boss_wave.scale = Vector3.ONE * wave_scale
		boss_wave.transparency = clampf(progress, 0.0, 1.0)
		boss_wave.visible = true
	else:
		boss_wave.visible = false


func _register_drone_hit() -> void:
	if game_state != "playing" or drone_hit_cooldown > 0.0:
		return
	drone_hit_cooldown = 1.25
	signal_integrity = maxi(0, signal_integrity - 1)
	player.global_position = checkpoints[checkpoint_index]
	player.velocity = Vector3.ZERO
	if signal_integrity <= 0:
		game_state = "lost"
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		message_label.text = "СИГНАЛ ПОТЕРЯН\nСИСТЕМА ВЕРНУЛА ТЕБЯ К НАЧАЛУ\n\nКоснись экрана или нажми Enter для повтора"
		message_label.visible = true
	else:
		_set_message("КОНТАКТ С ДРОНОМ • СИГНАЛ %d/3" % signal_integrity, 1.8)
	_update_hud()


func _check_drone_contacts() -> void:
	if drone_hit_cooldown > 0.0:
		return
	for drone in drones:
		if not drone.visible:
			continue
		var delta := player.global_position - drone.global_position
		if Vector2(delta.x, delta.z).length() < 1.05 and absf(delta.y) < 2.2:
			_register_drone_hit()
			return


func _update_drones(delta: float) -> void:
	for i in range(drones.size()):
		var drone := drones[i]
		if not drone.visible:
			continue
		var position := drone.position
		position.x = sin(elapsed_time * 0.92 + drone_phase[i]) * 3.3
		position.y = 1.72 + sin(elapsed_time * 2.2 + drone_phase[i]) * 0.16
		drone.position = position
		drone.rotation.y = sin(elapsed_time + drone_phase[i]) * 0.25


func _update_hud() -> void:
	if not is_instance_valid(hud_label):
		return
	var boss_status := "СТРАЖ %d/3" % boss_health if boss_active else ""
	hud_label.text = "СТАНЦИЯ 13   •   СЕКТОРЫ %d/3   •   СИГНАЛ %d/3   •   АРХИВ %d/3   %s" % [terminals_completed, signal_integrity, _count_archive_fragments(), boss_status]
	if boss_active:
		objective_label.text = "ЦЕЛЬ: ЭХО ОТКРОЕТ ЯДРО СТРАЖА • E — УДАР • УКЛОНЯЙСЯ ОТ ВОЛНЫ"
		interact_button.text = "УДАР • E"
	elif boss_defeated:
		objective_label.text = "ЦЕЛЬ: ДОБЕРИСЬ ДО КОНСОЛИ ЯДРА И ОСТАНОВИ РЕАКТОР"
		interact_button.text = "КОНСОЛЬ • E"
	elif exit_unlocked:
		objective_label.text = "ЦЕЛЬ: ДОБЕРИСЬ ДО ЦЕНТРАЛЬНОГО ЛИФТА"
		interact_button.text = "ЛИФТ • E"
	elif terminals_completed < 3:
		objective_label.text = "ЦЕЛЬ: НАЙДИ ТЕРМИНАЛ %d/3 • ИСПОЛЬЗУЙ ИМПУЛЬС ЭХО" % (terminals_completed + 1)
		interact_button.text = "ТЕРМИНАЛ • E"
	if echo_cooldown > 0.0:
		echo_button.disabled = true
		echo_button.text = "ЭХО %.1f" % echo_cooldown
	else:
		echo_button.disabled = false
		echo_button.text = "ЭХО"


func _count_archive_fragments() -> int:
	var total := 0
	for collected in archive_collected:
		if collected:
			total += 1
	return total


func _set_message(text_value: String, duration: float = 1.8) -> void:
	message_label.text = text_value
	message_label.visible = true
	message_timer = maxf(0.0, duration)


func _format_code(code: Array) -> String:
	var result := ""
	for value in code:
		var index := int(value) - 1
		if index >= 0 and index < SYMBOLS.size():
			result += SYMBOLS[index] + "   "
	return result.strip_edges()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if game_state == "won" or game_state == "lost":
				_restart_game()
			elif game_state == "playing" and event.position.x < get_viewport().get_visible_rect().size.x * 0.46 and touch_id == -1:
				touch_id = event.index
				touch_origin = event.position
				touch_vector = Vector2.ZERO
			elif game_state == "playing" and event.position.x >= get_viewport().get_visible_rect().size.x * 0.46:
				look_touch_id = event.index
		else:
			if event.index == touch_id:
				touch_id = -1
				touch_vector = Vector2.ZERO
			if event.index == look_touch_id:
				look_touch_id = -1
	elif event is InputEventScreenDrag:
		if event.index == touch_id:
			touch_vector = ((event.position - touch_origin) / 88.0).limit_length(1.0)
		elif event.index == look_touch_id:
			camera_yaw -= event.relative.x * look_sensitivity
			camera_pitch = clampf(camera_pitch - event.relative.y * look_sensitivity, -1.15, 1.15)
			camera.rotation = Vector3(camera_pitch, camera_yaw, 0)
	elif event is InputEventMouseButton and event.pressed and game_state == "playing":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseMotion and game_state == "playing" and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		camera_yaw -= event.relative.x * 0.0025
		camera_pitch = clampf(camera_pitch - event.relative.y * 0.0025, -1.15, 1.15)
		camera.rotation = Vector3(camera_pitch, camera_yaw, 0)
	elif event is InputEventKey and event.pressed and not event.echo:
		if game_state == "menu" and (event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER):
			_start_game()
		elif (game_state == "won" or game_state == "lost") and event.keycode == KEY_ENTER:
			_restart_game()
		elif event.keycode == KEY_ESCAPE:
			if game_state == "playing" or game_state == "paused":
				_toggle_pause()
			elif game_state == "puzzle":
				_cancel_puzzle()
		elif game_state == "playing":
			if event.keycode == KEY_Q:
				_pulse_echo()
			elif event.keycode == KEY_E:
				_try_interact()
			elif event.keycode == KEY_F:
				_toggle_flashlight()
		elif game_state == "puzzle":
			if event.keycode == KEY_1:
				_submit_symbol(1)
			elif event.keycode == KEY_2:
				_submit_symbol(2)
			elif event.keycode == KEY_3:
				_submit_symbol(3)


func _box(size_value: Vector3, position_value: Vector3, color_value: Color, emissive: bool = false) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size_value
	instance.mesh = mesh
	instance.position = position_value
	instance.material_override = _material(color_value, emissive)
	return instance


func _add_box(parent: Node, size_value: Vector3, position_value: Vector3, color_value: Color, emissive: bool = false) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size_value
	instance.mesh = mesh
	instance.position = position_value
	instance.material_override = _material(color_value, emissive)
	parent.add_child(instance)
	return instance


func _add_solid_box(parent: Node, size_value: Vector3, position_value: Vector3, color_value: Color, metallic_value: float = 0.2) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = position_value
	var instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size_value
	instance.mesh = mesh
	instance.material_override = _material(color_value)
	body.add_child(instance)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size_value
	collision.shape = shape
	body.add_child(collision)
	parent.add_child(body)
	return body


func _add_sphere(parent: Node, radius: float, position_value: Vector3, color_value: Color, emissive: bool = false) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 20
	mesh.rings = 10
	instance.mesh = mesh
	instance.position = position_value
	instance.material_override = _material(color_value, emissive)
	parent.add_child(instance)
	return instance


func _add_cylinder(parent: Node, top_radius: float, bottom_radius: float, height: float, position_value: Vector3, color_value: Color, rotation_value: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = top_radius
	mesh.bottom_radius = bottom_radius
	mesh.height = height
	mesh.radial_segments = 16
	instance.mesh = mesh
	instance.position = position_value
	instance.rotation = rotation_value
	instance.material_override = _material(color_value)
	parent.add_child(instance)
	return instance


func _add_point_light(parent: Node, position_value: Vector3, color_value: Color, energy: float, radius: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = position_value
	light.light_color = color_value
	light.light_energy = energy
	light.omni_range = radius
	light.shadow_enabled = false
	parent.add_child(light)
	return light


func _material(color_value: Color, emissive: bool = false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color_value
	material.metallic = 0.42
	material.roughness = 0.48
	if emissive:
		material.emission_enabled = true
		material.emission = color_value
		material.emission_energy_multiplier = 1.15
	return material
