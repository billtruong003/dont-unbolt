extends SceneTree

const OUT_DIR := "res://qa_artifacts/raw_frames/p10_master"


func _initialize() -> void:
	call_deferred("_run")


func _snap(idx: int, label: String) -> void:
	for _i in range(8):
		await process_frame
	var img := root.get_texture().get_image()
	if img != null:
		img.save_png(ProjectSettings.globalize_path("%s/%02d_%s.png" % [OUT_DIR, idx, label]))


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var gs := root.get_node("GameState")
	var sd := root.get_node("ShaderDirector")
	sd.fast_test_mode = true

	# Pre-populate 6 collected evidence items + 4 endings for rich showcase
	gs.collected_evidence.clear()
	for eid: StringName in [&"EV_01", &"EV_02", &"EV_04", &"EV_07", &"EV_09", &"EV_12"]:
		gs.collected_evidence.append(eid)
	gs.unlocked_endings.clear()
	for ec: StringName in [&"1A", &"1C", &"2", &"4"]:
		gs.unlocked_endings.append(ec)
	gs.start_shift(&"standard", 106)
	gs.in_game_hours = 2.55

	var scene := (load("res://scenes/apartment_shift.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	for _i in range(12):
		await process_frame

	var sv := scene.get_node("SubViewportContainer/SubViewport")
	var player := sv.get_node("Player") as PlayerController
	var hud := scene.find_child("HudController", true, false) as HudController
	var insp := scene.get_node("FxOverlay/EvidenceInspector3D") as EvidenceInspector3D
	var end_scr := scene.get_node("FxOverlay/EndingScreen") as EndingScreen
	var shelf := sv.get_node_or_null("SafeRoom/EvidenceShelf") as EvidenceShelf3D
	if shelf != null:
		shelf.refresh_collected_items()

	# 1. MinionsArt Smooth Ink Outline on SafeRoom desk prop
	player.set_mode(&"SEATED")
	player.yaw = deg_to_rad(10.0)
	player.pitch = deg_to_rad(-16.0)
	var thermos_int := sv.get_node_or_null("SafeRoom/SecurityDesk/ThermosInteract") as Interactable
	if thermos_int != null:
		thermos_int.set_hovered(true)
	await _snap(1, "minions_ink_outline")
	if thermos_int != null:
		thermos_int.set_hovered(false)

	# 2. 3D Digital Watch on Left Wrist ([Hold TAB]) showing Clock + Wake + Fear bars
	gs.wakefulness = 68.0
	gs.fear = 42.0
	player.yaw = deg_to_rad(0.0)
	player.pitch = deg_to_rad(-4.0)
	if player.hands != null and player.hands.watch_3d != null:
		player.hands.watch_3d.set_peek_held(true)
		for _w in range(25):
			player.hands.watch_3d.step_watch(0.04, Vector2.ZERO, true)
	if hud != null and hud.wristwatch != null:
		hud.wristwatch.visible = false
	await _snap(2, "3d_watch_dual_bars")

	# 3. Madness Haze VFX at Fear = 82% + flickering EL Watch
	gs.fear = 82.0
	sd.set_madness_fx(gs.get_madness_haze())
	if player.hands != null and player.hands.watch_3d != null:
		for _w2 in range(6):
			player.hands.watch_3d.step_watch(0.05, Vector2.ZERO, true)
	await _snap(3, "madness_haze_82pct")
	sd.set_madness_fx(0.0)
	if player.hands != null and player.hands.watch_3d != null:
		player.hands.watch_3d.set_peek_held(false)
		for _w3 in range(25):
			player.hands.watch_3d.step_watch(0.05, Vector2.ZERO, true)

	# 4. 3D Wooden Evidence Shelf H16_EvidenceShelf_VN.glb stocked with 6 real 3D evidence items
	player.set_mode(&"WALKING")
	player.global_position = Vector3(0.18, 0.0, 0.42)
	player.yaw = deg_to_rad(-90.0)
	player.pitch = deg_to_rad(-16.0)
	if player.camera_rig != null:
		player.camera_rig.snap_to_target()
		player.camera_rig.update_rig(0.05, 0.0, player.pitch, player.yaw)
	if shelf != null and shelf.interactable != null:
		shelf.interactable.set_hovered(true)
	await _snap(4, "3d_evidence_shelf_stocked")
	if shelf != null and shelf.interactable != null:
		shelf.interactable.set_hovered(false)

	# 5. 360-degree 3D Evidence Inspector — EV_01 Jade Bangle
	insp.open_evidence(&"EV_01", [&"EV_01", &"EV_09", &"EV_12"])
	insp.rotate_by(24.0, -14.0)
	await _snap(5, "3d_inspector_ev01_jade")

	# 6. 360-degree 3D Evidence Inspector — EV_09 Tuan Badge rotated
	insp.step_browse(1)
	insp.rotate_by(55.0, -18.0)
	await _snap(6, "3d_inspector_ev09_badge")
	insp.close_inspector()

	# 7. Ending 4 (Insanity) Page 1
	var end_stats := {"fear": 100.0, "complain": 12.0, "neg_coord_hits": 1, "muddy_log_found": false}
	scene.call("stage_3d_ending", &"insane", end_stats)
	end_scr.show_ending(&"insane", end_stats, true)
	end_scr.set_page(1, true)
	await _snap(7, "ending4_insane_page1")

	# 8. Ending 4 (Insanity) Page 2 with -11 deg Red Rubber Stamp
	end_scr.set_page(2, true)
	await _snap(8, "ending4_insane_page2_stamp")

	scene.queue_free()
	await process_frame
	await process_frame

	# 9. MainMenu showing [ 4 / 6 ] Endings & [ 6 / 12 ] Evidence
	var mm := (load("res://scenes/main_menu.tscn") as PackedScene).instantiate() as MainMenu
	root.add_child(mm)
	await _snap(9, "main_menu_6endings_12ev")

	mm.queue_free()
	print("CAPTURE_P10_MASTER_OK")
	quit(0)
