extends Node3D
## STRIKE X — first-person competitive arena prototype.
## Godot 4.8 / GL Compatibility / Android touch + direct-IP ENet multiplayer.
## Gameplay is objective-based arena control: movement, parkour and beacon capture.

const PORT := 7777
const MAX_CLIENTS := 8
const PLAYER_SPEED := 6.2
const SPRINT_SPEED := 8.8
const JUMP_SPEED := 5.2
const GRAVITY := 18.0
const LOOK_SENS_MOUSE := 0.0024
const LOOK_SENS_TOUCH := 0.0042
const ARENA_HALF_SIZE := 18.0
const BEACON_POSITION := Vector3(0.0, 0.0, -7.0)
const BEACON_RADIUS := 3.2
const POINT_INTERVAL := 1.5
const NETWORK_SEND_INTERVAL := 0.06

var game_state := "menu"
var game_mode := "solo"
var player: CharacterBody3D
var camera: Camera3D
var arena_root: Node3D
var objective_ring: MeshInstance3D
var objective_core: MeshInstance3D
var bots: Array[Node3D] = []
var bot_origins: Array[Vector3] = []
var remote_players: Dictionary = {}
var player_positions: Dictionary = {}
var player_scores: Dictionary = {}
var local_score := 0
var capture_timer := 0.0
var net_send_timer := 0.0
var host_broadcast_timer := 0.0
var round_time := 0.0
var yaw := 0.0
var pitch := -0.08
var touch_move := Vector2.ZERO
var move_touch_id := -1
var look_touch_id := -1
var move_touch_origin := Vector2.ZERO
var look_previous := Vector2.ZERO
var dash_timer := 0.0
var dash_cooldown := 0.0
var dash_direction := Vector3.ZERO
var status_timer := 0.0
var gravity := GRAVITY
var network_status := "OFFLINE"
var address_input: LineEdit
var menu_overlay: Control
var pause_overlay: Control
var hud_layer: CanvasLayer
var hud_label: Label
var objective_label: Label
var status_label: Label
var score_label: Label
var mobile_controls: Control
var menu_status_label: Label
var is_network_session := false
var is_server_session := false


func _ready() -> void:
    _build_world()
    _build_player()
    _build_hud()
    _build_menu()
    _build_pause_overlay()
    _show_menu()


func _process(delta: float) -> void:
    if game_state != "playing":
        return

    round_time += delta
    status_timer = maxf(0.0, status_timer - delta)
    if status_timer <= 0.0 and status_label:
        status_label.text = ""

    dash_cooldown = maxf(0.0, dash_cooldown - delta)
    dash_timer = maxf(0.0, dash_timer - delta)
    capture_timer = maxf(0.0, capture_timer - delta)

    _animate_world(delta)
    _update_capture(delta)
    _update_network(delta)
    _update_hud()


func _physics_process(delta: float) -> void:
    if game_state != "playing" or not is_instance_valid(player):
        return

    var input_vector := touch_move
    if input_vector.length() < 0.08:
        input_vector = Vector2(
            float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) -
            float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),
            float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) -
            float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
        ).limit_length(1.0)

    var movement := Vector3(input_vector.x, 0.0, input_vector.y).rotated(Vector3.UP, yaw)
    var speed := SPRINT_SPEED if Input.is_key_pressed(KEY_SHIFT) else PLAYER_SPEED

    if dash_timer > 0.0:
        player.velocity.x = dash_direction.x * 14.0
        player.velocity.z = dash_direction.z * 14.0
    else:
        player.velocity.x = movement.x * speed
        player.velocity.z = movement.z * speed

    if not player.is_on_floor():
        player.velocity.y -= gravity * delta
    elif player.velocity.y < 0.0:
        player.velocity.y = 0.0

    player.move_and_slide()


