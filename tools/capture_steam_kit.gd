extends SceneTree

const OUT_SHOTS := "D:/Project/ToaDoAm_Build/Steam_Store_Kit/Screenshots_1920x1080"


func _initialize() -> void:
	call_deferred("_run")


func _snap(fname: String) -> void:
	for _i in range(8):
		await process_frame
	var img := root.get_texture().get_image()
	if img != null:
		img.resize(1920, 1080, Image.INTERPOLATE_LANCZOS)
		img.save_png("%s/%s" % [OUT_SHOTS, fname])


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_SHOTS)
	var gs := root.get_node("GameState")
	var sd := root.get_node("ShaderDirector")
	sd.fast_test_mode = true
	gs.collected_evidence.clear()
	for eid: StringName in [&"EV_01", &"EV_02", &"EV_04", &"EV_07", &"EV_09", &"EV_12"]:
		gs.collected_evidence.append(eid)
	gs.unlocked_endings.clear()
	for ec: StringName in [&"1A", &"1C", &"2", &"4"]:
		gs.unlocked_endings.append(ec)

	# 1. MainMenu (Don't Unbolt / Dung Mo Cua Cho Chung + Bill Studio)
	var mm := (load("res://scenes/main_menu.tscn") as PackedScene).instantiate() as MainMenu
	root.add_child(mm)
	await _snap("01_main_menu_dont_unbolt.png")
	mm.queue_free()
	await process_frame
	await process_frame

	# 2. SafeRoom + 3D Digital Watch Dual Bars
	gs.start_shift(&"standard", 114)
	gs.in_game_hours = 2.55
	var scene := (load("res://scenes/apartment_shift.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	for _i in range(10):
		await process_frame
	var sv := scene.get_node("SubViewportContainer/SubViewport")
	var player := sv.get_node("Player") as PlayerController
	var hud := scene.find_child("HudController", true, false) as HudController
	var insp := scene.get_node("FxOverlay/EvidenceInspector3D") as EvidenceInspector3D
	var end_scr := scene.get_node("FxOverlay/EndingScreen") as EndingScreen
	var shelf := sv.get_node_or_null("SafeRoom/EvidenceShelf") as EvidenceShelf3D
	if shelf != null:
		shelf.refresh_collected_items()

	gs.wakefulness = 68.0
	gs.fear = 46.0
	player.set_mode(&"SEATED")
	player.yaw = deg_to_rad(0.0)
	player.pitch = deg_to_rad(-4.0)
	if player.hands != null and player.hands.watch_3d != null:
		player.hands.watch_3d.set_peek_held(true)
		for _w in range(25):
			player.hands.watch_3d.step_watch(0.04, Vector2.ZERO, true)
	if hud != null and hud.wristwatch != null:
		hud.wristwatch.visible = false
	await _snap("02_saferoom_3d_watch.png")
	if player.hands != null and player.hands.watch_3d != null:
		player.hands.watch_3d.set_peek_held(false)
		for _w2 in range(25):
			player.hands.watch_3d.step_watch(0.05, Vector2.ZERO, true)

	# 3. 3D Wooden Evidence Shelf stocked with real 3D props
	player.set_mode(&"WALKING")
	player.global_position = Vector3(0.18, 0.0, 0.42)
	player.yaw = deg_to_rad(-90.0)
	player.pitch = deg_to_rad(-16.0)
	if player.camera_rig != null:
		player.camera_rig.snap_to_target()
		player.camera_rig.update_rig(0.05, 0.0, player.pitch, player.yaw)
	if shelf != null and shelf.interactable != null:
		shelf.interactable.set_hovered(true)
	await _snap("03_evidence_shelf_3d.png")
	if shelf != null and shelf.interactable != null:
		shelf.interactable.set_hovered(false)

	# 4. 360-degree 3D Evidence Inspector
	insp.open_evidence(&"EV_01", [&"EV_01", &"EV_09", &"EV_12"])
	insp.rotate_by(26.0, -14.0)
	await _snap("04_evidence_inspector_360.png")
	insp.close_inspector()

	# 5. Ending 4 Page 2 with Red Stamp & Bill Studio credit
	var end_stats := {"fear": 100.0, "complain": 12.0, "neg_coord_hits": 1, "muddy_log_found": false}
	scene.call("stage_3d_ending", &"insane", end_stats)
	end_scr.show_ending(&"insane", end_stats, true)
	end_scr.set_page(2, true)
	await _snap("05_ending4_2page_stamp.png")

	scene.queue_free()
	print("STEAM_KIT_5_SHOTS_OK")
	quit(0)
