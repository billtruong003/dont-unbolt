extends SceneTree


func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var gs := root.get_node("GameState")
	var loc := root.get_node("Loc")
	var sd := root.get_node("ShaderDirector")
	var audio := root.get_node("AudioSynth")
	var eb := root.get_node("EventBus")

	# 1. Artist WYSIWYG default_environment & Crisp 1-Bit Retro Font check
	var def_env: String = str(ProjectSettings.get_setting("rendering/environment/defaults/default_environment", ""))
	t.assert_eq(def_env, "res://environments/night_psx_env.tres", "Project default_environment set to night_psx_env.tres")
	var rfont := SketchUi.get_retro_font()
	t.assert_true(rfont != null and rfont.antialiasing == TextServer.FONT_ANTIALIASING_NONE,
		"1-bit crisp retro typewriter font active without blurry smoothing")

	# 2. Retro Hand-Sketched MainMenu + Settings Tally Sliders + Difficulty + Live VI/EN Hot-Swap
	loc.set_lang(&"vi")
	gs.set_difficulty(&"normal")
	var menu := (load("res://scenes/main_menu.tscn") as PackedScene).instantiate() as MainMenu
	root.add_child(menu)
	await process_frame
	t.assert_true((menu.get_node("%TitleLabel") as Label).text.contains("TỌA ĐỘ ÂM"), "MainMenu boots in Vietnamese")
	menu.open_settings(true)
	await process_frame
	t.assert_true(menu.settings_open and menu._sliders.size() == 4, "MainMenu hand-sketched 4-slider Settings open")
	menu._set_slider_from_x(1, 0.95) # Jumpscare volume slider -> 1.14
	t.assert_true(absf(float(gs.user_scare_vol) - 1.14) < 0.05, "Jumpscare volume tally slider updates GameState & Jumpscare bus")
	loc.set_lang(&"en")
	await process_frame
	t.assert_true((menu.get_node("%TitleLabel") as Label).text.contains("NEGATIVE COORDINATE"), "MainMenu live hot-swaps to EN")
	gs.set_difficulty(&"easy")
	t.assert_true(float(gs.get_diff_param("wake_mult", 1.0)) < 0.65 and float(gs.get_diff_param("complain_strike", 34.0)) <= 25.0,
		"Easy Probation difficulty curve active")
	gs.set_difficulty(&"hard")
	t.assert_true(float(gs.get_diff_param("wake_mult", 1.0)) > 1.25 and float(gs.get_diff_param("complain_strike", 34.0)) >= 50.0,
		"Hard Full-Moon difficulty curve active")
	gs.set_difficulty(&"normal")
	loc.set_lang(&"vi")
	menu.queue_free()
	await process_frame

	# 3. 3-Shot Slow-Burn 3D Cold Open Cutscene -> Seamless 0-Cut Merge Into 12:00 AM Guard Chair
	sd.fast_test_mode = true
	gs.play_cold_open = true
	gs.start_shift(&"standard", 808)
	var scene := (load("res://scenes/apartment_shift.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	await process_frame
	var cod := scene.get_node_or_null("FxOverlay/ColdOpenDirector") as ColdOpenDirector
	t.assert_true(cod != null and cod.is_playing, "ColdOpenDirector launches automatically on Play")
	var guard_ticks := 0
	while scene.get_node_or_null("FxOverlay/ColdOpenDirector") != null and guard_ticks < 80:
		guard_ticks += 1
		await process_frame
	var sv := scene.get_node("SubViewportContainer/SubViewport")
	var player := sv.get_node("Player") as PlayerController
	var dm := scene.get_node("Systems/DefenseManager") as DefenseManager
	var social := scene.get_node("Systems/SocialDeduction") as SocialDeduction
	var ed := scene.get_node("Systems/EventDirector") as EventDirector
	var js := scene.get_node("Systems/JumpscareDirector") as JumpscareDirector
	var ftue := scene.get_node("Systems/FtuePhone") as FtuePhone
	var drowned := sv.get_node("DrownedEntity") as DrownedStalker
	var note := scene.get_node("FxOverlay/NoteOverlay") as NoteOverlay
	var hud := scene.get_node("FxOverlay/HUD") as HudController
	var end_scr := scene.get_node("FxOverlay/EndingScreen") as EndingScreen
	t.assert_true(gs.shift_active and player.mode == &"SEATED" and ftue.step == FtuePhone.Step.RINGING,
		"Cold Open lands seamlessly into SEATED 12:00 AM with ringing handover phone")
	t.assert_true(scene.get_node_or_null("EditorNightPreview") != null, "Artist WYSIWYG EditorNightPreview attached")

	# 4. Real WAV Horror Audio + 3-Layer Pitch-Randomized Jumpscare Mixer
	t.assert_eq(audio.clips.size(), 28, "Backwards-compatible 28 core AudioSynth clips intact")
	t.assert_true(audio.horror_bank.size() >= 14, "SpellTech real WAV horror_bank loaded")
	audio.play_sfx_varied(&"door_knock", -4.0, 0.90, 1.10)
	var layered: Dictionary = audio.play_layered_jumpscare(&"mimic")
	t.assert_true(layered.has("sub") and layered.has("crunch") and layered.has("shriek"),
		"3-layer staggered pitch-varied jumpscare mixer fired")

	# 5. DP2 Incense Seal + Visible Layer-1 Rising Black Puddle + 20s Door Seep
	var rising_trap := sv.get_node("RisingPuddleTrap") as Node3D
	var door_seep := sv.get_node("DoorSeepPuddle") as MeshInstance3D
	eb.hallway_entered.emit(true)
	scene._process(0.05)
	t.assert_true(drowned.seal_protected and not rising_trap.visible, "DP2 ON keeps The Drowned 100% sealed")
	dm.trip_dp(&"dp2")
	scene._process(0.05)
	t.assert_true(drowned.puddle_trap_active and rising_trap.visible, "DP2 OFF spawns visible Layer-1 RisingPuddleTrap")
	t.assert_true(drowned.accumulate_puddle_flashlight(0.85, true) and drowned.is_puddle_submerged(),
		"Flashlight beam forces rising puddle hands under floor tiles")
	drowned._process(21.0)
	scene._process(0.05)
	t.assert_true(door_seep.visible, "Ignoring DP2 > 20s oozes black water under SafeRoom Iron Door")
	dm.repair_dp(&"dp2")
	scene._process(0.05)
	t.assert_true(not rising_trap.visible and not door_seep.visible, "Relighting DP2 clears all black puddles")

	# 6. 14-Variant Shuffle-Deck Non-Repeating Jumpscares + Under-Chin Uplight + FOV Crunch
	var drawn_mimic: Array[StringName] = []
	for _i in range(4):
		var v := js.draw_next_variant(&"mimic")
		t.assert_true(not drawn_mimic.has(v), "Mimic shuffle-deck variant non-repeating: %s" % String(v))
		drawn_mimic.append(v)
	js.fast_choreo = true
	await js.trigger_jumpscare(&"sleeper", false)
	t.assert_true(js.last_uplight_y >= 0.55 and js.last_fov_crunch <= 52.0,
		"Jumpscare applies y=0.68m Under-Chin Uplight and FOV crunch")

	# 7. 6-Hour Basement B1 Story + Torn Lined Paper B1 Diary + Retro Red-Stamp True Ending 1C
	t.assert_true(hud.voice_box.get_node_or_null("PanelContainer") == null, "Modern PanelContainer stripped from VisualVoiceBox")
	ed.trigger_micro_scare(&"ms07_tuan_bait_call")
	ed.answer_dead_phone()
	ed.trigger_ch0_basement_broadcast()
	gs.in_game_hours = 4.30
	social.resolve_decision({"npc": social.npcs[0], "is_real": true}, true, dm)
	social.resolve_decision({"npc": social.npcs[1], "is_real": true}, true, dm)
	social.resolve_decision({"npc": social.npcs[3], "is_real": true}, true, dm)
	t.assert_true(gs.muddy_log_found and gs.unlocked_lore.size() >= 4, "Basement B1 Diary lore & 1997 Muddy Log unlocked")
	note.open_discipline_sheet(gs.complain)
	await process_frame
	t.assert_true(note.visible and note.current_doc_kind == &"logbook", "Torn 1998 Lined Notebook B1 Diary open")
	note.close_doc()

	gs.neg_coord_hits = 0
	gs.end_shift(&"dawn_6am")
	t.assert_true(end_scr.visible and end_scr.true_ending_active and end_scr.stamp_slammed,
		"True Ending 1C (Breaking Basement B1 Concrete Seal) unlocked with Retro Red Rubber Stamp")

	# Clean reset of user settings to pristine VI / Normal defaults
	sd.fast_test_mode = false
	loc.set_lang(&"vi")
	gs.set_difficulty(&"normal")
	gs.user_master_vol = 0.85
	gs.user_scare_vol = 0.90
	audio.set_master_volume(0.85)
	audio.set_scare_volume(0.90)
	gs.save_settings()
	gs.shift_active = false
	scene.queue_free()
	await create_timer(0.12).timeout
	quit(t.finish("test_p8_overhaul_e2e"))