func _input(event: InputEvent) -> void:
    if game_state != "playing":
        if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
            if game_state == "paused":
                _toggle_pause()
        return

    if event is InputEventMouseButton and event.pressed:
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        _look(event.relative * LOOK_SENS_MOUSE)

    if event is InputEventScreenTouch:
        if event.pressed:
            var viewport_size := get_viewport().get_visible_rect().size
            if event.position.x < viewport_size.x * 0.43 and move_touch_id == -1:
                move_touch_id = event.index
                move_touch_origin = event.position
                touch_move = Vector2.ZERO
            elif event.position.x >= viewport_size.x * 0.43 and event.position.y < viewport_size.y - 150.0:
                look_touch_id = event.index
                look_previous = event.position
        else:
            if event.index == move_touch_id:
                move_touch_id = -1
                touch_move = Vector2.ZERO
            if event.index == look_touch_id:
                look_touch_id = -1

    if event is InputEventScreenDrag:
        if event.index == move_touch_id:
            touch_move = ((event.position - move_touch_origin) / 78.0).limit_length(1.0)
        elif event.index == look_touch_id:
            _look(event.relative * LOOK_SENS_TOUCH)

    if event is InputEventKey and event.pressed and not event.echo:
        match event.keycode:
            KEY_SPACE:
                _jump()
            KEY_SHIFT:
                if dash_cooldown <= 0.0:
                    _dash()
            KEY_ESCAPE:
                _toggle_pause()


func _look(amount: Vector2) -> void:
    yaw -= amount.x
    pitch = clampf(pitch - amount.y, -1.15, 1.15)
    if is_instance_valid(player):
        player.rotation.y = yaw
    if is_instance_valid(camera):
        camera.rotation.x = pitch


func _build_world() -> void:
    arena_root = Node3D.new()
    arena_root.name = "Arena"
    add_child(arena_root)

    var environment := Environment.new()
    environment.background_mode = Environment.BG_COLOR
    environment.background_color = Color("#07101d")
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color("#9bbbd0")
    environment.ambient_light_energy = 0.62
    environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    var world_environment := WorldEnvironment.new()
    world_environment.environment = environment
    arena_root.add_child(world_environment)

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-52.0, -28.0, 0.0)
    sun.light_color = Color("#b9d9ef")
    sun.light_energy = 0.75
    sun.shadow_enabled = true
    arena_root.add_child(sun)

    _add_solid_box(Vector3(36.0, 0.5, 36.0), Vector3(0.0, -0.25, 0.0), Color("#182638"))
    _add_solid_box(Vector3(36.0, 5.0, 0.7), Vector3(0.0, 2.5, -18.0), Color("#25374a"))
    _add_solid_box(Vector3(36.0, 5.0, 0.7), Vector3(0.0, 2.5, 18.0), Color("#25374a"))
    _add_solid_box(Vector3(0.7, 5.0, 36.0), Vector3(-18.0, 2.5, 0.0), Color("#25374a"))
    _add_solid_box(Vector3(0.7, 5.0, 36.0), Vector3(18.0, 2.5, 0.0), Color("#25374a"))

    # Cover blocks create readable lanes without cluttering mobile rendering.
    _add_solid_box(Vector3(3.0, 1.5, 2.0), Vector3(-7.0, 0.75, -2.0), Color("#33485b"))
    _add_solid_box(Vector3(3.0, 1.5, 2.0), Vector3(7.0, 0.75, -2.0), Color("#33485b"))
    _add_solid_box(Vector3(2.0, 1.2, 3.0), Vector3(-6.0, 0.6, 9.0), Color("#40566a"))
    _add_solid_box(Vector3(2.0, 1.2, 3.0), Vector3(6.0, 0.6, 9.0), Color("#40566a"))
    _add_solid_box(Vector3(4.0, 0.9, 1.5), Vector3(0.0, 0.45, 2.5), Color("#30475c"))
    _add_solid_box(Vector3(1.6, 2.0, 1.6), Vector3(-11.0, 1.0, -11.0), Color("#40566a"))
    _add_solid_box(Vector3(1.6, 2.0, 1.6), Vector3(11.0, 1.0, -11.0), Color("#40566a"))

    _build_beacon()


