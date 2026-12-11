extends SceneTree

func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var gs := root.get_node("GameState")
	gs.set_process(false)

	var radar := RadarController.new()
	var door := DoorController.new()
	var social := SocialDeduction.new()
	var dm := DefenseManager.new()
	var ftue := FtuePhone.new()
	var ed := EventDirector.new()

	root.add_child(radar)
	root.add_child(door)
	root.add_child(social)
	root.add_child(dm)
	root.add_child(ftue)
	root.add_child(ed)
	await process_frame

	door.bind_deduction(null, social, dm)
	ftue.bind_refs(radar, door, social, dm)
	ed.bind_refs(ftue, radar, door, social, dm)

	gs.start_shift(&"standard", 31415)
	social.init_night(&"standard", 31415)
	dm.init_seed(31415)
	radar.init_seed(31415)

	# 1. Test all 5 FTUE steps
	ftue.start_ftue()
	t.assert_eq(ftue.step, FtuePhone.Step.RINGING, "FTUE step 1 RINGING")
	ftue.answer_phone()
	t.assert_eq(ftue.step, FtuePhone.Step.STEP_TUNE_CH1, "FTUE step 2 STEP_TUNE_CH1")
	radar.set_channel(1)
	radar.set_frequency(float(radar.target_freqs[1]))
	t.assert_eq(ftue.step, FtuePhone.Step.STEP_FIRST_KNOCK, "FTUE step 3 STEP_FIRST_KNOCK")
	door.set_door_open(true)
	t.assert_eq(ftue.step, FtuePhone.Step.STEP_FIX_BREAKER, "FTUE step 4 STEP_FIX_BREAKER")
	dm.repair_dp(&"dp1")
	t.assert_eq(ftue.step, FtuePhone.Step.DEAD_LINE, "FTUE step 5 DEAD_LINE")
	t.assert_true(ftue.completed, "FTUE completed cleanly")

	# 2. Simulate through the 04:00 boundary, keeping the booth maintained.
	for _sec in range(1019):
		if gs.wakefulness < 40.0:
			gs.modify_wakefulness(50.0, &"test_tea")
		if not dm.dp1_on:
			dm.repair_dp(&"dp1")
		if not dm.dp2_on:
			dm.repair_dp(&"dp2")
		if not door.active_case.is_empty():
			door.reject_active_case()
			gs.complain = 0.0
		gs.advance_time(1.0)
		dm.step(1.0)
		ed.step(1.0)

	t.assert_true(ed.max_observed_events <= 2, "Never exceeded 2 simultaneous events")
	t.assert_true(not ed.drift_4am_applied, "Tuner has not drifted at second 1019")
	gs.advance_time(1.0)
	ed.step(1.0)
	t.assert_eq(gs.current_hour, 4, "04:00 begins at second 1020")
	t.assert_true(ed.drift_4am_applied, "4AM drift applied at second 1020")

	for n in [ed, ftue, dm, social, door, radar]:
		n.queue_free()
	await process_frame
	quit(t.finish("test_p4_tempo"))
