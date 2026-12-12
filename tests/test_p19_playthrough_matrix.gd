extends SceneTree

const SHIFT = preload("res://scenes/apartment_shift.tscn")
const ENDINGS: Array[StringName] = [&"1A", &"1B", &"1C-full", &"1C-partial", &"2", &"3", &"4"]

var _test := GdTestRunner.new()
var _vietnamese := RegEx.create_from_string(r"[ÀÁÂÃÈÉÊÌÍÒÓÔÕÙÚÝàáâãèéêìíòóôõùúýĂăĐđĨĩŨũƠơƯưẠ-ỹ]")
var _raw_key := RegEx.create_from_string(r"^[A-Z][A-Z0-9]*(?:_[A-Z0-9]+)+$")
var _speech: Array[String] = []
var _setup_count: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var gs := root.get_node("GameState")
	var loc := root.get_node("Loc")
	var renderer := root.get_node("ShaderDirector")
	var bus := root.get_node("EventBus")
	var original_language: StringName = loc.lang
	var original_difficulty: StringName = gs.difficulty
	var original_endings: Array[StringName] = gs.unlocked_endings.duplicate()
	var original_evidence: Array[StringName] = gs.collected_evidence.duplicate()
	var original_played: int = gs.shifts_played
	bus.subtitle_requested.connect(func(speaker: String, line: String, _duration: float) -> void:
		_speech.append(speaker)
		_speech.append(line)
	)
	renderer.fast_test_mode = true
	for language: StringName in [&"vi", &"en"]:
		loc.set_lang(language)
		for difficulty: StringName in [&"easy", &"normal", &"hard"]:
			gs.set_difficulty(difficulty)
			for outcome: StringName in ENDINGS:
				await _run_shift(language, difficulty, outcome)

	renderer.fast_test_mode = false
	gs.unlocked_endings.assign(original_endings)
	gs.collected_evidence.assign(original_evidence)
	gs.shifts_played = original_played
	loc.set_lang(original_language)
	gs.set_difficulty(original_difficulty)
	gs.save_settings()
	_test.assert_eq(_setup_count, 42, "All language, difficulty and ending combinations ran")
	quit(_test.finish("test_p19_playthrough_matrix"))


func _run_shift(language: StringName, difficulty: StringName, outcome: StringName) -> void:
	var gs := root.get_node("GameState")
	_setup_count += 1
	var cell: String = "%s/%s/%s" % [language, difficulty, outcome]
	_speech.clear()
	gs.play_cold_open = false
	gs.start_shift(&"standard", 190400 + _setup_count)
	var shift := SHIFT.instantiate()
	root.add_child(shift)
	await process_frame
	var world := shift.get_node("SubViewportContainer/SubViewport")
	var player := world.get_node("Player") as PlayerController
	var radar := world.get_node("SafeRoom/CrtRig/RadarController") as RadarController
	var door := world.get_node("SafeRoom/IronDoor") as DoorController
	var phone := world.get_node("SafeRoom/SecurityDesk/PhoneInteract") as Interactable
	var defenses := shift.get_node("Systems/DefenseManager") as DefenseManager
	var ftue := shift.get_node("Systems/FtuePhone") as FtuePhone
	var social := shift.get_node("Systems/SocialDeduction") as SocialDeduction
	var hud := shift.get_node("FxOverlay/HUD") as HudController
	var ending := shift.get_node("FxOverlay/EndingScreen") as EndingScreen

	_test.assert_eq(ftue.step, FtuePhone.Step.RINGING, cell + " starts with the handover call")
	_test.assert_true(gs.ftue_clock_hold, cell + " clock holds while the tutorial is incomplete")
	player.pickup_flashlight()
	phone.interacted.emit(player)
	radar.set_channel(1)
	radar.set_frequency(float(radar.target_freqs[1]))
	_test.assert_eq(ftue.step, FtuePhone.Step.STEP_FIRST_KNOCK, cell + " reaches a visitor after tuning CH-1")
	player.set_mode(&"PEEPHOLE")
	_speech.append(hud.voice_box.current_full_text)
	door.accept_active_case(player)
	_test.assert_eq(ftue.step, FtuePhone.Step.STEP_FIX_BREAKER, cell + " admitting Hau triggers the breaker")
	door.set_door_open(false)
	defenses.repair_dp(&"dp1")
	_test.assert_true(ftue.completed and not gs.ftue_clock_hold and not gs.ftue_safety_lock, cell + " releases the tutorial holds")
	gs.advance_time(25.0)
	_test.assert_true(gs.shift_active and gs.in_game_hours >= 1.0, cell + " advances past one after FTUE")
	_speech.append(hud._vhs_objective.text)
	for line: String in _speech:
		_check_rendered(language, line, cell + " FTUE")

	_force_outcome(gs, social, defenses, outcome)
	_test.assert_true(ending.visible and not gs.shift_active, cell + " ends and opens the ending screen")
	var expected := &"1C" if String(outcome).begins_with("1C") else outcome
	_test.assert_eq(ending.last_ending_code, expected, cell + " resolves to the expected ending")
	_test.assert_eq(ending.total_pages, 3, cell + " provides story, aftermath and final report")
	for page: int in range(1, ending.total_pages + 1):
		ending.set_page(page, true)
		_check_rendered(language, ending._title.text, cell + " title")
		_check_rendered(language, ending._body.text, "%s/page-%d" % [cell, page])
	if outcome == &"1C-full" or outcome == &"1C-partial":
		var complete: bool = outcome == &"1C-full"
		var stamp_code := &"ENDING_1C_STAMP" if complete else &"ENDING_1C_STAMP_PARTIAL"
		_test.assert_eq(ending._stamp.text, root.get_node("Loc").t(stamp_code), cell + " has the appropriate seal")
		_test.assert_eq(gs.run_evidence.has(&"EV_12"), complete, cell + " derives its variant from EV_12")
	shift.queue_free()
	await process_frame
	await process_frame
	print("PLAYTHROUGH_OK %s" % cell)


func _check_rendered(language: StringName, line: String, context: String) -> void:
	_test.assert_true(not line.is_empty() and _raw_key.search(line) == null, context + " shows authored text")
	_test.assert_true(not line.contains("%%") and not line.contains("{"), context + " has no unresolved formatting")
	if language == &"en":
		_test.assert_true(_vietnamese.search(line) == null, context + " has no Vietnamese characters")


func _force_outcome(gs: Node, social: SocialDeduction, defenses: DefenseManager, outcome: StringName) -> void:
	match outcome:
		&"1B":
			gs.neg_coord_hits = 2
		&"1C-full":
			gs.collect_evidence(&"EV_12")
		&"1C-partial":
			gs.in_game_hours = 4.1
			for index: int in [0, 4]:
				social.resolve_decision({"npc": social.npcs[index], "is_real": true}, true, defenses)
		&"2":
			var strike: float = gs.get_diff_param("complain_strike", 34.0)
			for i: int in range(ShiftConfig.strikes_to_fire(strike)):
				social.resolve_decision({"npc": social.npcs[4], "is_real": true}, false, defenses)
			return
		&"3":
			gs.end_shift(&"caught", {"entity": &"drowned"})
			return
		&"4":
			gs.modify_fear(100.0)
			return
	gs.in_game_hours = 5.95
	gs.advance_time(gs.get_seconds_per_hour() * 0.1)
