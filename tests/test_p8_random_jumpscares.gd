extends SceneTree


func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var gs := root.get_node("GameState")
	gs.scare_decks.clear()
	gs.start_shift(&"standard", 804)

	var scene := (load("res://scenes/apartment_shift.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame

	var sv := scene.get_node("SubViewportContainer/SubViewport")
	var player := sv.get_node("Player") as PlayerController
	var js := scene.get_node("Systems/JumpscareDirector") as JumpscareDirector
	js.fast_choreo = true

	# 1. Verify Shuffle-Deck non-repeating guarantee: 4 consecutive Mimic draws yield ALL 4 distinct variants!
	var mimic_seen: Dictionary = {}
	for _i in range(4):
		var v := js.draw_next_variant(&"mimic")
		mimic_seen[v] = true
	t.assert_eq(mimic_seen.size(), 4, "4 consecutive Mimic draws yield 4 distinct non-repeating variants")

	# 3 consecutive Glitch & 3 consecutive ShrineKeeper draws yield 3 distinct variants each!
	var glitch_seen: Dictionary = {}
	var keeper_seen: Dictionary = {}
	for _i in range(3):
		glitch_seen[js.draw_next_variant(&"glitch")] = true
		keeper_seen[js.draw_next_variant(&"shrine_keeper")] = true
	t.assert_eq(glitch_seen.size(), 3, "3 consecutive Glitch draws yield 3 distinct variants")
	t.assert_eq(keeper_seen.size(), 3, "3 consecutive ShrineKeeper draws yield 3 distinct variants")

	# 2. Execute False-Relief Delayed Ambush variant & verify Under-Chin Uplight + FOV Crunch + Camera Restore
	var base_fov := player.camera_rig.camera.fov
	gs.start_shift(&"standard", 804)
	await js.trigger_jumpscare_variant(&"mimic", &"mimic_false_relief", true)
	t.assert_eq(js.last_variant_id, &"mimic_false_relief", "Executed False-Relief empty-hallway turnaround variant")
	t.assert_true(absf(js.last_uplight_y - 0.68) < 0.02, "Under-chin horror uplight positioned at y=0.68m")
	t.assert_true(js.last_fov_crunch <= 46.0, "Dolly-zoom FOV crunch compressed FOV to <= 46 deg")

	# 3. Execute Uncanny Resident Walk-In -> Neck-Snap Morph variant & verify FOV resets cleanly on new shift
	gs.start_shift(&"standard", 804)
	t.assert_true(absf(player.camera_rig.camera.fov - base_fov) < 0.5, "Camera FOV cleanly restored on shift restart")
	await js.trigger_jumpscare_variant(&"mimic", &"mimic_uncanny_walkin", true)
	t.assert_eq(js.last_anim_played, &"04_Jumpscare_Unjaw", "Uncanny Walk-In morphed into Twisted Mimic unjaw strike")

	# 4. Execute Drowned Ankle-Drag Puddle Eruption variant
	gs.start_shift(&"standard", 804)
	player.set_mode(&"WALKING")
	player.global_position = Vector3(0.0, 0.0, -5.8)
	await js.trigger_jumpscare_variant(&"drowned", &"drowned_ankle_drag", false)
	t.assert_eq(player.mode, &"WALKING", "Drowned ankle-drag kept player in hallway WALKING mode")

	gs.shift_active = false
	scene.queue_free()
	await create_timer(0.12).timeout
	quit(t.finish("test_p8_random_jumpscares"))
