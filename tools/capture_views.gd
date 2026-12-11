extends SceneTree

func _initialize() -> void:
	await process_frame
	var dir := DirAccess.open("res://")
	if dir != null:
		dir.make_dir_recursive("qa_artifacts/raw_frames/final_views")

	# 1. 3D Living VHS Main Menu
	var menu := (load("res://scenes/main_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	await _wait_frames(8)
	_save("res://qa_artifacts/raw_frames/final_views/01_main_menu.png")
	menu.queue_free()
	await _wait_frames(3)

	var gs := root.get_node("GameState")
	gs.start_shift(&"standard", 777)
	var scene := (load("res://scenes/apartment_shift.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	await _wait_frames(6)

	var sv := scene.get_node("SubViewportContainer/SubViewport")
	var player := sv.get_node("Player") as PlayerController
	var radar := sv.get_node("SafeRoom/CrtRig/RadarController") as RadarController
	var stage := sv.get_node("SafeRoom/CrtRig/DioramaStage") as DioramaStage
	var dios := sv.get_node("Dioramas") as Node3D
	var door := sv.get_node("SafeRoom/IronDoor") as DoorController
	var npc_actor := sv.get_node("SafeRoom/IronDoor/NpcSpot/NpcActor") as NpcActor
	var fl_int := sv.get_node("SafeRoom/SecurityDesk/FlashlightInteract") as Interactable
	var social := scene.get_node("Systems/SocialDeduction") as SocialDeduction
	var drowned := sv.get_node("DrownedEntity") as DrownedStalker
	var mirror_vp := sv.get_node("LobbyLeft/ConvexMirror/MirrorViewport") as SubViewport
	var hud := scene.get_node("FxOverlay/HUD") as HudController
	var end_scr := scene.get_node("FxOverlay/EndingScreen") as EndingScreen

	# 2. SafeRoom Desk + 5-Zone Chilla's Art UI + [Hold TAB] Casio F-91W Wristwatch
	gs.in_game_hours = 2.25
	player.set_mode(&"SEATED")
	player.yaw = deg_to_rad(4.0)
	player.pitch = deg_to_rad(-12.0)
	radar.set_channel(1)
	radar.set_frequency(float(radar.target_freqs[1]))
	hud.voice_box.visible = false
	hud.wristwatch.set_peek_held(true)
	for _i in range(10):
		hud.wristwatch._process(0.05)
		await process_frame
	_save("res://qa_artifacts/raw_frames/final_views/02_saferoom_5zone_watch.png")
	hud.wristwatch.set_peek_held(false)
	for _i in range(8):
		hud.wristwatch._process(0.05)
		await process_frame

	# 3. CRT_FOCUS Closeup + Subliminal Negative Coordinate Crimson Frame (CH-1 DoppelShadow!)
	player.set_mode(&"CRT_FOCUS")
	if player.camera_rig != null and player.crt_anchor != null:
		player.camera_rig.global_transform = player.crt_anchor.global_transform
	radar.set_channel(1)
	radar.set_frequency(float(radar.target_freqs[1]))
	hud.voice_box.visible = false
	stage.update_crt_fx(0.96, true, 0.0)
	stage.set_negative_subliminal(0.92, dios)
	await _wait_frames(8)
	_save("res://qa_artifacts/raw_frames/final_views/03_crt_neg_subliminal.png")
	stage.set_negative_subliminal(0.0, dios)
	stage.update_crt_fx(1.0, false, 0.0)

	# 4. Peephole V4 Rigged Chu Tu Xe Om + Visual-Voice Bottom Choice Bar ([E] | [R])
	fl_int.on_interact_start(player)
	door.present_case({"npc": social.npcs[4], "is_real": true, "evidence_ok": true, "doppelganger": false, "rule_violated": false})
	player.set_mode(&"PEEPHOLE")
	if player.camera_rig != null and player.peephole_anchor != null:
		player.camera_rig.global_transform = player.peephole_anchor.global_transform
	for _i in range(28):
		hud.voice_box._process(0.05)
		await process_frame
	_save("res://qa_artifacts/raw_frames/final_views/04_peephole_v4_npc.png")

	# 5. Face-to-Face Open Door Visitor (let door swing full 38 deg open, unobstructed Di Nam + 2-Hand Viewmodel)
	door.active_case = {}
	door.set_knocking(false)
	door.set_door_open(true)
	var face_l := door.get_node_or_null("PeepholeFaceLight") as OmniLight3D
	if face_l != null:
		face_l.visible = true
	npc_actor.show_npc(social.npcs[0].model_path, &"01_Idle_Creepy", 1)
	for _i in range(28):
		door._process(0.033)
	player.set_mode(&"WALKING")
	player.set_flashlight(true)
	player.set_carrying_thermos(true)
	player.global_position = Vector3(0.22, 0.0, -1.42)
	player.yaw = deg_to_rad(8.0)
	player.pitch = deg_to_rad(-3.0)
	if player.camera_rig != null:
		player.camera_rig.snap_to_target()
		player.camera_rig.update_rig(0.05, 0.0, player.pitch, player.yaw)
	hud.voice_box.set_door_choices(false)
	hud.voice_box.enqueue_voice("Dì Năm Tổ Trưởng", "Cảm ơn chú nhiều nghen! Để dì ra gầm cầu thang thắp lại bát nhang cho ấm cúng!", VisualVoiceBox.P0_CRITICAL, &"blip_female", 5.0)
	for _i in range(30):
		hud.voice_box._process(0.05)
		await process_frame
	_save("res://qa_artifacts/raw_frames/final_views/05_face_to_face_door_hands.png")
	npc_actor.hide_npc()
	door.set_door_open(false)
	hud.voice_box.visible = false

	# 6. ConvexMirror Dead-On View: MirrorFace clearly shows V4 Rigged The Drowned stalking behind!
	var lobby_l := sv.get_node_or_null("LobbyLeft/LobbyLight") as OmniLight3D
	if lobby_l != null:
		lobby_l.light_energy = 1.9
	drowned.set_in_hallway(true)
	drowned.global_position = Vector3(-1.65, 0.0, -8.15)
	drowned._face_target(Vector3(-2.35, 0.0, -9.35))
	var m_rim := OmniLight3D.new()
	m_rim.layers = 2
	m_rim.light_cull_mask = 2
	m_rim.light_color = Color(0.58, 0.84, 0.92)
	m_rim.light_energy = 1.05
	m_rim.omni_range = 4.0
	m_rim.position = Vector3(-1.95, 1.55, -8.65)
	sv.add_child(m_rim)
	mirror_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	player.set_mode(&"WALKING")
	player.set_flashlight(true)
	player.set_carrying_thermos(true)
	player.global_position = Vector3(-3.02, 0.0, -8.84)
	player.yaw = deg_to_rad(-42.0)
	player.pitch = deg_to_rad(25.0)
	if player.camera_rig != null:
		player.camera_rig.snap_to_target()
		player.camera_rig.update_rig(0.05, 0.0, player.pitch, player.yaw)
	await _wait_frames(10)
	_save("res://qa_artifacts/raw_frames/final_views/06_mirror_drowned_v4.png")
	m_rim.queue_free()

	# 7-9. Live In-Engine 3D Endings (1B Dawn + Secret Stinger, 2 Fired, 3 CAM-02 Missing Guard)
	scene.stage_3d_ending(&"dawn_6am", {"neg_coord_hits": 3, "complain": 0.0})
	if stage != null:
		stage.update_crt_fx(0.95, true, 0.0)
		stage.set_negative_subliminal(0.95, dios)
	end_scr.show_ending(&"dawn_6am", {"neg_coord_hits": 3, "complain": 0.0}, true)
	await _wait_frames(8)
	_save("res://qa_artifacts/raw_frames/final_views/07_ending_1b_dawn_3d.png")

	scene.stage_3d_ending(&"madman", {"complain": 100.0})
	end_scr.show_ending(&"madman", {"complain": 100.0}, true)
	await _wait_frames(8)
	_save("res://qa_artifacts/raw_frames/final_views/08_ending_2_fired_3d.png")

	scene.stage_3d_ending(&"caught", {"entity": &"mimic"})
	end_scr.show_ending(&"caught", {"entity": &"mimic"}, true)
	await _wait_frames(8)
	_save("res://qa_artifacts/raw_frames/final_views/09_ending_3_cam02_missing.png")

	print("CAPTURE_FINAL_DONE")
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
