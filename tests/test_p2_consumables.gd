extends SceneTree

func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var gs := root.get_node("GameState")
	var eb := root.get_node("EventBus")

	var tc := TeaCigaretteController.new()
	root.add_child(tc)
	await process_frame

	gs.start_shift(&"standard", 101)
	gs.wakefulness = 30.0
	tc.reset_shift()

	# 1. Drink tea -> -1 cup, +28 over 6s
	t.assert_eq(tc.tea_cups, 1, "Starts with 1 tea cup")
	t.assert_true(tc.drink_tea(), "Drank 1st tea cup")
	t.assert_eq(tc.tea_cups, 0, "0 cups left")
	t.assert_true(not tc.drink_tea(), "Cannot drink when 0 cups")
	tc.step(6.0)
	t.assert_true(absf(gs.wakefulness - 58.0) < 0.5, "Tea healed +28 over 6s (30 -> 58)")

	# 2. Refill tests: <2s = 0, 2.5s = 1, 4.0s = 2
	t.assert_eq(tc.refill_from_hold(1.5), 0, "Hold < 2s gives 0 cups")
	t.assert_eq(tc.refill_from_hold(2.5), 1, "Hold 2.5s gives 1 cup")
	t.assert_eq(tc.refill_from_hold(4.0), 2, "Hold 4.0s gives 2 cups")

	# 3. Cigarettes: 3 limit, +45 instant, 8s smoke timer
	var smoke_dur := [0.0]
	eb.smoke_started.connect(func(d: float) -> void: smoke_dur[0] = d)
	gs.wakefulness = 20.0
	t.assert_true(tc.smoke_cigarette(), "Smoked cig 1")
	t.assert_eq(tc.cigs_left, 2, "2 cigs left")
	t.assert_eq(gs.wakefulness, 65.0, "Cig healed +45 instant (20 -> 65)")
	t.assert_eq(smoke_dur[0], 8.0, "Smoke started for 8s")
	t.assert_true(tc.smoke_cigarette(), "Smoked cig 2")
	t.assert_true(tc.smoke_cigarette(), "Smoked cig 3")
	t.assert_true(not tc.smoke_cigarette(), "Cannot smoke 4th cig")

	tc.step(8.1)
	t.assert_eq(tc.smoke_timer, 0.0, "Smoke timer expired after 8s")

	t.assert_true(load("res://scenes/prefabs/water_cooler.tscn") != null, "water_cooler.tscn loaded")

	tc.queue_free()
	await process_frame
	quit(t.finish("test_p2_consumables"))
