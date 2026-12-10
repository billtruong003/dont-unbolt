extends SceneTree

func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()

	var player := PlayerController.new()
	root.add_child(player)
	await process_frame

	var eb := root.get_node("EventBus")
	var seen_modes: Array[StringName] = []
	eb.player_mode_changed.connect(func(m: StringName) -> void: seen_modes.append(m))

	t.assert_eq(player.mode, &"SEATED", "Initial mode is SEATED")
	player.apply_look_delta(10.0, 10.0)
	t.assert_true(absf(player.yaw) <= PlayerController.SEATED_YAW_LIMIT + 0.001, "Seated yaw clamped")
	t.assert_true(absf(player.pitch) <= PlayerController.SEATED_PITCH_LIMIT + 0.001, "Seated pitch clamped")

	player.set_mode(&"WALKING")
	t.assert_eq(player.mode, &"WALKING", "Mode switched to WALKING")
	player.toggle_flashlight()
	t.assert_true(player.flashlight_on, "Flashlight toggled ON")
	player.set_mode(&"PEEPHOLE")
	t.assert_eq(player.mode, &"PEEPHOLE", "Mode switched to PEEPHOLE")
	t.assert_true(not player.flashlight_on, "Flashlight turns off in PEEPHOLE")
	player.set_mode(&"SEATED")

	t.assert_eq(seen_modes.size(), 3, "3 mode_changed signals emitted")
	t.assert_true((player.camera_rig.camera.cull_mask & 2) == 0, "Player camera excludes MirrorOnly Layer 2")

	player.step_stamina(2.0, true, true)
	t.assert_eq(player.stamina, 50.0, "Stamina drained 25/s * 2s = 50")
	player.step_stamina(2.0, false, false)
	t.assert_eq(player.stamina, 82.0, "Stamina regenerated 16/s * 2s = +32 -> 82")

	var inter := Interactable.new()
	var fired := [false]
	inter.interacted.connect(func(_a: Node) -> void: fired[0] = true)
	root.add_child(inter)
	inter.on_interact_start(player)
	t.assert_true(fired[0], "Instant Interactable fired on_interact_complete")

	inter.queue_free()
	player.queue_free()
	await process_frame

	quit(t.finish("test_p1_player"))
