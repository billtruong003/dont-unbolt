extends SceneTree


func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var gs := root.get_node("GameState")

	# Preserve any existing user collection and test clean persistence
	var backup_ev: Array[StringName] = gs.collected_evidence.duplicate()
	gs.collected_evidence.clear()
	gs.save_settings()

	# 1. Verify catalog has 12 unique bilingual items & 10 spawn spots
	t.assert_eq(EvidenceCatalog.ITEMS.size(), 12, "EvidenceCatalog defines 12 unique Basement B1 story items")
	t.assert_eq(EvidenceCatalog.SPAWN_SPOTS.size(), 10, "EvidenceCatalog defines 10 world hiding spots")

	# 2. Boot ApartmentShift with seed A & seed B -> verify randomized different items/spots!
	gs.start_shift(&"standard", 9031)
	var scene := (load("res://scenes/apartment_shift.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame

	var ev_mgr := scene.get_node_or_null("Systems/EvidenceManager") as EvidenceManager
	var note := scene.get_node("FxOverlay/NoteOverlay") as NoteOverlay
	t.assert_true(ev_mgr != null and ev_mgr.spawned_items.size() == 5, "EvidenceManager spawns 5 randomized items per shift")
	var first_id: StringName = (ev_mgr.spawned_items[0]["item"] as Dictionary)["id"] as StringName
	var first_spot: StringName = (ev_mgr.spawned_items[0]["spot"] as Dictionary)["id"] as StringName

	# 3. Collect an evidence item -> opens NoteOverlay inspection, saves permanently, slows time!
	t.assert_true(ev_mgr.collect_by_id(first_id), "Collecting spawned evidence item succeeds")
	t.assert_true(gs.collected_evidence.has(first_id) and gs.run_evidence.has(first_id),
		"Collected item recorded in both run_evidence and persistent collected_evidence")
	t.assert_true(note.visible and note.current_doc_kind == &"evidence", "Picking up evidence opens torn-paper inspection")
	t.assert_true(absf(gs.get_effective_time_scale() - 0.20) < 0.01, "Reading collected evidence slows time to 0.20x")
	note.close_doc()

	# 4. Re-spawn with different seed -> prioritizes uncollected items & randomizes spots
	var run2 := ev_mgr.spawn_for_shift(9032, 5)
	var second_id: StringName = (run2[0]["item"] as Dictionary)["id"] as StringName
	var second_spot: StringName = (run2[0]["spot"] as Dictionary)["id"] as StringName
	t.assert_true(second_id != first_id or second_spot != first_spot, "Different shift seed randomizes items and hiding spots")

	# 5. Verify persistent save/load & MainMenu EvidenceArchiveOverlay [X/12]
	gs.collected_evidence.clear()
	gs.load_settings()
	t.assert_true(gs.collected_evidence.has(first_id), "Evidence collection persists across save/load in user://toadoam_save.cfg")

	gs.shift_active = false
	scene.queue_free()
	await process_frame

	var menu := (load("res://scenes/main_menu.tscn") as PackedScene).instantiate() as MainMenu
	root.add_child(menu)
	await process_frame
	t.assert_true((menu.get_node("%BtnArchive") as Button).text.contains("[ 1 / 12 ]"),
		"MainMenu shows live collected Evidence Archive counter [ 1 / 12 ]")
	menu.open_archive()
	await process_frame
	t.assert_true(menu._archive_overlay != null and menu._archive_overlay.visible,
		"EvidenceArchiveOverlay opens cleanly from MainMenu")
	menu._archive_overlay.close_archive()
	menu.queue_free()

	# Restore clean collection state
	gs.collected_evidence = backup_ev
	gs.save_settings()
	await process_frame
	quit(t.finish("test_p9_evidence_collection"))