func _build_beacon() -> void:
    var beacon := Node3D.new()
    beacon.name = "CaptureBeacon"
    beacon.position = BEACON_POSITION
    arena_root.add_child(beacon)

    var base := MeshInstance3D.new()
    var base_mesh := CylinderMesh.new()
    base_mesh.top_radius = 3.4
    base_mesh.bottom_radius = 3.4
    base_mesh.height = 0.12
    base.mesh = base_mesh
    base.material_override = _material(Color("#153d50"), true)
    base.position.y = 0.08
    beacon.add_child(base)

    objective_ring = MeshInstance3D.new()
    var ring_mesh := TorusMesh.new()
    ring_mesh.inner_radius = 2.8
    ring_mesh.outer_radius = 3.05
    objective_ring.mesh = ring_mesh
    objective_ring.material_override = _material(Color("#21d6d0"), true)
    objective_ring.position.y = 0.2
        beacon.add_child(objective_ring)

    objective_core = MeshInstance3D.new()
    var core_mesh := CylinderMesh.new()
    core_mesh.top_radius = 0.45
    core_mesh.bottom_radius = 0.7
    core_mesh.height = 2.8
    objective_core.mesh = core_mesh
    objective_core.material_override = _material(Color("#19c9d0"), true)
    objective_core.position.y = 1.5
    beacon.add_child(objective_core)

    var light := OmniLight3D.new()
    light.position.y = 2.2
    light.light_color = Color("#28dbe1")
    light.light_energy = 1.5
    light.omni_range = 9.0
    beacon.add_child(light)


func _build_player() -> void:
    player = CharacterBody3D.new()
    player.name = "LocalPlayer"
    player.position = Vector3(0.0, 1.0, 11.5)
    add_child(player)

    var collider := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.36
    capsule.height = 1.8
    collider.shape = capsule
    player.add_child(collider)

    camera = Camera3D.new()
    camera.name = "FirstPersonCamera"
    camera.position.y = 0.62
    camera.current = true
    camera.fov = 82.0
    player.add_child(camera)

    # A small abstract wrist display makes the first-person view feel intentional.
    var display := MeshInstance3D.new()
    var display_mesh := BoxMesh.new()
    display_mesh.size = Vector3(0.24, 0.12, 0.08)
    display.mesh = display_mesh
    display.position = Vector3(0.42, -0.34, -0.62)
    display.material_override = _material(Color("#1ed6cf"), true)
    camera.add_child(display)


func _build_hud() -> void:
    hud_layer = CanvasLayer.new()
    hud_layer.name = "HUD"
    add_child(hud_layer)

    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hud_layer.add_child(root)

    var top := PanelContainer.new()
    top.position = Vector2(20, 18)
    top.custom_minimum_size = Vector2(390, 72)
    top.add_theme_stylebox_override("panel", _panel_style(Color("#101e2c"), 0.88))
    root.add_child(top)

    var top_stack := VBoxContainer.new()
    top_stack.add_theme_constant_override("separation", 3)
    top.add_child(top_stack)

    hud_label = Label.new()
    hud_label.text = "STRIKE X  •  TRAINING"
    hud_label.add_theme_color_override("font_color", Color("#e7f3ff"))
    hud_label.add_theme_font_size_override("font_size", 18)
    top_stack.add_child(hud_label)

    score_label = Label.new()
    score_label.text = "SCORE  0"
    score_label.add_theme_color_override("font_color", Color("#26d8d0"))
    score_label.add_theme_font_size_override("font_size", 15)
    top_stack.add_child(score_label)

    objective_label = Label.new()
    objective_label.position = Vector2(22, 105)
    objective_label.add_theme_color_override("font_color", Color("#d7e8f6"))
    objective_label.add_theme_font_size_override("font_size", 16)
    root.add_child(objective_label)

    status_label = Label.new()
    status_label.position = Vector2(22, -48)
    status_label.anchor_top = 1.0
    status_label.anchor_bottom = 1.0
    status_label.add_theme_color_override("font_color", Color("#35e6db"))
    status_label.add_theme_font_size_override("font_size", 16)
    root.add_child(status_label)

    var crosshair := Label.new()
    crosshair.text = "＋"
    crosshair.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    crosshair.position = Vector2(-12, -17)
    crosshair.add_theme_color_override("font_color", Color("#e8ffff"))
    crosshair.add_theme_font_size_override("font_size", 25)
    crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root.add_child(crosshair)

    mobile_controls = Control.new()
    mobile_controls.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mobile_controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root.add_child(mobile_controls)

    var pad := Panel.new()
    pad.position = Vector2(24, -150)
    pad.anchor_top = 1.0
    pad.anchor_bottom = 1.0
    pad.size = Vector2(116, 116)
    pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
    pad.add_theme_stylebox_override("panel", _panel_style(Color("#2b5365"), 0.22, 58))
    mobile_controls.add_child(pad)

    _add_mobile_button(mobile_controls, "JUMP", Vector2(-104, -170), Vector2(88, 66), _jump)
    _add_mobile_button(mobile_controls, "DASH", Vector2(-104, -92), Vector2(88, 58), _dash)
    _add_mobile_button(mobile_controls, "PAUSE", Vector2(-105, 18), Vector2(88, 44), _toggle_pause)


