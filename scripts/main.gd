extends Node3D

const GOAL := 10
const TIME := 90.0
var player: Node3D
var cam: Camera3D
var gift: Node3D
var balls: Array[Node3D] = []
var hud: Label
var msg: Label
var score := 0
var lives := 3
var left := TIME
var vy := 0.0
var safe := 0.0
var over := false
var finger := -1
var origin := Vector2.ZERO
var stick := Vector2.ZERO

func _ready() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.35, 0.5, 0.72)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.85, 1)
	env.ambient_light_energy = 0.55
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.light_energy = 0.8
	add_child(sun)
	part(self, box(Vector3(60, 1, 60)), Color(0.92, 0.95, 1), Vector3(0, -0.5, 0))
	for i in 56:
		var a := TAU * i / 56.0
		tree(Vector3(cos(a), 0, sin(a)) * randf_range(17, 22))
	player = snowman()
	gift = Node3D.new()
	add_child(gift)
	part(gift, box(Vector3.ONE), Color(0.85, 0.1, 0.15), Vector3.ZERO)
	part(gift, box(Vector3(1.05, 1.05, 0.22)), Color(1, 0.82, 0.2), Vector3.ZERO)
	part(gift, box(Vector3(0.22, 1.06, 1.06)), Color(1, 0.82, 0.2), Vector3.ZERO)
	cam = Camera3D.new()
	add_child(cam)
	snowfall()
	var ui := CanvasLayer.new()
	add_child(ui)
	hud = label(ui, 36)
	hud.position = Vector2(30, 20)
	msg = label(ui, 44)
	msg.set_anchors_preset(Control.PRESET_FULL_RECT)
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	restart()

