extends SceneTree

func _initialize() -> void:
	await process_frame
	var dir := DirAccess.open("res://")
	if dir != null:
		dir.make_dir_recursive("qa_artifacts/raw_frames/final_clip")

	var gs := root.get_node("GameState")
	gs.start_shift(&"standard", 777)

	var menu := (load("res://scenes/main_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	for f in range(18):
		await process_frame
		_save_frame(f)
	menu.queue_free()
	await process_frame

	var scene := (load("res://scenes/apartment_shift.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	await process_frame

	var sv := scene.get_node("SubViewportContainer/SubViewport")
	var player := sv.get_node("Player") as PlayerController
	var radar := sv.get_node("SafeRoom/CrtRig/RadarController") as RadarController
	var door := sv.get_node("SafeRoom/IronDoor") as DoorController
	var social := scene.get_node("Systems/SocialDeduction") as SocialDeduction
	var drowned := sv.get_node("DrownedEntity") as DrownedStalker
	var mirror_vp := sv.get_node("LobbyLeft/ConvexMirror/MirrorViewport") as SubViewport
	var end_scr := scene.get_node("FxOverlay/EndingScreen") as EndingScreen

	player.set_mode(&"SEATED")
	player.yaw = deg_to_rad(8.0)
	player.pitch = deg_to_rad(-16.0)
	radar.set_channel(1)
	radar.set_frequency(float(radar.target_freqs[1]))

	for f in range(18, 120):
		if f == 34:
			radar.set_frequency(float(radar.neg_zones[1][0]))
			radar.step(1.6)
		elif f == 48:
			radar.glitch_timer = 0.0
			door.present_case({"npc": social.npcs[3], "is_real": true, "evidence_ok": true, "doppelganger": false, "rule_violated": false})
			player.set_mode(&"PEEPHOLE")
		elif f == 72:
			player.set_mode(&"WALKING")
			player.set_flashlight(true)
			drowned.set_in_hallway(true)
			drowned.set_step(2)
			mirror_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			player.global_position = Vector3(-2.4, 0.0, -8.2)
			player.yaw = deg_to_rad(-18.0)
			player.pitch = deg_to_rad(14.0)
		elif f == 100:
			end_scr.show_ending(&"dawn_6am", {"neg_coord_hits": 2})
		await process_frame
		_save_frame(f)

	print("RECORD_FINAL_DONE")
	gs.shift_active = false
	scene.queue_free()
	await process_frame
	await process_frame
	quit(0)


func _save_frame(f: int) -> void:
	var img := root.get_texture().get_image()
	var out := ProjectSettings.globalize_path("res://qa_artifacts/raw_frames/final_clip/frame_%04d.png" % f)
	img.save_png(out)
