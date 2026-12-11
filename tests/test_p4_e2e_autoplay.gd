extends SceneTree

func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var gs := root.get_node("GameState")
	var sd := root.get_node("ShaderDirector")

	# 1. Boot 3D Living VHS Main Menu
	var menu := (load("res://scenes/main_menu.tscn") as PackedScene).instantiate() as MainMenu
	root.add_child(menu)
	await process_frame
	t.assert_true(menu != null, "3D VHS MainMenu booted cleanly")
	menu.queue_free()
	await process_frame

	# 2. Enter apartment_shift in Fast-Test mode
	sd.fast_test_mode = true
	gs.start_shift(&"standard", 2026)
	var scene := (load("res://scenes/apartment_shift.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame

	var sv := scene.get_node("SubViewportContainer/SubViewport")
	var player := sv.get_node("Player") as PlayerController
	var radar := sv.get_node("SafeRoom/CrtRig/RadarController") as RadarController
	var door := sv.get_node("SafeRoom/IronDoor") as DoorController
	var drowned := sv.get_node("DrownedEntity") as DrownedStalker
	var fl_int := sv.get_node("SafeRoom/SecurityDesk/FlashlightInteract") as Interactable
	var dm := scene.get_node("Systems/DefenseManager") as DefenseManager
	var tc := scene.get_node("Systems/TeaCigaretteController") as TeaCigaretteController
	var social := scene.get_node("Systems/SocialDeduction") as SocialDeduction
	var ftue := scene.get_node("Systems/FtuePhone") as FtuePhone
	var hud := scene.get_node("FxOverlay/HUD") as HudController
	var end_scr := scene.get_node("FxOverlay/EndingScreen") as EndingScreen

	# 3. Tactile Flashlight Pickup & [Hold TAB] Casio F-91W Wristwatch
	t.assert_true(not player.has_flashlight, "Flashlight starts resting on guard desk")
	fl_int.on_interact_start(player)
	t.assert_true(player.has_flashlight, "Picked up V4 H12_Flashlight_90s into right hand")
	hud.wristwatch.set_peek_held(true)
	await process_frame
	t.assert_true(hud.wristwatch.is_held, "[Hold TAB] raises Casio F-91W wristwatch")
	hud.wristwatch.set_peek_held(false)

	# 4. FTUE 5 steps
	ftue.answer_phone()
	radar.set_channel(1)
	radar.set_frequency(float(radar.target_freqs[1]))
	t.assert_eq(ftue.step, FtuePhone.Step.STEP_FIRST_KNOCK, "FTUE reached STEP_FIRST_KNOCK")
	door.set_door_open(true)
	door.set_door_open(false)
	dm.repair_dp(&"dp1")
	t.assert_true(ftue.completed, "FTUE completed")

	# 5. Radar NegCoord + Tea/Thermos/Cig + -1 Cup Spill
	gs.in_game_hours = 1.5
	radar.set_frequency(float(radar.neg_zones[1][0]))
	radar.step(1.6)
	t.assert_true(gs.neg_coord_hits >= 1, "NegCoord hit recorded")
	await create_timer(0.15).timeout
	tc.drink_tea()
	tc.refill_from_hold(4.0)
	t.assert_eq(tc.tea_cups, 2, "Water cooler refilled 2 cups")
	tc.lose_tea()
	t.assert_eq(tc.tea_cups, 1, "Drowned swipe spills -1 cup (half pitcher), leaving 1 cup")
	tc.smoke_cigarette()

	# 6. Drowned 8-Node Graph + Convex Mirror + Flashlight Stun
	drowned.set_in_hallway(true)
	await process_frame
	drowned.accumulate_flashlight(1.1, true)
	t.assert_true(not drowned.active, "Drowned recoiled and stunned by flashlight")
	drowned.set_in_hallway(false)

	# 7. All 7 V4 Rigged NPCs & All 4 Live In-Engine 3D Endings (1, 1B, 2, 3)
	t.assert_eq(social.npcs.size(), 7, "All 7 V4 Rigged Residents registered")
	for npc in social.npcs:
		social.resolve_decision({"npc": npc, "is_real": true}, true, dm)

	gs.neg_coord_hits = 0
	gs.end_shift(&"dawn_6am")
	t.assert_true(end_scr.visible and not end_scr.secret_stinger_active, "Ending 1 (Dawn 6AM) visible")
	t.assert_true(sv.get_node_or_null("EndingStage3D/DawnSunLight") != null, "Ending 1 staged live 3D DawnSunLight")

	gs.start_shift(&"standard", 2026)
	gs.neg_coord_hits = 3
	gs.end_shift(&"dawn_6am")
	t.assert_true(end_scr.visible and end_scr.secret_stinger_active, "Ending 1B (Secret NegCoord Stinger) visible")
	t.assert_true(sv.get_node_or_null("EndingStage3D/StingerCrtGlow") != null, "Ending 1B staged live CRT Stinger glow")

	gs.start_shift(&"standard", 2026)
	gs.end_shift(&"madman")
	t.assert_true(end_scr.visible, "Ending 2 (Fired / 3 Red Stamps) visible")

	gs.start_shift(&"standard", 2026)
	gs.end_shift(&"caught", {"entity": &"mimic"})
	t.assert_true(end_scr.visible, "Ending 3 (CAM-02 06:18 AM Missing Guard) visible")
	t.assert_true(sv.get_node_or_null("EndingStage3D/EndingDroppedFlashlight") != null, "Ending 3 staged dropped glowing H12_Flashlight_90s on floor")

	sd.fast_test_mode = false
	gs.shift_active = false
	scene.queue_free()
	await create_timer(0.12).timeout

	if t.finish("test_p4_e2e_autoplay") == 0:
		print("E2E_ALL_PASS")
		quit(0)
	else:
		quit(1)
