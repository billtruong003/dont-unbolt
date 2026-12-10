extends SceneTree

func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var gs := root.get_node("GameState")

	var scene := (load("res://scenes/apartment_shift.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame

	var radar := scene.get_node("SubViewportContainer/SubViewport/SafeRoom/CrtRig/RadarController") as RadarController
	var dm := scene.get_node("Systems/DefenseManager") as DefenseManager
	var tc := scene.get_node("Systems/TeaCigaretteController") as TeaCigaretteController

	for ch in range(1, 5):
		radar.set_channel(ch)
		radar.set_frequency(float(radar.target_freqs[ch]))
		t.assert_true(radar.clarity > 0.99, "CH-%d tuned crisp" % ch)

	var w0: float = gs.wakefulness
	gs.in_game_hours = 1.5
	radar.set_channel(1)
	radar.set_frequency(float(radar.neg_zones[1][0]))
	radar.step(1.6)
	t.assert_true(gs.wakefulness <= w0 - 19.9, "NegCoord penalized wakefulness")
	t.assert_true(radar.glitch_timer > 10.0, "CRT glitch active")

	t.assert_true(tc.drink_tea(), "Drank tea")
	t.assert_true(tc.smoke_cigarette(), "Smoked cigarette")
	t.assert_true(tc.smoke_timer > 7.0, "Smoke active")

	dm.trip_dp(&"dp1")
	dm.trip_dp(&"dp2")
	dm.repair_dp(&"dp1")
	dm.repair_dp(&"dp2")
	t.assert_true(dm.dp1_on and dm.dp2_on, "Both DPs repaired")

	scene.queue_free()
	await process_frame
	quit(t.finish("test_p2_integration"))
