extends SceneTree


func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var gs := root.get_node("GameState")
	var loc := root.get_node("Loc")

	# 1. Verify crisp 1-bit retro typewriter font has antialiasing disabled
	var f := SketchUi.get_retro_font()
	var tf := SketchUi.get_title_font()
	t.assert_true(f != null and f.antialiasing == TextServer.FONT_ANTIALIASING_NONE,
		"Retro font loaded with 1-bit crisp bitmap pixel antialiasing disabled")
	t.assert_true(tf != null and tf != f, "Distinct slab-serif horror title font loaded separately from body UI font")

	# 2. Verify Retro Hand-Sketched MainMenu: zero DvrPanel box, Difficulty cycling, Settings page & VI/EN live hot-swap!
	var menu := (load("res://scenes/main_menu.tscn") as PackedScene).instantiate() as MainMenu
	root.add_child(menu)
	await process_frame

	t.assert_true(menu.get_node_or_null("DvrPanel") == null, "Modern DvrPanel box removed from MainMenu")
	menu.open_settings(true)
	t.assert_true(menu.settings_open and (menu.get_node("%SettingsBox") as Control).visible, "Hand-sketched Settings page opens cleanly")
	menu.open_settings(false)

	loc.set_lang(&"en")
	t.assert_eq((menu.get_node("%TitleLabel") as Label).text, "NEGATIVE COORDINATE", "MainMenu live hot-swaps to EN")
	loc.set_lang(&"vi")
	t.assert_eq((menu.get_node("%TitleLabel") as Label).text, "TỌA ĐỘ ÂM", "MainMenu live hot-swaps back to VI")

	# 3. Verify Torn Lined Notebook Paper NoteOverlay & Basement B1 Diary flip
	gs.start_shift(&"standard", 806)
	gs.unlock_lore(&"LORE_DI_NAM")
	var note := (load("res://scenes/ui/note_overlay.tscn") as PackedScene).instantiate() as NoteOverlay
	root.add_child(note)
	await process_frame
	note.set_rules(NpcCatalog.get_pool_rules().slice(0, 2))
	note.open_rules_note()
	t.assert_eq(note.current_doc_kind, &"rules", "NoteOverlay opens on Night Rules page")
	note._flip_page()
	t.assert_eq(note.current_doc_kind, &"logbook", "NoteOverlay flips to Discipline Log & Basement B1 Diary")
	var all_log_txt := ""
	for ch in (note.get_node("%RulesBox") as Control).get_children():
		if ch is Label:
			all_log_txt += (ch as Label).text + "\n"
	t.assert_true(all_log_txt.contains("KỶ LUẬT CA TRỰC") and all_log_txt.contains("Chưa bị") and not all_log_txt.contains("[  SẠCH  ]"),
		"Discipline logbook clearly explains complaint strikes without cryptic [ SẠCH ] boxes")
	note.close_doc()

	# 4. Verify Retro PauseMenu with inline hand-sketched sliders
	var pause := (load("res://scenes/ui/pause_menu.tscn") as PackedScene).instantiate() as PauseMenu
	root.add_child(pause)
	await process_frame
	t.assert_true((pause.get_node("%SlidersHolder") as Control).get_child_count() == 4, "PauseMenu builds all 4 hand-sketched sliders")

	pause.queue_free()
	note.queue_free()
	menu.queue_free()
	gs.shift_active = false
	gs.set_difficulty(&"normal")
	loc.set_lang(&"vi")
	await process_frame
	quit(t.finish("test_p8_retro_ui"))
