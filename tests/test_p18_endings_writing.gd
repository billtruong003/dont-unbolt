extends SceneTree

const ENDING_CARD = preload("res://scenes/ui/ending_screen.tscn")
const LOGBOOK = preload("res://scenes/ui/note_overlay.tscn")


func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var loc := root.get_node("Loc")
	var card := ENDING_CARD.instantiate() as EndingScreen
	var note := LOGBOOK.instantiate() as NoteOverlay
	root.add_child(card)
	root.add_child(note)
	var endings: Array[Array] = [
		[&"dawn_6am", {"complain": 10}, &"1A"],
		[&"dawn_6am", {"complain": 15, "neg_coord_hits": 3}, &"1B"],
		[&"dawn_6am", {"muddy_log_found": true, "has_basement_report": true}, &"1C"],
		[&"dawn_6am", {"muddy_log_found": true, "has_basement_report": false}, &"1C"],
		[&"madman", {"complain": 100}, &"2"],
		[&"caught", {"entity": &"mimic"}, &"3"],
		[&"insane", {"fear": 100}, &"4"],
	]
	for lang: StringName in [&"vi", &"en"]:
		loc.set_lang(lang)
		for ending: Array in endings:
			card.show_ending(ending[0], ending[1], true)
			t.assert_eq(card.last_ending_code, ending[2], "%s/%s resolves to the existing ending code" % [lang, ending[2]])
			t.assert_true(card.page1_text.begins_with("[TRANG 1" if lang == &"vi" else "[PAGE 1"), "Page one narrates the shift")
			t.assert_true(card.page2_text.begins_with("[TRANG 2 — SAU CA TRỰC]" if lang == &"vi" else "[PAGE 2 — AFTER THE SHIFT]"), "Page two narrates the results")
			var pages := (card.page1_text + card.page2_text).to_lower()
			for term: String in ["quyết định của bạn", "bạn chọn", "your choice", "you chose", "03:33", "%%"]:
				t.assert_true(not pages.contains(term), "%s/%s has no %s" % [lang, ending[2], term])
			if ending[2] == &"1C":
				var full: bool = ending[1]["has_basement_report"]
				var partial_phrase := "Chưa có lệnh phá bê tông" if lang == &"vi" else "no order to break the concrete yet"
				var full_phrase := "cho phá lớp bê tông" if lang == &"vi" else "They break the concrete"
				t.assert_eq(card.page2_text.contains(full_phrase), full, "Only the full account shows concrete broken")
				t.assert_eq(card.page2_text.contains(partial_phrase), not full, "Partial account gives the unverified outcome")
	var quote := "The full testimony is deliberately longer than a hundred and ten characters so it proves the logbook keeps the last sentence. End of the account."
	VisualVoiceBox.testimony_log.assign([{"speaker": "Uncle Tu", "text": quote}])
	note.open_discipline_sheet(5.0)
	var found := false
	for label: Label in note._rules_box.get_children():
		if label.text.contains(quote):
			found = true
			break
	t.assert_true(found, "The scrollable logbook shows the full recorded testimony")
	note.close_doc()
	VisualVoiceBox.testimony_log.clear()
	loc.set_lang(&"vi")
	card.queue_free()
	note.queue_free()
	await process_frame
	quit(t.finish("test_p18_endings_writing"))
