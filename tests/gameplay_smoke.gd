extends SceneTree

func _initialize() -> void:
	call_deferred("_run_tests")


func _expect(condition: bool, description: String) -> bool:
	if not condition:
		push_error("SNOWFALL_GAMEPLAY_SMOKE_FAIL: " + description)
		quit(1)
		return false
	return true


func _run_tests() -> void:
	var packed: PackedScene = load("res://Main.tscn")
	if not _expect(packed != null, "Main.tscn must load"):
		return

	var game := packed.instantiate()
	root.add_child(game)
	await process_frame

	if not _expect(game.get("game_state") == "menu", "The game must open on its main menu"):
		return
	if not _expect(game.has_method("_start_game"), "The game must expose _start_game()"):
		return
	if not _expect(game.has_method("_collect_crystal"), "The game must expose _collect_crystal()"):
		return
	if not _expect(game.has_method("_activate_nearby_beacon"), "The game must expose _activate_nearby_beacon()"):
		return
	if not _expect(game.has_method("_damage_guardian"), "The game must expose _damage_guardian()"):
		return
	if not _expect(game.get("crystals").size() == 6, "The world must contain six crystals"):
		return
	if not _expect(game.get("beacons").size() == 3, "The world must contain three beacons"):
		return

	game.call("_start_game")
	await process_frame
	if not _expect(game.get("game_state") == "playing", "Start button must enter the playing state"):
		return

	# Activating far from a beacon and without energy must not spend or unlock anything.
	game.position = Vector3.ZERO
	game.get("player").position = Vector3(0, 0, 4)
	game.call("_activate_nearby_beacon")
	if not _expect(int(game.get("beacons_activated")) == 0, "A distant beacon must not activate"):
		return
	if not _expect(int(game.get("crystal_energy")) == 0, "An invalid activation must not change energy"):
		return

	# Duplicate collection of the same object must grant energy only once.
	var first_crystal: Node3D = game.get("crystals")[0]
	game.call("_collect_crystal", first_crystal)
	game.call("_collect_crystal", first_crystal)
	if not _expect(int(game.get("crystals_collected")) == 1, "A crystal must not be collected twice"):
		return
	if not _expect(int(game.get("crystal_energy")) == 1, "A duplicate collection must not grant duplicate energy"):
		return

	for i in range(5):
		var available: Array = game.get("crystals")
		if not _expect(not available.is_empty(), "The remaining five crystals must be available"):
			return
		game.call("_collect_crystal", available[0])
	if not _expect(int(game.get("crystals_collected")) == 6, "All six crystals must be collectible"):
		return
	if not _expect(int(game.get("crystal_energy")) == 6, "Each crystal must grant one energy unit"):
		return

	game.call("_toggle_pause")
	if not _expect(game.get("game_state") == "paused", "Pause must stop the game state"):
		return
	game.call("_toggle_pause")
	if not _expect(game.get("game_state") == "playing", "Resume must restore the playing state"):
		return

	for beacon in game.get("beacons"):
		game.get("player").position = beacon.position
		game.call("_activate_nearby_beacon")
		game.call("_activate_nearby_beacon")
	if not _expect(int(game.get("beacons_activated")) == 3, "Three beacons must be activatable once each"):
		return
	if not _expect(int(game.get("crystal_energy")) == 0, "Each beacon must consume exactly two energy units"):
		return

	for i in range(4):
		game.call("_damage_guardian")
	if not _expect(int(game.get("guardian_hp")) == 0, "The guardian must be defeated after four hits"):
		return
	if not _expect(game.get("game_state") == "won", "All objectives complete must produce a victory"):
		return

	game.queue_free()
	await process_frame
	print("SNOWFALL_GAMEPLAY_SMOKE_OK")
	quit(0)
