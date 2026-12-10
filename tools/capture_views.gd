extends SceneTree

func _initialize() -> void:
	await process_frame
	var dir := DirAccess.open("res://")
	if dir != null:
		dir.make_dir_recursive("qa_artifacts/raw_frames/p3_views")

	var scene := (load("res://scenes/apartment_shift.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame

	var sv := scene.get_node("SubViewportContainer/SubViewport")
	var player := sv.get_node("Player") as PlayerController
	var door := sv.get_node("SafeRoom/IronDoor") as DoorController
	var social := scene.get_node("Systems/SocialDeduction") as SocialDeduction
	var drowned := sv.get_node("DrownedEntity") as DrownedStalker
	var note := scene.get_node("FxOverlay/NoteOverlay") as NoteOverlay
	var radar := sv.get_node("SafeRoom/CrtRig/RadarController") as RadarController
	var mirror_vp := sv.get_node("LobbyLeft/ConvexMirror/MirrorViewport") as SubViewport

	# 1. Peephole Fisheye looking at Anh Hau
	var hau := social.npcs[3]
	door.present_case({"npc": hau, "is_real": true, "evidence_ok": true, "doppelganger": false, "rule_violated": false})
	player.set_mode(&"PEEPHOLE")
	await _wait_frames(32)
	_save("res://qa_artifacts/raw_frames/p3_views/01_peephole_npc.png")

	# 2. Note Overlay Rules
	player.set_mode(&"SEATED")
	note.visible = true
	await _wait_frames(4)
	_save("res://qa_artifacts/raw_frames/p3_views/02_note_rules.png")
	note.visible = false

	# 3. Player Camera CANNOT see The Drowned (standing in hallway looking right at step 2!)
	drowned.set_in_hallway(true)
	drowned.set_step(2) # (0, 0, -4.2)
	mirror_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	player.set_mode(&"WALKING")
	player.set_flashlight(true)
	player.global_position = Vector3(0.0, 0.0, -6.5)
	player.yaw = deg_to_rad(180.0) # Looking back down hallway at (0, 0, -4.2)
	player.pitch = deg_to_rad(-5.0)
	await _wait_frames(6)
	_save("res://qa_artifacts/raw_frames/p3_views/03_player_no_drowned.png")

	# 4. Convex Mirror SEES The Drowned clearly!
	player.global_position = Vector3(-2.4, 0.0, -8.2)
	player.yaw = deg_to_rad(-18.0)
	player.pitch = deg_to_rad(14.0)
	await _wait_frames(6)
	_save("res://qa_artifacts/raw_frames/p3_views/04_mirror_sees_drowned.png")

	# 5. Sleeper Blood + Red Ink Note
	player.set_flashlight(false)
	player.set_mode(&"SEATED")
	social.add_sleeper_curse()
	note.set_rules(social.active_rules)
	note.visible = true
	await _wait_frames(4)
	_save("res://qa_artifacts/raw_frames/p3_views/05_sleeper_red_ink.png")
	note.visible = false

	# 6. CH-3 Crawler Anomaly on CRT
	var lan := social.npcs[2]
	door.present_case({"npc": lan, "is_real": false, "evidence_ok": true, "doppelganger": true, "rule_violated": false})
	radar.set_channel(3)
	radar.set_frequency(float(radar.target_freqs[3]))
	player.yaw = deg_to_rad(8.0)
	player.pitch = deg_to_rad(-16.0)
	await _wait_frames(12)
	_save("res://qa_artifacts/raw_frames/p3_views/06_ch3_crawler.png")

	print("CAPTURE_P3_DONE")
	quit(0)


func _wait_frames(n: int) -> void:
	for i in range(n):
		await process_frame


func _save(path: String) -> void:
	var img := root.get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(path))
