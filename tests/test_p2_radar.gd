extends SceneTree

func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var gs := root.get_node("GameState")
	var eb := root.get_node("EventBus")

	var radar := RadarController.new()
	root.add_child(radar)
	await process_frame

	# 1. 50-seed property test: target never overlaps Negative Coord zone (distance >= 10)
	for s in range(1, 51):
		radar.init_seed(s * 7919)
		for ch in range(1, 5):
			var tf: float = float(radar.target_freqs[ch])
			var zones: Array = radar.neg_zones[ch]
			t.assert_true(zones.size() >= 1 and zones.size() <= 2, "Seed %d ch %d has 1-2 neg zones" % [s, ch])
			for z in zones:
				t.assert_true(absf(float(z) - tf) - RadarController.NEG_HALF_WIDTH >= 10.0, "Seed %d ch %d neg zone >= 10 away from target" % [s, ch])

	# 2. Clarity curve test
	radar.init_seed(4242)
	radar.set_channel(1)
	var tf1: float = float(radar.target_freqs[1])
	radar.set_frequency(tf1)
	t.assert_true(absf(radar.clarity - 1.0) < 0.001, "Clarity is 1.0 at target")
	radar.set_frequency(clampf(tf1 + 15.0, 0.0, 100.0))
	if absf(radar.frequency - tf1) >= 14.9:
		t.assert_true(radar.clarity < 0.02, "Clarity is 0.0 at >= 15 away")

	# 3. Negative Coord 1.5s dwell trigger (active from 1:00 AM)
	gs.start_shift(&"standard", 4242)
	gs.in_game_hours = 1.5
	var wake_before: float = gs.wakefulness
	var neg_fired := [false]
	eb.negative_coord_triggered.connect(func(_c: int) -> void: neg_fired[0] = true)
	var z0: float = float(radar.neg_zones[1][0])
	radar.set_frequency(z0)
	t.assert_true(radar.in_negative_coord, "Detected inside negative coord zone")
	radar.step(1.6)
	t.assert_true(neg_fired[0], "Negative coord triggered after > 1.5s")
	t.assert_true(gs.wakefulness <= wake_before - 20.0, "Wakefulness penalized -20")
	t.assert_true(radar.glitch_timer > 10.0, "12s glitch timer started")

	# 4. 4AM drift test
	var old_t1: float = float(radar.target_freqs[1])
	radar.apply_4am_drift()
	t.assert_true(absf(float(radar.target_freqs[1]) - old_t1) >= 1.0, "4AM drift shifted target")

	# 5. CRT shader & rig scene load check
	var crt_shader := load("res://shaders/crt_monitor.gdshader") as Shader
	t.assert_true(crt_shader != null and not crt_shader.code.is_empty(), "crt_monitor.gdshader loaded")

	radar.queue_free()
	await process_frame
	quit(t.finish("test_p2_radar"))
