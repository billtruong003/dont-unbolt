extends SceneTree


func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var gs := root.get_node("GameState")

	# 1. Verify full 3-shot slow-burn 3D Cold Open sequence transitions seamlessly into SEATED 12:00 AM + FTUE Ringing!
	gs.play_cold_open = false
	gs.start_shift(&"standard", 807)
	var scene := (load("res://scenes/apartment_shift.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame

	var sv := scene.get_node("SubViewportContainer/SubViewport")
	var player := sv.get_node("Player") as PlayerController
	var door := sv.get_node("SafeRoom/IronDoor") as DoorController
	var hud := scene.get_node("FxOverlay/HUD") as HudController
	var ftue := scene.get_node("Systems/FtuePhone") as FtuePhone
	var fx := scene.get_node("FxOverlay")

	var cod := ColdOpenDirector.new()
	cod.fast_mode = true
	fx.add_child(cod)
	await cod.play_sequence(player, door, hud, ftue)

	t.assert_eq(cod.shots_visited.size(), 3, "ColdOpenDirector traversed all 3 slow-burn 3D dolly shots (Gate, Stairwell Slab, Threshold->Seat)")
	t.assert_eq(player.mode, &"SEATED", "Shot 3 merged seamlessly into SEATED player mode with 0 cut")
	t.assert_true(not door.is_open, "IronDoor latched shut at 12:00 AM shift start")
	t.assert_true(not hud.cold_open_active, "HUD restored cleanly after cold open")
	t.assert_eq(ftue.step, FtuePhone.Step.RINGING, "Desk phone starts ringing immediately as cold open finishes")
	t.assert_true(gs.shift_active and gs.in_game_hours < 0.05, "Shift clock starts fresh at 12:00 AM after intro finishes")

	# 2. Verify instant fast-forward skip support
	var cod2 := ColdOpenDirector.new()
	cod2.fast_mode = false
	fx.add_child(cod2)
	cod2.call_deferred("request_skip")
	await cod2.play_sequence(player, door, hud, ftue)
	t.assert_eq(player.mode, &"SEATED", "Fast-forward skip transitions cleanly into SEATED gameplay")

	gs.shift_active = false
	scene.queue_free()
	await create_timer(0.12).timeout
	quit(t.finish("test_p8_cold_open"))
