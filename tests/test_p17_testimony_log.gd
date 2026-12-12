extends SceneTree


func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var loc := root.get_node("Loc")
	loc.set_lang(&"en")
	var box := VisualVoiceBox.new()
	root.add_child(box)
	await process_frame
	VisualVoiceBox.testimony_log.clear()

	box.enqueue_voice("Mrs. Nam", "My incense went out, please open up.", VisualVoiceBox.P0_CRITICAL)
	t.assert_eq(box.current_speaker, "Mrs. Nam", "Resident testimony is shown immediately")
	box.enqueue_voice("Guard", "The breaker just tripped!", VisualVoiceBox.P0_CRITICAL, &"blip_guard")
	t.assert_eq(box.current_speaker, "Guard", "An urgent alert may interrupt")
	box.advance_or_skip()
	box.advance_or_skip()
	t.assert_eq(box.current_full_text, "My incense went out, please open up.", "The interrupted testimony comes back instead of being lost")

	box.enqueue_voice("Delivery guy", "Got your order, room 204.", VisualVoiceBox.P0_CRITICAL)
	box.enqueue_voice("Guard", "Alert one", VisualVoiceBox.P0_CRITICAL, &"blip_guard")
	box.enqueue_voice("Guard", "Alert two", VisualVoiceBox.P0_CRITICAL, &"blip_guard")
	t.assert_eq(box.current_full_text, "Alert two", "Newest alert wins")
	box.advance_or_skip()
	box.advance_or_skip()
	t.assert_eq(box.current_full_text, "Got your order, room 204.", "Stale alerts are dropped, testimony is kept")

	var guard_logged := false
	for entry: Dictionary in VisualVoiceBox.testimony_log:
		if str(entry["speaker"]) == "Guard":
			guard_logged = true
	t.assert_true(not guard_logged, "Guard alerts are not recorded as testimony")
	t.assert_true(VisualVoiceBox.testimony_log.size() >= 2, "Resident lines are recorded in the testimony log")

	for i in range(20):
		box.enqueue_voice("Someone", "line %d" % i, VisualVoiceBox.P0_CRITICAL)
	t.assert_true(VisualVoiceBox.testimony_log.size() <= VisualVoiceBox.TESTIMONY_LOG_MAX, "Testimony log is capped")

	var strings: Dictionary = preload("res://data/loc_data.gd").STRINGS
	for key: StringName in [&"LOGBOOK_TESTIMONY", &"LOGBOOK_TESTIMONY_EMPTY"]:
		t.assert_true(strings.has(key) and strings[key].has(&"vi") and strings[key].has(&"en"), "Logbook key %s exists in VI and EN" % key)

	box.free()
	loc.set_lang(&"vi")
	quit(t.finish("test_p17_testimony_log"))
