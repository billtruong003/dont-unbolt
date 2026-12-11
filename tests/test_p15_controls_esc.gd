extends SceneTree


func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var gs := root.get_node("GameState")
	gs.start_shift(&"standard", 15001)
	gs.play_cold_open = false
	var scene := (load("res://scenes/apartment_shift.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	var player := scene.get_node("SubViewportContainer/SubViewport/Player") as PlayerController
	var pause := scene.get_node("FxOverlay/PauseMenu") as PauseMenu
	var note := scene.get_node("FxOverlay/NoteOverlay") as NoteOverlay
	player.set_mode(&"CRT_FOCUS")
	pause.handle_back()
	t.assert_true(player.mode == &"SEATED" and not paused, "Back leaves CRT focus first")
	player.set_mode(&"PEEPHOLE")
	pause.handle_back()
	t.assert_true(player.mode == &"WALKING" and not paused, "Back leaves the peephole first")
	note.open_rules_note()
	pause.handle_back()
	t.assert_true(not note.visible and not paused, "Back dismisses the rule sheet without pausing")
	pause.handle_back()
	t.assert_true(pause.visible and paused, "Back pauses once the player is free")
	pause.handle_back()
	t.assert_true(not pause.visible and not paused, "Back at pause resumes play")
	var right_click := InputEventMouseButton.new()
	right_click.button_index = MOUSE_BUTTON_RIGHT
	right_click.pressed = true
	t.assert_true(PlayerController.is_back_input(right_click), "RMB shares the Back command")
	player.set_mode(&"JUMPSCARE")
	t.assert_true(not pause.handle_back(), "Back during a cinematic does not change mode")
	gs.shift_active = false
	scene.queue_free()
	await process_frame
	quit(t.finish("test_p15_controls_esc"))
