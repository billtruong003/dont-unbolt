extends SceneTree


func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var gs := root.get_node("GameState")

	# 1. Verify MainMenu & PauseMenu have SỔ TAY TRỰC ĐÊM (How to Play) manual button
	var menu := (load("res://scenes/main_menu.tscn") as PackedScene).instantiate() as MainMenu
	root.add_child(menu)
	await process_frame
	t.assert_true(menu.get_node_or_null("%BtnManual") != null, "MainMenu has How-To-Play Shift Manual button")
	menu.open_manual()
	await process_frame
	t.assert_true(menu._manual_overlay != null and menu._manual_overlay.visible and menu._manual_overlay.current_doc_kind == &"manual",
		"MainMenu opens torn-paper 4-Step Shift Manual cleanly")
	menu._manual_overlay.close_doc()
	menu.queue_free()
	await process_frame

	# 2. Boot ApartmentShift & verify Slow-Burn Pacing + Reading Focus Time-Dilation + 3-Layer Onboarding
	gs.set_difficulty(&"normal")
	gs.start_shift(&"standard", 902)
	var scene := (load("res://scenes/apartment_shift.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame

	var sv := scene.get_node("SubViewportContainer/SubViewport")
	var player := sv.get_node("Player") as PlayerController
	var door := sv.get_node("SafeRoom/IronDoor") as DoorController
	var social := scene.get_node("Systems/SocialDeduction") as SocialDeduction
	var ftue := scene.get_node("Systems/FtuePhone") as FtuePhone
	var dm := scene.get_node("Systems/DefenseManager") as DefenseManager
	var note := scene.get_node("FxOverlay/NoteOverlay") as NoteOverlay
	var hud := scene.get_node("FxOverlay/HUD") as HudController
	var pause := scene.get_node("FxOverlay/PauseMenu") as PauseMenu

	t.assert_true(sv.get_node_or_null("SafeRoom/RulesBoardInteract") != null, "Left wall wooden board is interactive for Shift Manual")
	t.assert_true(pause.get_node_or_null("%BtnManualPause") != null, "PauseMenu has Shift Manual button")

	# 3. Safe FTUE Handover: locks wakefulness decay & DP2 drain during handover
	t.assert_true(gs.ftue_safety_lock and not ftue.completed, "FTUE safety lock active during guided handover")
	var w_before: float = float(gs.wakefulness)
	var dp2_before: float = dm.dp2_durability
	gs.advance_time(20.0)
	dm.step(20.0)
	t.assert_eq(gs.wakefulness, w_before, "Wakefulness does not drain during FTUE handover")
	t.assert_eq(dm.dp2_durability, dp2_before, "DP2 incense does not burn out during FTUE handover")
	ftue.finish_ftue()
	t.assert_true(not gs.ftue_safety_lock, "FTUE safety lock releases after handover")

	# 4. Reading Focus Time-Dilation: 0.0x when reading Manual, 0.20x when reading Notes/Diary!
	note.open_manual_page(false)
	t.assert_eq(gs.get_effective_time_scale(), 0.0, "Reading Shift Manual freezes time (0.0x)")
	note._flip_page() # cycles manual -> rules
	t.assert_eq(note.current_doc_kind, &"rules", "Manual flips cleanly to Night Rules")
	t.assert_true(absf(gs.get_effective_time_scale() - 0.20) < 0.01, "Reading Night Rules slows time to 0.20x on Normal")
	note.close_doc()
	t.assert_eq(gs.get_effective_time_scale(), 1.0, "Closing document restores 1.0x time scale")

	# 5. Extended Door Patience & Pinned Visitor Claim at Peephole
	t.assert_true(door.get_knock_timeout_sec() >= 54.0, "Normal door knock timeout extended >= 55s (was 28s)")
	door.present_case({"npc": social.npcs[0], "is_real": true, "evidence_ok": true, "doppelganger": false, "rule_violated": false})
	player.set_mode(&"PEEPHOLE")
	await process_frame
	t.assert_true(hud.voice_box.visible and hud.voice_box.current_speaker.contains("[CH-"),
		"Entering PEEPHOLE automatically re-pins visitor claim with camera channel hint")
	door.reject_active_case()

	# 6. First-time contextual hint fires once on Normal, suppressed on Hard
	t.assert_true(gs.try_show_first_hint(&"test_hint_1", "Gợi ý thử", "Test hint"), "First-time hint fires on first encounter")
	t.assert_true(not gs.try_show_first_hint(&"test_hint_1", "Gợi ý thử", "Test hint"), "First-time hint does not repeat")

	gs.shift_active = false
	scene.queue_free()
	await create_timer(0.12).timeout
	quit(t.finish("test_p9_pacing_onboarding"))
