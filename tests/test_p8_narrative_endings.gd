extends SceneTree


func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var gs := root.get_node("GameState")
	var loc := root.get_node("Loc")
	var eb := root.get_node("EventBus")

	gs.start_shift(&"standard", 805)
	var scene := (load("res://scenes/apartment_shift.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame

	var dm := scene.get_node("Systems/DefenseManager") as DefenseManager
	var social := scene.get_node("Systems/SocialDeduction") as SocialDeduction
	var ed := scene.get_node("Systems/EventDirector") as EventDirector
	var end_scr := scene.get_node("FxOverlay/EndingScreen") as EndingScreen

	# 1. Verify all 7 Residents have bilingual VI & EN names + dialogues
	loc.set_lang(&"en")
	for npc in social.npcs:
		t.assert_true(not npc.display_name_en.is_empty() and npc.dialogue_variants_en.size() >= 3,
			"Resident %s has full EN localization" % str(npc.npc_id))
	var en_case := social.generate_case(1.5, true, true, false)
	t.assert_true(str(en_case.get("dialogue_override", "")).length() > 15, "SocialDeduction generates EN dialogue")
	loc.set_lang(&"vi")

	# 2. Act 3 (2:15 AM Waterlogged Anh Tuan Bait Call) & Act 4 (3:33 AM CH-0 Basement B1 Broadcast)
	t.assert_true(ed.trigger_micro_scare(&"ms07_tuan_bait_call"), "Act 3 Tuan waterlogged phone trap triggered")
	t.assert_eq(ed.dead_phone_kind, &"tuan_bait", "Dead phone armed with Tuan bait voice")
	t.assert_true(ed.answer_dead_phone() and social.force_next_fake, "Answering Tuan bait call arms next-visitor Mimic ambush")

	var ch0_fired := [false]
	eb.ch0_broadcast_started.connect(func(a: bool) -> void: ch0_fired[0] = a)
	ed.trigger_ch0_basement_broadcast()
	t.assert_true(ch0_fired[0] and gs.unlocked_lore.has(&"LORE_SV_BK"), "Act 4 3:33 AM CH-0 [-13.4 MHz] Basement B1 broadcast fired")

	# 3. Act 2 + Act 5: Helping >= 3 real residents past 4:00 AM unlocks Mud-Stained 1997 Logbook & True Ending 1C!
	gs.in_game_hours = 4.25
	social.resolve_decision({"npc": social.npcs[0], "is_real": true}, true, dm)
	social.resolve_decision({"npc": social.npcs[2], "is_real": true}, true, dm)
	social.resolve_decision({"npc": social.npcs[4], "is_real": true}, true, dm)
	t.assert_true(gs.muddy_log_found and gs.unlocked_lore.has(&"LORE_MUDDY_LOG"),
		"Helping 3 real residents past 4:00 AM recovers Mud-Stained 1997 Flood Log")

	# 4. Retro VHS / Torn Typewriter Paper / Red Rubber Stamp EndingScreen + True Ending 1C!
	t.assert_true(end_scr.get_node_or_null("DossierCard") == null, "Modern DossierCard PanelContainer removed from EndingScreen")
	t.assert_true(end_scr.get_node_or_null("PaperSheet/StampPivot") != null, "Retro torn paper & tilted Red Rubber Stamp present")

	gs.neg_coord_hits = 0
	gs.end_shift(&"dawn_6am")
	t.assert_true(end_scr.visible and end_scr.true_ending_active and end_scr.stamp_slammed,
		"Ending 1C (True Ending: Breaking Basement B1 Seal) unlocked and stamped")

	loc.set_lang(&"vi")
	gs.shift_active = false
	scene.queue_free()
	await create_timer(0.12).timeout
	quit(t.finish("test_p8_narrative_endings"))
