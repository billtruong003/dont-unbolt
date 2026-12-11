extends SceneTree

const GameStateScript = preload("res://autoload/GameState.gd")


func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var gs := root.get_node("GameState") as GameStateScript
	gs.set_process(false)
	gs.start_shift(&"standard", 13004)
	gs.modify_fear(90.0, &"test_panic")
	gs.advance_time(45.0)
	t.assert_eq(gs.fear, 90.0, "Waiting in the booth preserves Fear")
	var scene := (load("res://scenes/apartment_shift.tscn") as PackedScene).instantiate()
	gs.play_cold_open = false
	root.add_child(scene)
	scene.process_mode = Node.PROCESS_MODE_DISABLED
	var player := scene.get_node("SubViewportContainer/SubViewport/Player") as PlayerController
	var radar := scene.get_node("SubViewportContainer/SubViewport/SafeRoom/CrtRig/RadarController") as RadarController
	var relief := scene.get_node("Systems/TeaCigaretteController") as TeaCigaretteController
	gs.modify_fear(90.0 - gs.fear, &"test_panic")
	radar.set_frequency(float(radar.target_freqs[radar.active_channel]))
	t.assert_eq(radar.clarity, 1.0, "Tuner still detects an accurate lock")
	t.assert_true(radar.get_screen_clarity() < 0.45, "Panic visibly distorts an accurately tuned CRT")
	player.pickup_flashlight()
	player.set_flashlight(true)
	player._update_flashlight_output(0.01, gs.get_panic_intensity())
	t.assert_true(not player._is_flashlight_shining(), "Panic briefly interrupts the flashlight beam")
	player._update_flashlight_output(0.15, gs.get_panic_intensity())
	t.assert_true(player._is_flashlight_shining(), "The flashlight resumes between interruptions")
	player.hands.update_hands(0.05, Vector2.ZERO, 0.0, &"SEATED")
	var steady: Vector3 = player.hands.right_slot.position
	player.hands.update_hands(0.05, Vector2.ZERO, 0.0, &"SEATED", gs.get_panic_intensity())
	t.assert_true(steady.distance_to(player.hands.right_slot.position) > 0.008, "Panic shakes the held flashlight")
	t.assert_true(relief.drink_tea(), "One cup of tea is available")
	t.assert_eq(gs.fear, 82.0, "Tea gives modest Fear relief")
	t.assert_eq(relief.tea_cups, 0, "Tea expends a cup")
	t.assert_true(relief.smoke_cigarette(), "A cigarette is available")
	t.assert_eq(gs.fear, 64.0, "Cigarette supplies stronger partial relief")
	t.assert_eq(relief.cigs_left, 2, "Smoking expends a cigarette")
	t.assert_true(relief._cough_timer > 0.0 and radar.get_screen_clarity() < 0.6,
		"Smoking schedules a cough and clouds the CRT after panic already subsides")
	relief.step(1.0)
	t.assert_eq(relief._cough_timer, 0.0, "One cough is triggered per drag")
	relief.step(8.0)
	t.assert_eq(radar.get_screen_clarity(), 1.0, "Smoke dissipates and the tuned image recovers")
	scene.queue_free()
	await process_frame
	quit(t.finish("test_p13_fear_system"))
