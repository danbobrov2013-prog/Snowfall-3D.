extends SceneTree

func _initialize() -> void:
    call_deferred("_run")


func _check(condition: bool, message: String) -> bool:
    if condition:
        return true
    push_error("STRIKE_X_TEST_FAILED: " + message)
    quit(1)
    return false


func _run() -> void:
    var packed: PackedScene = load("res://Main.tscn")
    if not _check(packed != null, "Main.tscn loads"):
        return

    var game := packed.instantiate()
    root.add_child(game)
    await process_frame

    if not _check(game.get("game_state") == "menu", "game starts in menu"):
        return
    if not _check(game.get("player") is CharacterBody3D, "first-person player is created"):
        return
    if not _check(game.get("camera") is Camera3D, "first-person camera is created"):
        return
    if not _check(game.get("objective_ring") is MeshInstance3D, "capture beacon is built"):
        return
    if not _check(game.has_method("_start_solo"), "solo entry point exists"):
        return
    if not _check(game.has_method("_host_room"), "multiplayer host entry point exists"):
        return
    if not _check(game.has_method("_join_room"), "multiplayer join entry point exists"):
        return

    game.call("_start_solo")
    if not _check(game.get("game_state") == "playing", "solo starts gameplay"):
        return
    if not _check(game.get("bots").size() == 3, "solo training runners spawn"):
        return

    game.get("player").global_position = Vector3(0.0, 1.0, -7.0)
    game.set("capture_timer", 0.0)
    game.call("_update_capture", 0.016)
    if not _check(int(game.get("local_score")) == 1, "standing on the beacon earns a point"):
        return

    game.call("_toggle_pause")
    if not _check(game.get("game_state") == "paused", "pause overlay stops the match"):
        return
    game.call("_toggle_pause")
    if not _check(game.get("game_state") == "playing", "resume returns to the match"):
        return

    game.call("_return_to_menu")
    if not _check(game.get("game_state") == "menu", "return to menu resets session state"):
        return

    game.free()
    await process_frame
    print("STRIKE_X_SMOKE_OK")
    quit(0)
