extends SceneTree

func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var gs := root.get_node("GameState")

	var hud := (load("res://scenes/ui/hud.tscn") as PackedScene).instantiate() as HudController
	var note := (load("res://scenes/ui/note_overlay.tscn") as PackedScene).instantiate() as NoteOverlay
	root.add_child(hud)
	root.add_child(note)
	await process_frame

	# 1. Verify legacy arcade bars are completely gone and 5 clean zones exist
	t.assert_true(hud.get_node_or_null("StatsPanel") == null, "Legacy arcade StatsPanel removed")
	t.assert_true(hud.voice_box != null, "Zone 3 VisualVoiceBox created")
	t.assert_true(hud.wristwatch != null, "Zone 5 WristwatchOverlay created")

	# 2. Verify VisualVoiceBox 3-tier priority queue & typewriter skip
	hud.voice_box.enqueue_voice("Bảo Vệ", "Câu độc thoại thường đang gõ dở...", VisualVoiceBox.P2_THOUGHT)
	t.assert_true(hud.voice_box.is_typing, "P2 thought started typing")
	hud.voice_box.enqueue_voice("Anh Hậu Shipper", "Anh trai mở cửa gấp giùm em!", VisualVoiceBox.P0_CRITICAL)
	t.assert_eq(hud.voice_box.current_speaker, "Anh Hậu Shipper", "P0 critical interrupted P2 thought immediately")
	t.assert_true(hud.voice_box.advance_or_skip(), "First advance reveals full text")
	t.assert_true(not hud.voice_box.is_typing, "Typing finished after skip")

	# 3. Verify [Hold TAB] Casio Wristwatch displays exact clock & 4AM EL flicker
	gs.start_shift(&"standard", 404)
	gs.in_game_hours = 3.5 # 03:30 AM
	hud.wristwatch.set_peek_held(true)
	hud.wristwatch._process(0.25)
	t.assert_true(hud.wristwatch.visible, "Wristwatch visible while held")
	t.assert_eq(hud.wristwatch.get_displayed_time(), "03:30 AM", "Wristwatch shows exact 03:30 AM")
	t.assert_true(not hud.wristwatch.is_el_flickering(), "No EL flicker at 3:30 AM without anomaly")
	gs.in_game_hours = 4.25 # 04:15 AM Witching Hour
	t.assert_true(hud.wristwatch.is_el_flickering(), "Casio EL backlight flickers during 4AM Witching Hour")
	hud.wristwatch.set_peek_held(false)

	# 4. Verify Zone 4 Document Inspect syncs with Zone 3 VisualVoiceBox + Logbook strikes
	var rules := NpcCatalog.get_pool_rules().slice(0, 2)
	note.set_rules(rules)
	note.open_rules_note()
	t.assert_true(note.visible, "NoteOverlay paper inspection opened")
	t.assert_true(hud.voice_box.current_full_text.contains("Để đọc kỹ"), "Reading Note triggers inner monologue in Zone 3")
	note.close_doc()
	t.assert_true(not note.visible, "NoteOverlay closed cleanly")

	note.open_discipline_sheet(34.0)
	t.assert_true(note.visible and note.current_doc_kind == &"logbook", "Discipline logbook opened with 1 strike")
	note.close_doc()

	note.queue_free()
	hud.queue_free()
	await process_frame
	quit(t.finish("test_p6_ui_voice"))