func _build_menu() -> void:
    menu_overlay = Control.new()
    menu_overlay.name = "MainMenu"
    menu_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    menu_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
    hud_layer.add_child(menu_overlay)

    var shade := ColorRect.new()
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    shade.color = Color(0.015, 0.035, 0.06, 0.94)
    menu_overlay.add_child(shade)

    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    menu_overlay.add_child(center)

    var panel := PanelContainer.new()
    panel.custom_minimum_size = Vector2(430, 0)
    panel.add_theme_stylebox_override("panel", _panel_style(Color("#122438"), 0.98))
    center.add_child(panel)

    var stack := VBoxContainer.new()
    stack.add_theme_constant_override("separation", 12)
    panel.add_child(stack)

    var eyebrow := Label.new()
    eyebrow.text = "TACTICAL ARENA • SEASON ZERO"
    eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    eyebrow.add_theme_color_override("font_color", Color("#39dcd5"))
    eyebrow.add_theme_font_size_override("font_size", 13)
    stack.add_child(eyebrow)

    var title := Label.new()
    title.text = "STRIKE X"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_color_override("font_color", Color("#f1f7ff"))
    title.add_theme_font_size_override("font_size", 42)
    stack.add_child(title)

    var subtitle := Label.new()
    subtitle.text = "CONTROL THE BEACON. OWN THE ARENA."
    subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    subtitle.add_theme_color_override("font_color", Color("#9bb5c9"))
    subtitle.add_theme_font_size_override("font_size", 13)
    stack.add_child(subtitle)

    var solo_button := _make_button("SOLO TRAINING", true)
    solo_button.pressed.connect(_start_solo)
    stack.add_child(solo_button)

    var host_button := _make_button("HOST ROOM  •  PORT 7777")
    host_button.pressed.connect(_host_room)
    stack.add_child(host_button)

    var address_label := Label.new()
    address_label.text = "SERVER IP ADDRESS"
    address_label.add_theme_color_override("font_color", Color("#a9c2d4"))
    address_label.add_theme_font_size_override("font_size", 12)
    stack.add_child(address_label)

    address_input = LineEdit.new()
    address_input.text = "127.0.0.1"
    address_input.placeholder_text = "e.g. 192.168.1.10"
    address_input.custom_minimum_size = Vector2(0, 42)
    stack.add_child(address_input)

    var join_button := _make_button("JOIN ROOM")
    join_button.pressed.connect(_join_room)
    stack.add_child(join_button)

    menu_status_label = Label.new()
    menu_status_label.text = "ANDROID • GODOT 4.8 • DIRECT IP MULTIPLAYER"
    menu_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    menu_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    menu_status_label.add_theme_color_override("font_color", Color("#7d9aaf"))
    menu_status_label.add_theme_font_size_override("font_size", 11)
    stack.add_child(menu_status_label)


