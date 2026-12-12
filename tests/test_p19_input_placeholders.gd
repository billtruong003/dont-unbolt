extends SceneTree


func _a_key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	return event


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var t := GdTestRunner.new()
	var font: FontFile = SketchUi.get_retro_font()
	var loc := root.get_node("Loc")
	var devices := root.get_node("InputDeviceManager")
	var gs := root.get_node("GameState")
	var bus := root.get_node("EventBus")
	var original: StringName = loc.lang
	var played: int = gs.shifts_played
	var actions: Array[StringName] = [&"interact", &"reject_visitor", &"flashlight", &"manual_open"]
	var original_bindings: Dictionary = {}
	for action: StringName in actions:
		original_bindings[action] = InputMap.action_get_events(action)
	var ending := (load("res://scenes/ui/ending_screen.tscn") as PackedScene).instantiate() as EndingScreen
	root.add_child(ending)
	await process_frame
	loc.set_lang(&"en")
	devices._set_device(false, -1)
	var note := (load("res://scenes/ui/note_overlay.tscn") as PackedScene).instantiate() as NoteOverlay
	root.add_child(note)
	note.open_manual_page()
	var manual: Label = note._manual_rows[&"MANUAL_VERIFY"]
	t.assert_true(manual.text.contains("[1–4]") and manual.text.contains("[A/D]"), "Keyboard tuning and camera selection use current controls")
	t.assert_true(note._flip_btn.text.begins_with("[Q]"), "Notebook shows its real flip action")
	note.open_evidence_item(EvidenceCatalog.get_item(&"EV_12"))
	note._input(_a_key(KEY_Q))
	t.assert_eq(note.current_doc_kind, &"logbook", "Notebook flips from an evidence receipt to the logbook")
	note.open_manual_page()
	manual = note._manual_rows[&"MANUAL_VERIFY"]

	var alternate: Array[Key] = [KEY_G, KEY_J, KEY_V, KEY_N]
	for i: int in range(actions.size()):
		var action: StringName = actions[i]
		for event: InputEvent in InputMap.action_get_events(action):
			if event is InputEventKey:
				InputMap.action_erase_event(action, event)
		InputMap.action_add_event(action, _a_key(alternate[i]))
	devices.device_changed.emit(false)
	t.assert_true(manual.text.count("[G]") == 2 and manual.text.contains("[J]"), "Open notebook refreshes remapped door actions")
	t.assert_true(note._manual_rows[&"MANUAL_READING"].text.contains("[N]"), "Reader guidance uses remapped manual binding")

	ending.show_ending(&"caught", {"entity": &"drowned"})
	t.assert_true(ending.page1_text.contains("[V]"), "Drowned survival tip uses remapped flashlight")
	t.assert_true(ending._credit_label.text.contains(MainMenu.STUDIO_NAME), "Ending credit uses the published studio name")

	var subtitles: Array[String] = []
	bus.subtitle_requested.connect(func(_name: String, line: String, _duration: float) -> void: subtitles.append(line))
	var ftue := FtuePhone.new()
	root.add_child(ftue)
	gs.shifts_played = 1
	ftue.start_ftue()
	t.assert_true(subtitles.back().contains("[G]"), "FTUE shows the remapped interaction input")
	devices._set_device(true, 0)
	ftue.answer_phone()
	t.assert_true(subtitles.back().contains("[X]") and not subtitles.back().contains("[R]"), "FTUE skip hint displays the gamepad action")
	t.assert_true(manual.text.contains("[RB]") and manual.text.contains("[←/→]"), "Open notebook refreshes camera controls on device change")
	t.assert_true(ending._body.text.contains("[Y]"), "Visible death hint refreshes its gamepad glyph")
	t.assert_true(note._close_btn.text.contains("[↓ / B]"), "Manual closes via its gamepad shortcut or back")
	ftue.finish_ftue()

	for action: StringName in actions:
		InputMap.action_erase_events(action)
		for event: InputEvent in original_bindings[action]:
			InputMap.action_add_event(action, event)
	ftue.queue_free()
	note.queue_free()
	ending.queue_free()
	await process_frame
	await process_frame
	gs.shifts_played = played
	devices._set_device(false, -1)
	loc.set_lang(original)
	t.assert_true(font != null, "Retro font stays alive through UI teardown")
	quit(t.finish("test_p19_input_placeholders"))
