extends SceneTree

func _initialize() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	var packed: PackedScene = load("res://Main.tscn")
	assert(packed != null, "Main.tscn must load")
	var game := packed.instantiate()
	root.add_child(game)
	await process_frame

	assert(game.get("game_state") == "menu", "The game must open on its main menu")
	assert(game.has_method("_start_game"), "The game must expose _start_game()")
	assert(game.has_method("_collect_crystal"), "The game must expose _collect_crystal()")
	assert(game.has_method("_activate_nearby_beacon"), "The game must expose _activate_nearby_beacon()")
	assert(game.has_method("_damage_guardian"), "The game must expose _damage_guardian()")

	game.call("_start_game")
	await process_frame
	assert(game.get("game_state") == "playing", "Start button must enter the playing state")

	for i in range(6):
		var crystals: Array = game.get("crystals")
		assert(not crystals.is_empty(), "Six crystals must be available")
		game.call("_collect_crystal", crystals[0])
	assert(int(game.get("crystals_collected")) == 6, "All six crystals must be collectible")
	assert(int(game.get("crystal_energy")) == 6, "Each crystal must grant one energy unit")

	for beacon in game.get("beacons"):
		game.get("player").position = beacon.position
		game.call("_activate_nearby_beacon")
	assert(int(game.get("beacons_activated")) == 3, "Three beacons must be activatable")
	assert(int(game.get("crystal_energy")) == 0, "Each beacon must consume exactly two energy units")

	for i in range(4):
		game.call("_damage_guardian")
	assert(int(game.get("guardian_hp")) == 0, "The guardian must be defeated after four hits")
	game.call("_check_win_condition")
	assert(game.get("game_state") == "won", "All objectives complete must produce a victory")

	game.queue_free()
	await process_frame
	print("SNOWFALL_GAMEPLAY_SMOKE_OK")
	quit(0)