func _build_pause_overlay() -> void:
    pause_overlay = Control.new()
    pause_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    pause_overlay.visible = false
    pause_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
    hud_layer.add_child(pause_overlay)

    var shade := ColorRect.new()
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    shade.color = Color(0.01, 0.025, 0.045, 0.82)
    pause_overlay.add_child(shade)

    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    pause_overlay.add_child(center)

    var panel := PanelContainer.new()
    panel.custom_minimum_size = Vector2(300, 0)
    panel.add_theme_stylebox_override("panel", _panel_style(Color("#122438"), 0.98))
    center.add_child(panel)

    var stack := VBoxContainer.new()
    stack.add_theme_constant_override("separation", 12)
    panel.add_child(stack)

    var title := Label.new()
    title.text = "PAUSED"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_color_override("font_color", Color("#f1f7ff"))
    title.add_theme_font_size_override("font_size", 30)
    stack.add_child(title)

    var resume := _make_button("RESUME", true)
    resume.pressed.connect(_toggle_pause)
    stack.add_child(resume)

    var menu := _make_button("MAIN MENU")
    menu.pressed.connect(_return_to_menu)
    stack.add_child(menu)


func _add_mobile_button(parent: Control, title: String, offset: Vector2, dimensions: Vector2, action: Callable) -> void:
    var button := _make_button(title, title == "JUMP")
    button.anchor_left = 1.0
    button.anchor_right = 1.0
    button.anchor_top = 1.0
    button.anchor_bottom = 1.0
    button.position = offset
    button.size = dimensions
    button.pressed.connect(action)
    parent.add_child(button)


func _make_button(title: String, primary: bool = false) -> Button:
    var button := Button.new()
    button.text = title
    button.custom_minimum_size = Vector2(0, 48)
    button.add_theme_font_size_override("font_size", 15)
    button.add_theme_color_override("font_color", Color("#f2fbff"))
    var normal_color := Color("#087d83") if primary else Color("#263f54")
    button.add_theme_stylebox_override("normal", _panel_style(normal_color, 1.0, 8))
    button.add_theme_stylebox_override("hover", _panel_style(normal_color.lightened(0.12), 1.0, 8))
    button.add_theme_stylebox_override("pressed", _panel_style(Color("#0d5964"), 1.0, 8))
    return button


func _panel_style(color: Color, alpha: float = 1.0, corner: int = 10) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = Color(color.r, color.g, color.b, alpha)
    style.border_color = Color("#31546b")
    style.set_border_width_all(1)
    style.set_corner_radius_all(corner)
    style.content_margin_left = 14.0
    style.content_margin_right = 14.0
    style.content_margin_top = 10.0
    style.content_margin_bottom = 10.0
    return style


func _material(color: Color, emissive: bool = false) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.metallic = 0.28
    material.roughness = 0.56
    if emissive:
        material.emission_enabled = true
        material.emission = color
        material.emission_energy_multiplier = 1.25
    return material


func _add_solid_box(size_value: Vector3, position_value: Vector3, color: Color) -> StaticBody3D:
    var body := StaticBody3D.new()
    body.position = position_value
    var mesh_instance := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size_value
    mesh_instance.mesh = mesh
    mesh_instance.material_override = _material(color)
    body.add_child(mesh_instance)

    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size_value
    collision.shape = shape
    body.add_child(collision)
    arena_root.add_child(body)
    return body


func _spawn_bots() -> void:
    _clear_bots()
    for index in range(3):
        var bot := Node3D.new()
        bot.name = "TrainingRunner_%d" % index
        var body := MeshInstance3D.new()
        var mesh := CapsuleMesh.new()
        mesh.radius = 0.34
        mesh.height = 1.65
        body.mesh = mesh
        body.material_override = _material(Color.from_hsv(0.48 + index * 0.12, 0.68, 0.9), true)
        body.position.y = 0.9
        bot.add_child(body)

        var marker := MeshInstance3D.new()
        var marker_mesh := SphereMesh.new()
        marker_mesh.radius = 0.12
        marker_mesh.height = 0.24
        marker.mesh = marker_mesh
        marker.position.y = 1.85
        marker.material_override = _material(Color("#d5faff"), true)
        bot.add_child(marker)

        var origin := Vector3(-9.0 + index * 9.0, 0.0, -1.0 - index * 3.0)
        bot.position = origin
        arena_root.add_child(bot)
        bots.append(bot)
        bot_origins.append(origin)


