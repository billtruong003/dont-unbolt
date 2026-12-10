extends SceneTree

func _initialize() -> void:
	await process_frame
	var dir := DirAccess.open("res://")
	if dir != null:
		dir.make_dir_recursive("qa_artifacts/raw_frames/final_views")

	# 1. Main Menu
	var menu := (load("res://scenes/main_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	await _wait_frames(5)
	_save("res://qa_artifacts/raw_frames/final_views/01_main_menu.png")
	menu.queue_free()
	await _wait_frames(2)

	var gs := root.get_node("GameState")
	gs.start_shift(&"standard", 777)
	var scene := (load("res://scenes/apartment_shift.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	await _wait_frames(4)

	var sv := scene.get_node("SubViewportContainer/SubViewport")
	var player := sv.get_node("Player") as PlayerController
	var radar := sv.get_node("SafeRoom/CrtRig/RadarController") as RadarController
	var door := sv.get_node("SafeRoom/IronDoor") as DoorController
	var social := scene.get_node("Systems/SocialDeduction") as SocialDeduction
	var drowned := sv.get_node("DrownedEntity") as DrownedStalker
	var mirror_vp := sv.get_node("LobbyLeft/ConvexMirror/MirrorViewport") as SubViewport
	var end_scr := scene.get_node("FxOverlay/EndingScreen") as EndingScreen

	# 2. SafeRoom & CRT (clean desk layout)
	player.set_mode(&"SEATED")
	player.yaw = 0.0
	player.pitch = deg_to_rad(-14.0)
	radar.set_channel(1)
	radar.set_frequency(float(radar.target_freqs[1]))
	await _wait_frames(8)
	_save("res://qa_artifacts/raw_frames/final_views/02_saferoom_crt.png")

	# 3. CRT_FOCUS Zoomed-In View (Tactile Knob + Dial + Clear CH-1)
	player.set_mode(&"CRT_FOCUS")
	if player.camera_rig != null and player.crt_anchor != null:
		player.camera_rig.global_transform = player.crt_anchor.global_transform
	radar.set_channel(1)
	radar.set_frequency(float(radar.target_freqs[1]))
	await _wait_frames(8)
	_save("res://qa_artifacts/raw_frames/final_views/03_crt_focus_knob.png")

	# 4. Peephole Anh Hau (front-facing shipper with parcel)
	radar.glitch_timer = 0.0
	door.present_case({"npc": social.npcs[3], "is_real": true, "evidence_ok": true, "doppelganger": false, "rule_violated": false})
	player.set_mode(&"PEEPHOLE")
	if player.camera_rig != null and player.peephole_anchor != null:
		player.camera_rig.global_transform = player.peephole_anchor.global_transform
	await _wait_frames(12)
	_save("res://qa_artifacts/raw_frames/final_views/04_peephole_npc.png")

	# 5. Convex Mirror SEES Drowned
	drowned.set_in_hallway(true)
	drowned.set_step(2)
	mirror_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	player.set_mode(&"WALKING")
	player.set_flashlight(true)
	player.global_position = Vector3(-2.4, 0.0, -8.2)
	player.yaw = deg_to_rad(-18.0)
	player.pitch = deg_to_rad(14.0)
	await _wait_frames(6)
	_save("res://qa_artifacts/raw_frames/final_views/05_mirror_drowned.png")

	# 6. DP2 Incense Shrine (Open Alcove)
	player.global_position = Vector3(3.3, 0.0, -7.75)
	player.yaw = deg_to_rad(-90.0)
	player.pitch = deg_to_rad(-10.0)
	await _wait_frames(5)
	_save("res://qa_artifacts/raw_frames/final_views/06_dp2_incense.png")

	# 7-9. Three Endings
	end_scr.show_ending(&"dawn_6am", {"neg_coord_hits": 2})
	await _wait_frames(3)
	_save("res://qa_artifacts/raw_frames/final_views/07_ending_6am.png")

	end_scr.show_ending(&"madman", {})
	await _wait_frames(3)
	_save("res://qa_artifacts/raw_frames/final_views/08_ending_madman.png")

	end_scr.show_ending(&"caught", {"entity": &"drowned"})
	await _wait_frames(3)
	_save("res://qa_artifacts/raw_frames/final_views/09_ending_caught.png")

	print("CAPTURE_FINAL_DONE")
	gs.shift_active = false
	scene.queue_free()
	await _wait_frames(2)
	quit(0)


func _wait_frames(n: int) -> void:
	for i in range(n):
		await process_frame


func _save(path: String) -> void:
	var img := root.get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(path))