func box(s: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = s
	return m

func ball(r: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2
	return m

func cone(r: float, h: float, top := 0.0) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.bottom_radius = r
	m.top_radius = top
	m.height = h
	return m

func part(parent: Node, mesh: Mesh, color: Color, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi

func tree(p: Vector3) -> void:
	part(self, cone(0.3, 1.0, 0.3), Color(0.35, 0.22, 0.12), p + Vector3(0, 0.5, 0))
	for i in 3:
		part(self, cone(1.6 - i * 0.4, 1.5), Color(0.08, 0.32, 0.22), p + Vector3(0, 1.6 + i * 0.8, 0))
	part(self, cone(0.35, 0.5), Color.WHITE, p + Vector3(0, 3.9, 0))

func snowman() -> Node3D:
	var n := Node3D.new()
	add_child(n)
	part(n, ball(0.6), Color.WHITE, Vector3(0, 0.6, 0))
	part(n, ball(0.42), Color.WHITE, Vector3(0, 1.4, 0))
	part(n, ball(0.3), Color.WHITE, Vector3(0, 1.98, 0))
	var nose := part(n, cone(0.08, 0.35), Color(1, 0.45, 0.05), Vector3(0, 1.98, 0.42))
	nose.rotation_degrees.x = 90
	for x in [-0.11, 0.11]:
		part(n, ball(0.045), Color.BLACK, Vector3(x, 2.08, 0.27))
	part(n, cone(0.45, 0.14, 0.45), Color(0.85, 0.1, 0.15), Vector3(0, 1.72, 0))
	part(n, cone(0.24, 0.4, 0.24), Color(0.1, 0.1, 0.14), Vector3(0, 2.42, 0))
	return n

func snowfall() -> void:
	var p := CPUParticles3D.new()
	p.mesh = ball(0.05)
	p.amount = 500
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(22, 0.5, 22)
	p.direction = Vector3.DOWN
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 1.2
	p.initial_velocity_max = 2.2
	p.position.y = 11
	add_child(p)

func label(parent: Node, size: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.1, 0.25))
	l.add_theme_constant_override("outline_size", 10)
	parent.add_child(l)
	return l

func restart() -> void:
	score = 0
	lives = 3
	left = TIME
	over = false
	vy = 0.0
	safe = 2.0
	player.position = Vector3.ZERO
	cam.position = Vector3(0, 9, 11)
	cam.look_at(Vector3(0, 1, 0))
	for b in balls:
		b.queue_free()
	balls.clear()
	add_ball()
	move_gift()
	msg.text = ""

func move_gift() -> void:
	var p := player.position
	while p.distance_to(player.position) < 6:
		p = Vector3(randf_range(-11, 11), 0, randf_range(-11, 11))
	gift.position = Vector3(p.x, 0.8, p.z)

func add_ball() -> void:
	var b := Node3D.new()
	add_child(b)
	part(b, ball(0.7), Color(0.6, 0.75, 0.95), Vector3.ZERO)
	var x := 13.0 if player.position.x < 0 else -13.0
	b.position = Vector3(x, 0.7, randf_range(-10, 10))
	var v := Vector2(-signf(x), randf_range(-0.8, 0.8)).normalized() * (4.0 + score * 0.3)
	b.set_meta("v", Vector3(v.x, 0, v.y))
	balls.append(b)

func jump() -> void:
	if player.position.y <= 0.0:
		vy = 8.0

func _unhandled_input(e: InputEvent) -> void:
	var half := get_viewport().get_visible_rect().size.x * 0.5
	if e is InputEventScreenTouch:
		if e.pressed:
			if over:
				restart()
			elif e.position.x < half and finger == -1:
				finger = e.index
				origin = e.position
			else:
				jump()
		elif e.index == finger:
			finger = -1
			stick = Vector2.ZERO
	elif e is InputEventScreenDrag and e.index == finger:
		stick = ((e.position - origin) / 90.0).limit_length(1.0)
	elif e is InputEventKey and e.pressed and e.keycode == KEY_SPACE:
		if over:
			restart()
		else:
			jump()

func finish(text: String) -> void:
	over = true
	finger = -1
	stick = Vector2.ZERO
	msg.text = text + "\nПодарков: %d из %d\nНажми на экран, чтобы играть снова" % [score, GOAL]

func _process(delta: float) -> void:
	if over:
		return
	left -= delta
	safe -= delta
	var dir := stick
	if dir == Vector2.ZERO:
		dir = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	player.position.x = clampf(player.position.x + dir.x * 7.0 * delta, -13, 13)
	player.position.z = clampf(player.position.z + dir.y * 7.0 * delta, -13, 13)
	if dir.length() > 0.1:
		player.rotation.y = atan2(dir.x, dir.y)
	vy -= 20.0 * delta
	player.position.y = maxf(player.position.y + vy * delta, 0.0)
	player.visible = safe <= 0.0 or int(safe * 10) % 2 == 0
	cam.position = cam.position.lerp(player.position * Vector3(1, 0, 1) + Vector3(0, 9, 11), minf(delta * 5, 1))
	gift.rotate_y(delta * 2)
	if Vector2(player.position.x - gift.position.x, player.position.z - gift.position.z).length() < 1.2:
		score += 1
		if score >= GOAL:
			finish("Победа! С Новым годом!")
		else:
			move_gift()
			if score % 3 == 0:
				add_ball()
	for b in balls:
		var v: Vector3 = b.get_meta("v")
		b.position += v * delta
		if absf(b.position.x) > 14:
			v.x = -signf(b.position.x) * absf(v.x)
		if absf(b.position.z) > 14:
			v.z = -signf(b.position.z) * absf(v.z)
		b.set_meta("v", v)
		if not over and safe <= 0.0 and player.position.y < 1.0 and Vector2(b.position.x - player.position.x, b.position.z - player.position.z).length() < 1.1:
			lives -= 1
			safe = 2.0
			if lives <= 0:
				finish("Снежки победили!")
	if not over and left <= 0.0:
		finish("Время вышло!")
	hud.text = "Подарки: %d/%d   Жизни: %d   Время: %d" % [score, GOAL, lives, maxi(int(ceil(left)), 0)]