func _clear_bots() -> void:
    for bot in bots:
        if is_instance_valid(bot):
            bot.queue_free()
    bots.clear()
    bot_origins.clear()


func _animate_world(delta: float) -> void:
    if objective_ring:
        objective_ring.rotation.y += delta * 0.55
    if objective_core:
        objective_core.rotation.y -= delta * 0.35

    for index in range(bots.size()):
        var bot := bots[index]
        var origin := bot_origins[index]
        bot.position.x = origin.x + sin(round_time * 0.75 + index * 2.0) * 2.2
        bot.position.z = origin.z + cos(round_time * 0.5 + index) * 1.8
        bot.rotation.y = sin(round_time + index) * 0.25


func _start_solo() -> void:
    _disconnect_network()
    game_mode = "solo"
    is_network_session = false
    is_server_session = false
    network_status = "SOLO TRAINING"
    _spawn_bots()
    _begin_match()


func _host_room() -> void:
    _disconnect_network()
    var peer := ENetMultiplayerPeer.new()
    var error := peer.create_server(PORT, MAX_CLIENTS)
    if error != OK:
        menu_status_label.text = "HOST ERROR: %s" % error_string(error)
        return

    multiplayer.multiplayer_peer = peer
    if not multiplayer.peer_connected.is_connected(_on_peer_connected):
        multiplayer.peer_connected.connect(_on_peer_connected)
    if not multiplayer.peer_disconnected.is_connected(_on_peer_disconnected):
        multiplayer.peer_disconnected.connect(_on_peer_disconnected)
    game_mode = "online"
    is_network_session = true
    is_server_session = true
    network_status = "HOSTING • PORT %d" % PORT
    _clear_bots()
    player_positions.clear()
    player_scores.clear()
    player_scores[1] = 0
    _begin_match()


func _join_room() -> void:
    _disconnect_network()
    var address := address_input.text.strip_edges()
    if address.is_empty():
        menu_status_label.text = "ENTER A SERVER IP ADDRESS"
        return

    var peer := ENetMultiplayerPeer.new()
    var error := peer.create_client(address, PORT)
    if error != OK:
        menu_status_label.text = "CONNECT ERROR: %s" % error_string(error)
        return

    multiplayer.multiplayer_peer = peer
    if not multiplayer.connected_to_server.is_connected(_on_connected_to_server):
        multiplayer.connected_to_server.connect(_on_connected_to_server)
    if not multiplayer.connection_failed.is_connected(_on_connection_failed):
        multiplayer.connection_failed.connect(_on_connection_failed)
    if not multiplayer.server_disconnected.is_connected(_on_server_disconnected):
        multiplayer.server_disconnected.connect(_on_server_disconnected)
    menu_status_label.text = "CONNECTING TO %s:%d ..." % [address, PORT]


func _on_connected_to_server() -> void:
    game_mode = "online"
    is_network_session = true
    is_server_session = false
    network_status = "CONNECTED"
    _clear_bots()
    _begin_match()
    _net_request_snapshot.rpc_id(1)


func _on_connection_failed() -> void:
    network_status = "CONNECTION FAILED"
    _disconnect_network()
    _show_menu()
    menu_status_label.text = network_status


func _on_server_disconnected() -> void:
    network_status = "SERVER DISCONNECTED"
    _disconnect_network()
    _show_menu()
    menu_status_label.text = network_status


func _on_peer_connected(peer_id: int) -> void:
    if not is_server_session:
        return
    player_scores[peer_id] = 0
    player_positions[peer_id] = Vector3.ZERO
    _net_receive_player.rpc_id(peer_id, 1, player.global_position, yaw)
    for existing_id in player_positions.keys():
        if int(existing_id) == peer_id:
            continue
        _net_receive_player.rpc_id(peer_id, int(existing_id), player_positions[existing_id], 0.0)
    _net_receive_score.rpc(peer_id, 0)


func _on_peer_disconnected(peer_id: int) -> void:
    player_positions.erase(peer_id)
    player_scores.erase(peer_id)
    _net_remove_player.rpc(peer_id)


