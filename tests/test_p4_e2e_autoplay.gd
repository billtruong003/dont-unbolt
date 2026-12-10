extends SceneTree

func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var gs := root.get_node("GameState")
	var sd := root.get_node("ShaderDirector")

	# 1. Boot Main Menu
	var menu := (load("res://scenes/main_menu.tscn") as PackedScene).instantiate() as MainMenu
	root.add_child(menu)
	await process_frame
	t.assert_true(menu != null, "MainMenu booted")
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
	var dm := scene.get_node("Systems/DefenseManager") as DefenseManager
	var tc := scene.get_node("Systems/TeaCigaretteController") as TeaCigaretteController
	var social := scene.get_node("Systems/SocialDeduction") as SocialDeduction
	var ftue := scene.get_node("Systems/FtuePhone") as FtuePhone
	var end_scr := scene.get_node("FxOverlay/EndingScreen") as EndingScreen

	# Clear surface_override on DrownedEntity for clean render
	var stk: Array[Node] = [drowned]
	while not stk.is_empty():
		var cur: Node = stk.pop_back()
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			for i in range(mi.mesh.get_surface_count() if mi.mesh != null else 0):
				mi.set_surface_override_material(i, null)
		for c in cur.get_children():
			stk.append(c)

	# 3. FTUE 5 steps
	ftue.answer_phone()
	radar.set_channel(1)
	radar.set_frequency(float(radar.target_freqs[1]))
	t.assert_eq(ftue.step, FtuePhone.Step.STEP_FIRST_KNOCK, "FTUE reached STEP_FIRST_KNOCK")
	door.set_door_open(true)
	door.set_door_open(false)
	dm.repair_dp(&"dp1")
	t.assert_true(ftue.completed, "FTUE completed")

	# 4. Radar NegCoord + Tea/Cig + Water Cooler (after 1AM FTUE)
	gs.in_game_hours = 1.5
	radar.set_frequency(float(radar.neg_zones[1][0]))
	radar.step(1.6)
	t.assert_true(gs.neg_coord_hits >= 1, "NegCoord hit recorded")
	tc.drink_tea()
	tc.refill_from_hold(4.0)
	tc.smoke_cigarette()
	t.assert_eq(tc.tea_cups, 2, "Water cooler refilled 2 cups")

	# 5. Drowned + Convex Mirror + Flashlight stun
	drowned.set_in_hallway(true)
	await process_frame
	drowned.accumulate_flashlight(1.1, true)
	t.assert_true(not drowned.active, "Drowned stunned")
	drowned.set_in_hallway(false)

	# 6. 4 NPCs & 3 Endings
	for npc in social.npcs:
		social.resolve_decision({"npc": npc, "is_real": true}, true, dm)
	gs.end_shift(&"dawn_6am")
	t.assert_true(end_scr.visible, "EndingScreen visible for dawn_6am")

	gs.start_shift(&"standard", 2026)
	gs.end_shift(&"madman")
	t.assert_true(end_scr.visible, "EndingScreen visible for madman")

	gs.start_shift(&"standard", 2026)
	gs.end_shift(&"caught", {"entity": &"mimic"})
	t.assert_true(end_scr.visible, "EndingScreen visible for caught")

	sd.fast_test_mode = false
	gs.shift_active = false
	scene.queue_free()
	await process_frame

	if t.finish("test_p4_e2e_autoplay") == 0:
		print("E2E_ALL_PASS")
		quit(0)
	else:
		quit(1)
