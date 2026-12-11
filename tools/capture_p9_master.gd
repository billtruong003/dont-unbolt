extends SceneTree


func _initialize() -> void:
	await process_frame
	var dir := DirAccess.open("res://")
	if dir != null:
		dir.make_dir_recursive("qa_artifacts/raw_frames/p9_master")

	var gs := root.get_node("GameState")
	var loc := root.get_node("Loc")
	var sd := root.get_node("ShaderDirector")
	var backup_ev: Array[StringName] = gs.collected_evidence.duplicate()
	sd.fast_test_mode = false
	loc.set_lang(&"vi")
	gs.set_difficulty(&"normal")
	var demo_ev: Array[StringName] = [&"EV_01", &"EV_05", &"EV_07", &"EV_09", &"EV_12"]
	gs.collected_evidence = demo_ev

	# 01: MainMenu with Slab-Serif Title + SỔ TAY TRỰC ĐÊM + HỒ SƠ VẬT CHỨNG [ 5 / 12 ]
	var menu := (load("res://scenes/main_menu.tscn") as PackedScene).instantiate() as MainMenu
	root.add_child(menu)
	await _wait_frames(8)
	_save("res://qa_artifacts/raw_frames/p9_master/01_menu_title_manual_archive.png")

	# 02: 4-Step Retro Torn-Paper Shift Manual (How to Play)
	menu.open_manual()
	await _wait_frames(6)
	_save("res://qa_artifacts/raw_frames/p9_master/02_shift_manual_4steps.png")
	menu._manual_overlay.close_doc()

	# 03: Persistent Evidence Archive Binder [ 5 / 12 ]
	menu.open_archive()
	menu._archive_overlay._select_item(&"EV_09")
	await _wait_frames(6)
	_save("res://qa_artifacts/raw_frames/p9_master/03_evidence_archive_binder.png")
	menu._archive_overlay.close_archive()
	menu.queue_free()
	await _wait_frames(3)

	# Boot ApartmentShift for Panels 04..09
	gs.play_cold_open = false
	gs.start_shift(&"standard", 904)
	var scene := (load("res://scenes/apartment_shift.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	await _wait_frames(8)

	var sv := scene.get_node("SubViewportContainer/SubViewport")
	var player := sv.get_node("Player") as PlayerController
	var door := sv.get_node("SafeRoom/IronDoor") as DoorController
	var fl_int := sv.get_node("SafeRoom/SecurityDesk/FlashlightInteract") as Interactable
	var dm := scene.get_node("Systems/DefenseManager") as DefenseManager
	var social := scene.get_node("Systems/SocialDeduction") as SocialDeduction
	var js := scene.get_node("Systems/JumpscareDirector") as JumpscareDirector
	var ev_mgr := scene.get_node("Systems/EvidenceManager") as EvidenceManager
	var hud := scene.get_node("FxOverlay/HUD") as HudController
	var note := scene.get_node("FxOverlay/NoteOverlay") as NoteOverlay
	var end_scr := scene.get_node("FxOverlay/EndingScreen") as EndingScreen

	# 04: Clarified Single-Line Discipline Logbook & Basement B1 Diary
	gs.in_game_hours = 4.25
	social.resolve_decision({"npc": social.npcs[0], "is_real": true}, true, dm)
	social.resolve_decision({"npc": social.npcs[1], "is_real": true}, true, dm)
	note.open_discipline_sheet(34.0)
	hud.voice_box.visible = false
	await _wait_frames(6)
	_save("res://qa_artifacts/raw_frames/p9_master/04_clarified_discipline_log.png")
	note.close_doc()

	# 05: Field Evidence Pickup Glowing Under Flashlight [F]
	fl_int.on_interact_start(player)
	hud.voice_box.visible = false
	var first_entry: Dictionary = ev_mgr.spawned_items[0]
	var ev_pos: Vector3 = (first_entry["spot"] as Dictionary)["pos"] as Vector3
	player.set_mode(&"WALKING")
	player.set_flashlight(true)
	player.global_position = Vector3(ev_pos.x, 0.0, ev_pos.z + 1.35)
	player.yaw = 0.0
	player.pitch = deg_to_rad(-36.0)
	if player.camera_rig != null:
		player.camera_rig.snap_to_target()
		player.camera_rig.update_rig(0.05, 0.0, player.pitch, player.yaw)
	await _wait_frames(6)
	_save("res://qa_artifacts/raw_frames/p9_master/05_evidence_glint_flashlight.png")

	# 06: Close-Up Evidence Inspection (0.20x Reading Focus Slow-Mo)
	ev_mgr.collect_by_id((first_entry["item"] as Dictionary)["id"] as StringName)
	hud.voice_box.visible = false
	await _wait_frames(6)
	_save("res://qa_artifacts/raw_frames/p9_master/06_evidence_inspection_sheet.png")
	note.close_doc()

	# 07: Peephole with Auto-Pinned Visitor Claim + [CH-1] Hint!
	door.present_case({"npc": social.npcs[3], "is_real": true, "evidence_ok": true, "doppelganger": false, "rule_violated": false})
	player.set_mode(&"PEEPHOLE")
	for _i in range(42):
		hud.voice_box._process(0.04)
		await process_frame
	_save("res://qa_artifacts/raw_frames/p9_master/07_peephole_pinned_claim.png")
	door.reject_active_case()

	# 08: Beat 2 Clean 0.26s Eye-Contact Gaze-Triggered Jumpscare (0% Red Blood Blur!)
	hud.visible = false
	player.set_flashlight(false)
	player.mode = &"JUMPSCARE"
	if player.hands != null:
		player.hands.visible = false
	if player.camera_rig != null:
		player.camera_rig.global_position = Vector3(0.0, 1.54, -3.45)
		player.camera_rig.look_at(Vector3(0.0, 1.72, -4.32), Vector3.UP)
	js._spawn_rigged(&"mimic", &"04_Jumpscare_Unjaw", Color(1.0, 0.26, 0.14), 4.0, 3.0)
	if js._stage_pivot != null:
		js._stage_pivot.global_position = Vector3(0.0, 0.0, -4.32)
		js._stage_pivot.rotation.y = 0.0
	if player.camera_rig != null and player.camera_rig.camera != null:
		player.camera_rig.camera.position = Vector3.ZERO
		player.camera_rig.camera.fov = 52.0
	sd.set_blood_fx(0.0, 0.0)
	await _wait_frames(8)
	_save("res://qa_artifacts/raw_frames/p9_master/08_beat2_clean_eye_contact.png")
	js._clear_stage()
	hud.visible = true

	# 09: Retro Red-Stamp True Ending 1C
	gs.neg_coord_hits = 0
	gs.muddy_log_found = true
	scene.stage_3d_ending(&"dawn_6am", {"neg_coord_hits": 0, "complain": 0.0, "muddy_log_found": true})
	end_scr.show_ending(&"dawn_6am", {"neg_coord_hits": 0, "complain": 0.0, "muddy_log_found": true}, true)
	await _wait_frames(8)
	_save("res://qa_artifacts/raw_frames/p9_master/09_true_ending_1c_retro.png")

	print("CAPTURE_P9_MASTER_DONE")
	gs.collected_evidence = backup_ev
	gs.save_settings()
	gs.shift_active = false
	scene.queue_free()
	await _wait_frames(3)
	quit(0)


func _wait_frames(n: int) -> void:
	for i in range(n):
		await process_frame


func _save(path: String) -> void:
	var img := root.get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(path))