func _disconnect_network() -> void:
    if multiplayer.multiplayer_peer:
        multiplayer.multiplayer_peer.close()
    multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
    is_network_session = false
    is_server_session = false
    player_positions.clear()
    player_scores.clear()
    for peer_id in remote_players.keys():
        var remote = remote_players[peer_id]
        if is_instance_valid(remote):
            remote.queue_free()
    remote_players.clear()


func _begin_match() -> void:
    game_state = "playing"
    local_score = 0
    capture_timer = 0.0
    round_time = 0.0
    player.position = Vector3(0.0, 1.0, 11.5)
    player.velocity = Vector3.ZERO
    yaw = 0.0
    pitch = -0.08
    player.rotation.y = yaw
    camera.rotation.x = pitch
    menu_overlay.visible = false
    pause_overlay.visible = false
    mobile_controls.visible = true
    objective_label.text = "OBJECTIVE: HOLD THE BEACON TO EARN POINTS"
    status_label.text = network_status
    status_timer = 3.0
    if is_network_session and is_server_session:
        player_positions[1] = player.global_position
        player_scores[1] = 0
    if not OS.has_feature("android"):
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    _update_hud()


func _show_menu() -> void:
    game_state = "menu"
    menu_overlay.visible = true
    pause_overlay.visible = false
    mobile_controls.visible = false
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    menu_status_label.text = "ANDROID • GODOT 4.8 • DIRECT IP MULTIPLAYER"


func _return_to_menu() -> void:
    _disconnect_network()
    _clear_bots()
    network_status = "OFFLINE"
    _show_menu()


func _toggle_pause() -> void:
    if game_state == "playing":
        game_state = "paused"
        pause_overlay.visible = true
        mobile_controls.visible = false
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    elif game_state == "paused":
        game_state = "playing"
        pause_overlay.visible = false
        mobile_controls.visible = true
        if not OS.has_feature("android"):
            Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _jump() -> void:
    if game_state == "playing" and player.is_on_floor():
        player.velocity.y = JUMP_SPEED


func _dash() -> void:
    if game_state != "playing" or dash_cooldown > 0.0:
        return
    var direction := Vector3(touch_move.x, 0.0, touch_move.y).rotated(Vector3.UP, yaw)
    if direction.length_squared() < 0.01:
        direction = -player.global_transform.basis.z
    dash_direction = direction.normalized()
    dash_timer = 0.22
    dash_cooldown = 1.25


func _update_capture(delta: float) -> void:
    if game_mode == "solo":
        var distance := Vector2(
            player.global_position.x - BEACON_POSITION.x,
            player.global_position.z - BEACON_POSITION.z
        ).length()
        if distance <= BEACON_RADIUS:
            if capture_timer <= 0.0:
                _award_point(1)
                capture_timer = POINT_INTERVAL
        return

    if not is_network_session:
        return

    if is_server_session:
        player_positions[1] = player.global_position
        host_broadcast_timer -= delta
        if host_broadcast_timer <= 0.0:
            host_broadcast_timer = NETWORK_SEND_INTERVAL
            _net_receive_player.rpc(1, player.global_position, yaw)

        if capture_timer <= 0.0:
            var occupants: Array[int] = []
            for peer_key in player_positions.keys():
                var position: Vector3 = player_positions[peer_key]
                var distance := Vector2(position.x - BEACON_POSITION.x, position.z - BEACON_POSITION.z).length()
                if distance <= BEACON_RADIUS:
                    occupants.append(int(peer_key))
            if occupants.size() == 1:
                var owner_id := occupants[0]
                var next_score := int(player_scores.get(owner_id, 0)) + 1
                player_scores[owner_id] = next_score
                _net_receive_score.rpc(owner_id, next_score)
                capture_timer = POINT_INTERVAL


func _award_point(peer_id: int) -> void:
    if peer_id == 1 and not is_network_session:
        local_score += 1
        score_label.text = "SCORE  %d" % local_score
        _set_status("BEACON CAPTURED  •  +1 POINT", 1.2)


