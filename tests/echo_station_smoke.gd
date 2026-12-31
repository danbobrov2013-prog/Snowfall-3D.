extends SceneTree

func _initialize() -> void:
	call_deferred("_run_tests")


func _check(condition: bool, message: String) -> bool:
	if condition:
		return true
	push_error("ECHO_STATION_TEST_FAILED: " + message)
	quit(1)
	return false


func _run_tests() -> void:
	var packed: PackedScene = load("res://Main.tscn")
	if not _check(packed != null, "Main.tscn must load"):
		return
	var game := packed.instantiate()
	root.add_child(game)
	await process_frame

	if not _check(game.get("game_state") == "menu", "the game starts in menu"):
		return
	if not _check(game.get("terminals").size() == 3, "exactly three terminals exist"):
		return
	if not _check(game.get("code_labels").size() == 3, "three echo clue displays exist"):
		return
	var first_clue: Node3D = game.get("code_labels")[0]
	if not _check(first_clue.get_child_count() == 3, "each echo clue is built from three 3D symbols"):
		return
	var first_marker: MeshInstance3D = game.get("hologram_markers")[0]
	if not _check(first_marker.get_parent() == game, "hidden echo markers belong to the station scene"):
		return
	if not _check(game.has_method("_start_game"), "start method exists"):
		return
	if not _check(game.has_method("_pulse_echo"), "echo pulse method exists"):
		return
	if not _check(game.has_method("_begin_terminal"), "terminal interaction method exists"):
		return
	if not _check(game.has_method("_submit_symbol"), "symbol input method exists"):
		return

	game.call("_start_game")
	if not _check(game.get("game_state") == "playing", "start enters playing"):
		return
	if not _check(game.get("archive_shards").size() == 3, "three hidden archive fragments exist"):
		return
	if not _check(game.get("boss") != null and game.get("reactor_console") != null, "final reactor mission is built"):
		return
	if not _check(game.get("checkpoints").size() == 5, "reactor arena has its own checkpoint"):
		return
	if not _check(game.get("headlamp") != null, "the explorer has a headlamp"):
		return
	var original_light_state: bool = game.get("headlamp").visible
	game.call("_toggle_flashlight")
	if not _check(game.get("headlamp").visible != original_light_state, "flashlight can be toggled"):
		return
	game.call("_toggle_flashlight")

	for archive_index in range(3):
		var shard: Node3D = game.get("archive_shards")[archive_index]
		game.get("player").global_position = shard.global_position
		game.set("echo_cooldown", 0.0)
		game.call("_pulse_echo")
		if not _check(shard.visible, "ECHO reveals archive fragment %d" % archive_index):
			return
		game.call("_try_interact")
		if not _check(game.get("archive_collected")[archive_index], "archive fragment %d can be collected" % archive_index):
			return
	if not _check(game.call("_count_archive_fragments") == 3, "all archive fragments unlock the hidden route"):
		return

	# Let the last pulse expire before checking the terminal lock.
	game.set("echo_timer", 0.0)
	game.call("_set_echo_visibility", false)

	# A terminal cannot be used without a fresh echo scan.
	game.get("player").global_position = game.get("terminals")[0].global_position
	game.call("_begin_terminal", 0)
	if not _check(game.get("game_state") == "playing", "terminal stays locked without echo"):
		return

	# Wrong input exits the panel without unlocking the door.
	game.set("echo_cooldown", 0.0)
	game.call("_pulse_echo")
	game.call("_begin_terminal", 0)
	if not _check(game.get("game_state") == "puzzle", "echo reveals the first terminal"):
		return
	game.call("_submit_symbol", 2)
	if not _check(game.get("game_state") == "playing", "wrong code closes the panel"):
		return
	if not _check(not game.get("terminal_solved")[0], "wrong code cannot solve a terminal"):
		return

	for terminal_index in range(3):
		game.get("player").global_position = game.get("terminals")[terminal_index].global_position
		game.set("echo_cooldown", 0.0)
		game.call("_pulse_echo")
		game.call("_begin_terminal", terminal_index)
		if not _check(game.get("game_state") == "puzzle", "terminal %d opens after echo" % terminal_index):
			return
		for symbol in game.get("terminal_codes")[terminal_index]:
			game.call("_submit_symbol", symbol)
		if not _check(game.get("terminal_solved")[terminal_index], "terminal %d accepts its code" % terminal_index):
			return
		if not _check(game.get("game_state") == "playing", "solved terminal returns to exploration"):
			return

	if not _check(game.get("exit_unlocked"), "three terminals unlock the exit"):
		return
	game.get("player").global_position = game.get("exit_position")
	game.call("_interact_exit")
	if not _check(game.get("game_state") == "playing", "the elevator enters the final reactor mission"):
		return
	if not _check(game.get("boss_active") and game.get("boss").visible, "WARDEN 13 appears in the reactor chamber"):
		return
	if not _check(game.get("boss_health") == 3, "guardian begins with three armor layers"):
		return

	# The guardian cannot be damaged while its shield is closed.
	game.get("player").global_position = game.get("boss").global_position + Vector3(0, -1.1, -3.0)
	game.call("_try_interact")
	if not _check(game.get("boss_health") == 3, "closed guardian armor blocks attacks"):
		return

	# The shockwave damages the player and returns them to the reactor checkpoint.
	game.set("drone_hit_cooldown", 0.0)
	game.call("_trigger_boss_attack")
	if not _check(int(game.get("signal_integrity")) == 2, "guardian shockwave removes one signal integrity"):
		return
	if not _check(game.get("player").global_position == game.get("checkpoints")[4], "guardian hit respawns at the reactor checkpoint"):
		return
	game.set("drone_hit_cooldown", 0.0)

	# Echo opens the core; interaction removes one armor layer.
	for expected_health in [2, 1, 0]:
		game.get("player").global_position = game.get("boss").global_position + Vector3(0, -1.1, -3.0)
		game.set("echo_cooldown", 0.0)
		game.call("_pulse_echo")
		if not _check(game.get("boss_vulnerability_timer") > 0.0, "ECHO exposes the guardian core"):
			return
		game.call("_try_interact")
		if not _check(game.get("boss_health") == expected_health, "guardian armor layer reduced to %d" % expected_health):
			return

	if not _check(game.get("boss_defeated") and not game.get("boss_active"), "defeating the guardian unlocks the reactor console"):
		return
	if not _check(game.get("reactor_console").visible, "reactor shutdown console appears after the boss"):
		return
	game.get("player").global_position = game.get("reactor_console").global_position + Vector3(0, 0.95, 2.0)
	game.call("_try_interact")
	if not _check(game.get("game_state") == "won", "using the reactor console completes the final mission"):
		return
	if not _check(game.get("message_label").text.contains("СКРЫТАЯ КОНЦОВКА"), "all archive fragments unlock the secret ending after the final boss"):
		return

	game.call("_restart_game")
	game.call("_toggle_pause")
	if not _check(game.get("game_state") == "paused", "pause stops the game"):
		return
	game.call("_toggle_pause")
	if not _check(game.get("game_state") == "playing", "resume returns to play"):
		return

	game.call("_register_drone_hit")
	game.set("drone_hit_cooldown", 0.0)
	game.call("_register_drone_hit")
	if not _check(int(game.get("signal_integrity")) == 1, "two drone hits leave one integrity"):
		return
	game.set("drone_hit_cooldown", 0.0)
	game.call("_register_drone_hit")
	if not _check(game.get("game_state") == "lost", "third drone hit causes defeat"):
		return

	game.free()
	await process_frame
	RenderingServer.force_sync()
	await process_frame
	print("ECHO_STATION_SMOKE_OK")
	quit(0)
