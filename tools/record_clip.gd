extends SceneTree

func _initialize() -> void:
	await process_frame
	var dir := DirAccess.open("res://")
	if dir != null:
		dir.make_dir_recursive("qa_artifacts/raw_frames/final_clip")

	var gs := root.get_node("GameState")
	gs.start_shift(&"standard", 777)

	# Frames 0..17: 3D Living VHS Main Menu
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
	await process_frame

	var sv := scene.get_node("SubViewportContainer/SubViewport")
	var player := sv.get_node("Player") as PlayerController
	var radar := sv.get_node("SafeRoom/CrtRig/RadarController") as RadarController
	var door := sv.get_node("SafeRoom/IronDoor") as DoorController
	var npc_actor := sv.get_node("SafeRoom/IronDoor/NpcSpot/NpcActor") as NpcActor
	var fl_int := sv.get_node("SafeRoom/SecurityDesk/FlashlightInteract") as Interactable
	var social := scene.get_node("Systems/SocialDeduction") as SocialDeduction
	var drowned := sv.get_node("DrownedEntity") as DrownedStalker
	var mirror_vp := sv.get_node("LobbyLeft/ConvexMirror/MirrorViewport") as SubViewport
	var hud := scene.get_node("FxOverlay/HUD") as HudController
	var end_scr := scene.get_node("FxOverlay/EndingScreen") as EndingScreen

	fl_int.on_interact_start(player)
	hud.voice_box.visible = false
	gs.in_game_hours = 2.40
	player.set_mode(&"SEATED")
	player.yaw = deg_to_rad(18.0)
	player.pitch = deg_to_rad(-12.0)
	radar.set_channel(1)
	radar.set_frequency(float(radar.target_freqs[1]))

	for f in range(18, 120):
		if f >= 18 and f < 40:
			# Seated Free-Look Panning + [Hold TAB] Casio Wristwatch
			player.yaw = lerpf(deg_to_rad(18.0), deg_to_rad(-16.0), float(f - 18) / 21.0)
			if f == 24:
				hud.wristwatch.set_peek_held(true)
			elif f == 36:
				hud.wristwatch.set_peek_held(false)
				radar.set_channel(3)
				radar.set_frequency(float(radar.target_freqs[3]))
		elif f == 40:
			# Peephole Rigged Resident + Bottom Choice Bar
			door.present_case({"npc": social.npcs[3], "is_real": true, "evidence_ok": true, "doppelganger": false, "rule_violated": false})
			player.set_mode(&"PEEPHOLE")
		elif f == 54:
			# Open Door Face-to-Face: Anh Hau walks away with 02_Walk instead of vanishing!
			door.active_case = {}
			door.set_knocking(false)
			door.set_door_open(true)
			for _i in range(24):
				door._process(0.033)
			hud.voice_box.set_door_choices(false)
			npc_actor.show_npc(social.npcs[3].model_path, &"05_Hold_Item_Idle", 1)
			player.set_mode(&"WALKING")
			player.set_flashlight(true)
			player.global_position = Vector3(0.22, 0.0, -1.42)
			player.yaw = deg_to_rad(8.0)
			player.pitch = deg_to_rad(-3.0)
			if player.camera_rig != null:
				player.camera_rig.snap_to_target()
		elif f == 60:
			npc_actor.walk_away_and_hide(Vector3(-1.0, 0.0, -0.35), 1.4)
		elif f == 72:
			# Hallway Speed-Run with 2-Hand Viewmodels + ConvexMirror seeing V4 Rigged The Drowned
			door.set_door_open(false)
			hud.voice_box.visible = false
			player.set_mode(&"WALKING")
			player.set_flashlight(true)
			player.set_carrying_thermos(true)
			drowned.set_in_hallway(true)
			drowned.global_position = Vector3(-1.45, 0.0, -7.85)
			drowned._face_target(Vector3(-2.35, 0.0, -9.35))
			mirror_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			player.global_position = Vector3(-3.02, 0.0, -8.84)
			player.yaw = deg_to_rad(-42.0)
			player.pitch = deg_to_rad(25.0)
			if player.camera_rig != null:
				player.camera_rig.snap_to_target()
		elif f > 72 and f < 96:
			# Smooth mirror glance while Drowned creeps closer in reflection
			player.global_position.x = lerpf(-3.38, -3.15, float(f - 72) / 23.0)
			if f == 83:
				drowned.global_position = Vector3(-1.65, 0.0, -8.15)
				drowned._play_anim(&"02_Stalk_Creep")
		elif f == 96:
			# Live 3D Ending 1: 6:00 AM Dawn Sunlit Desk
			scene.stage_3d_ending(&"dawn_6am", {"neg_coord_hits": 0, "complain": 0.0})
			end_scr.show_ending(&"dawn_6am", {"neg_coord_hits": 0, "complain": 0.0}, true)
		elif f == 108:
			# Live 3D Ending 3: Next-Morning 06:18 AM CAM-02 Dropped Flashlight
			scene.stage_3d_ending(&"caught", {"entity": &"mimic"})
			end_scr.show_ending(&"caught", {"entity": &"mimic"}, true)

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