func _update_network(delta: float) -> void:
    if not is_network_session or is_server_session or game_state != "playing":
        return
    net_send_timer -= delta
    if net_send_timer <= 0.0:
        net_send_timer = NETWORK_SEND_INTERVAL
        _net_send_pose.rpc_id(1, player.global_position, yaw)


@rpc("any_peer", "unreliable")
func _net_send_pose(position: Vector3, player_yaw: float) -> void:
    if not multiplayer.is_server():
        return
    var sender_id := multiplayer.get_remote_sender_id()
    if sender_id <= 1:
        return
    player_positions[sender_id] = position
    _net_receive_player.rpc(sender_id, position, player_yaw)


@rpc("any_peer", "reliable")
func _net_request_snapshot() -> void:
    if not multiplayer.is_server():
        return
    var sender_id := multiplayer.get_remote_sender_id()
    _net_receive_player.rpc_id(sender_id, 1, player.global_position, yaw)
    for peer_key in player_positions.keys():
        var peer_id := int(peer_key)
        if peer_id == sender_id or peer_id == 1:
            continue
        _net_receive_player.rpc_id(sender_id, peer_id, player_positions[peer_id], 0.0)
    for score_key in player_scores.keys():
        _net_receive_score.rpc_id(sender_id, int(score_key), int(player_scores[score_key]))


@rpc("authority", "call_local", "unreliable")
func _net_receive_player(peer_id: int, position: Vector3, player_yaw: float) -> void:
    if peer_id == multiplayer.get_unique_id():
        return
    var avatar: Node3D = remote_players.get(peer_id)
    if not is_instance_valid(avatar):
        avatar = _create_remote_avatar(peer_id)
        remote_players[peer_id] = avatar
    avatar.global_position = position
    avatar.rotation.y = player_yaw


func _create_remote_avatar(peer_id: int) -> Node3D:
    var avatar := Node3D.new()
    avatar.name = "RemotePlayer_%d" % peer_id

    var body := MeshInstance3D.new()
    var capsule := CapsuleMesh.new()
    capsule.radius = 0.36
    capsule.height = 1.8
    body.mesh = capsule
    body.material_override = _material(Color.from_hsv(float(peer_id % 10) / 10.0, 0.7, 0.95), true)
    body.position.y = 0.9
    avatar.add_child(body)

    var marker := MeshInstance3D.new()
    var marker_mesh := SphereMesh.new()
    marker_mesh.radius = 0.1
    marker_mesh.height = 0.2
    marker.mesh = marker_mesh
    marker.position.y = 1.95
    marker.material_override = _material(Color("#f0fbff"), true)
    avatar.add_child(marker)

    arena_root.add_child(avatar)
    return avatar


@rpc("authority", "call_local", "reliable")
func _net_receive_score(peer_id: int, new_score: int) -> void:
    player_scores[peer_id] = new_score
    _update_hud()


@rpc("authority", "call_local", "reliable")
func _net_remove_player(peer_id: int) -> void:
    if remote_players.has(peer_id):
        var avatar = remote_players[peer_id]
        if is_instance_valid(avatar):
            avatar.queue_free()
        remote_players.erase(peer_id)


func _update_hud() -> void:
    if game_mode == "solo":
        score_label.text = "SCORE  %d" % local_score
        hud_label.text = "STRIKE X  •  SOLO TRAINING"
    else:
        hud_label.text = "STRIKE X  •  ONLINE  •  %d/%d PLAYERS" % [
            remote_players.size() + 1, MAX_CLIENTS
        ]
        var rows: Array[String] = []
        for peer_key in player_scores.keys():
            rows.append("P%d  %d" % [int(peer_key), int(player_scores[peer_key])])
        rows.sort()
        score_label.text = PackedStringArray(rows).join("   ")
    var distance := Vector2(
        player.global_position.x - BEACON_POSITION.x,
        player.global_position.z - BEACON_POSITION.z
    ).length()
    if distance <= BEACON_RADIUS:
        objective_label.text = "BEACON CONTROLLED  •  HOLD POSITION"
    else:
        objective_label.text = "OBJECTIVE: MOVE TO THE CENTER BEACON"


func _set_status(message: String, duration: float = 1.8) -> void:
    status_label.text = message
    status_timer = duration
