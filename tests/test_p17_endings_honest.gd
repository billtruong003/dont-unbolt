extends SceneTree



func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var t := GdTestRunner.new()
	var gs := root.get_node("GameState")
	var loc := root.get_node("Loc")
	var end_ps := load("res://scenes/ui/ending_screen.tscn") as PackedScene
	var es := end_ps.instantiate() as EndingScreen
	root.add_child(es)
	await process_frame

	loc.set_lang(&"en")
	var base := {"complain": 5.0, "neg_coord_hits": 0, "muddy_log_found": true}
	var full: Dictionary = base.duplicate()
	full["has_basement_report"] = true
	es.show_ending(&"dawn_6am", full, true)
	var full_story: String = es.page1_text
	var full_stamp: String = es._stamp.text
	t.assert_eq(es.last_ending_code, &"1C", "Full account keeps ending code 1C")

	var partial: Dictionary = base.duplicate()
	partial["has_basement_report"] = false
	es.show_ending(&"dawn_6am", partial, true)
	t.assert_eq(es.last_ending_code, &"1C", "Partial account keeps ending code 1C (still 6 endings)")
	t.assert_true(es.page1_text != full_story, "Partial account uses different page-1 text")
	t.assert_true(es.page1_text.contains("original written order"), "Partial page 1 admits the original order is missing")
	t.assert_true(not full_story.contains("original written order"), "Full page 1 does not claim the order is missing")
	t.assert_true(es._stamp.text != full_stamp, "Partial account has its own stamp")
	t.assert_true(es.page2_text.contains("no order to break the concrete yet"), "Partial page 2 says nothing is broken open yet")

	loc.set_lang(&"vi")
	es.show_ending(&"dawn_6am", partial, true)
	t.assert_true(es.page1_text.contains("tờ biên bản gốc"), "Vietnamese partial page 1 admits the original order is missing")

	var strings: Dictionary = LocStoryData.STRINGS
	for key: StringName in [&"ENDING_1C_OSD_PARTIAL", &"ENDING_1C_ORG_PARTIAL", &"ENDING_1C_TITLE_PARTIAL", &"ENDING_1C_CAPTION_PARTIAL", &"ENDING_1C_STAMP_PARTIAL", &"ENDING_1C_STORY_PARTIAL", &"ENDING_1C_AFTERMATH_PARTIAL"]:
		t.assert_true(strings.has(key) and strings[key].has(&"vi") and strings[key].has(&"en"), "%s exists in VI and EN" % key)
	for key: StringName in strings.keys():
		if String(key).begins_with("ENDING_") and String(key).ends_with("AFTERMATH"):
			t.assert_true(not str(strings[key][&"vi"]).contains("QUYẾT ĐỊNH CỦA BẠN") and not str(strings[key][&"en"]).contains("YOUR CHOICE"), "%s no longer claims a player choice" % key)

	gs.start_shift(&"standard", 17050)
	gs.run_evidence.clear()
	var captured: Array[Dictionary] = []
	var eb := root.get_node("EventBus")
	eb.shift_ended.connect(func(_id: StringName, stats: Dictionary) -> void: captured.append(stats))
	gs.run_evidence.append(&"EV_12")
	gs.end_shift(&"dawn_6am")
	t.assert_true(captured.size() > 0 and bool(captured[0].get("has_basement_report", false)), "Shift stats flag EV_12 as the basement report")

	gs.shift_active = false
	loc.set_lang(&"vi")
	quit(t.finish("test_p17_endings_honest"))
