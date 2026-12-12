extends SceneTree

var _failed: int = 0
var _passed: int = 0


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("ASSERT FAILED: " + msg)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var gs := root.get_node_or_null("GameState")
	_assert(gs != null, "GameState available")
	gs.unlocked_endings.clear()

	var end_ps := load("res://scenes/ui/ending_screen.tscn") as PackedScene
	var es := end_ps.instantiate() as EndingScreen
	root.add_child(es)
	await process_frame

	# Verify all 6 Endings have 2-page storytelling (Page 1 -> flip -> Page 2) & unlock tracking
	var cases: Array[Dictionary] = [
		{"id": &"dawn_6am", "stats": {"complain": 10.0, "neg_coord_hits": 0, "muddy_log_found": false}, "code": &"1A"},
		{"id": &"dawn_6am", "stats": {"complain": 15.0, "neg_coord_hits": 3, "muddy_log_found": false}, "code": &"1B"},
		{"id": &"dawn_6am", "stats": {"complain": 5.0, "neg_coord_hits": 0, "muddy_log_found": true, "has_basement_report": true}, "code": &"1C"},
		{"id": &"madman", "stats": {"complain": 100.0}, "code": &"2"},
		{"id": &"caught", "stats": {"entity": &"mimic"}, "code": &"3"},
		{"id": &"insane", "stats": {"fear": 100.0}, "code": &"4"},
	]

	for c in cases:
		var eid: StringName = c["id"] as StringName
		var st: Dictionary = c["stats"] as Dictionary
		var expected_code: StringName = c["code"] as StringName
		gs.start_shift(&"standard", 104)
		gs.neg_coord_hits = int(st.get("neg_coord_hits", 0))
		gs.muddy_log_found = bool(st.get("muddy_log_found", false))
		gs.end_shift(eid, st)
		es.show_ending(eid, st, true)
		_assert(es.last_ending_code == expected_code, "Ending code matches %s (got %s)" % [String(expected_code), String(es.last_ending_code)])
		_assert(es.current_page == 1, "Starts on Page 1 for %s" % String(expected_code))
		_assert(es.page1_text.length() > 40 and es.page2_text.length() > 40, "Both Page 1 & Page 2 populated for %s" % String(expected_code))
		if expected_code == &"1C":
			_assert(not es.page1_text.contains("cứu sống cư dân"), "Ending 1C wording fixed (no 'cứu sống cư dân')")
			_assert(es.page1_text.contains("Lời khai cư dân") and es.page1_text.contains("chữ ký"), "Ending 1C includes resident testimony and the signed order")
		es.flip_next_page()
		_assert(es.current_page == 2 and es.stamp_slammed, "Flipping to Page 2 slams Red Stamp for %s" % String(expected_code))
		_assert(gs.unlocked_endings.has(expected_code), "GameState recorded ending %s" % String(expected_code))

	_assert(gs.unlocked_endings.size() == 6, "All 6 endings tracked persistently: %d/6" % gs.unlocked_endings.size())

	# Verify MainMenu displays [ 6 / 6 ] endings unlocked
	var mm_ps := load("res://scenes/main_menu.tscn") as PackedScene
	var mm := mm_ps.instantiate() as MainMenu
	root.add_child(mm)
	await process_frame
	var rec_txt: String = (mm.get_node("%RecordLabel") as Label).text
	_assert(rec_txt.contains("6 / 6"), "MainMenu displays [ 6 / 6 ] ending tracker: " + rec_txt)

	mm.queue_free()
	es.queue_free()
	if _failed == 0:
		print("PASS: test_p10_endings_2page (%d assertions)" % _passed)
		quit(0)
	else:
		print("FAIL: test_p10_endings_2page (%d failed, %d passed)" % [_failed, _passed])
		quit(1)
