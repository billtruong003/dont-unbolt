extends SceneTree


func _initialize() -> void:
	await process_frame
	var dir := DirAccess.open("res://")
	if dir != null:
		dir.make_dir_recursive("qa_artifacts/raw_frames/p8_clip")

	var gs := root.get_node("GameState")
	var loc := root.get_node("Loc")
	var sd := root.get_node("ShaderDirector")
	sd.fast_test_mode = false
	loc.set_lang(&"vi")
	gs.set_difficulty(&"normal")

	# Frames 0..23: Retro Hand-Sketched Main Menu (6-FPS boiling underline -> Sketch Tally Settings -> Cover)
	var menu := (load("res://scenes/main_menu.tscn") as PackedScene).instantiate() as MainMenu
	root.add_child(menu)
	for f in range(24):
		if f == 11:
			menu.open_settings(true)
		elif f == 20:
			menu.open_settings(false)
		await process_frame
		_save_frame(f)
	menu.queue_free()
	await process_frame

	gs.play_cold_open = false
	gs.start_shift(&"standard", 808)
	var scene := (load("res://scenes/apartment_shift.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame

	var sv := scene.get_node("SubViewportContainer/SubViewport")
	var player := sv.get_node("Player") as PlayerController
	var radar := sv.get_node("SafeRoom/CrtRig/RadarController") as RadarController
	var door := sv.get_node("SafeRoom/IronDoor") as DoorController
	var fl_int := sv.get_node("SafeRoom/SecurityDesk/FlashlightInteract") as Interactable
	var dm := scene.get_node("Systems/DefenseManager") as DefenseManager
	var social := scene.get_node("Systems/SocialDeduction") as SocialDeduction
	var ed := scene.get_node("Systems/EventDirector") as EventDirector
	var js := scene.get_node("Systems/JumpscareDirector") as JumpscareDirector
	var drowned := sv.get_node("DrownedEntity") as DrownedStalker
	var hud := scene.get_node("FxOverlay/HUD") as HudController
	var note := scene.get_node("FxOverlay/NoteOverlay") as NoteOverlay
	var end_scr := scene.get_node("FxOverlay/EndingScreen") as EndingScreen
	var fx := scene.get_node("FxOverlay")

	# Frames 24..43: Slow-Burn 3D Cold Open Shot 3 gliding seamlessly through SafeRoom doorway into Guard Chair!
	var cod := ColdOpenDirector.new()
	fx.add_child(cod)
	cod.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await process_frame
	hud.visible = false
	cod._player = player
	cod._hud = hud
	player.mode = &"COLD_OPEN"
	hud.cold_open_active = true
	hud._refresh_vhs_objective()
	if player.hands != null:
		player.hands.visible = false
	cod._skip_lbl.text = cod._t(&"INTRO_SKIP")
	cod._caption_lbl.text = cod._t(&"INTRO_SHOT_3")
	cod._caption_lbl.visible_characters = -1
	cod._fade_rect.color.a = 0.0
	door.set_door_open(true)
	var seat_pos := player.seat_anchor.global_position if player.seat_anchor != null else Vector3(-0.10, 1.24, -0.22)
	for f in range(24, 44):
		var r := float(f - 24) / 19.0
		var sr := r * r * (3.0 - 2.0 * r)
		if player.camera_rig != null:
			player.camera_rig.global_position = Vector3(0.0, 1.48, -2.32).lerp(seat_pos, sr)
			player.camera_rig.look_at(Vector3(-0.04, 1.06, -0.68).lerp(Vector3(-0.04, 1.02, -1.45), sr), Vector3.UP)
			if player.camera_rig.camera != null:
				player.camera_rig.camera.fov = lerpf(62.0, 72.0, sr)
		await process_frame
		_save_frame(f)
	cod.queue_free()
	door.set_door_open(false)
	hud.visible = true
	hud.cold_open_active = false
	hud._last_obj_text = ""
	hud._refresh_vhs_objective()
	if player.hands != null:
		player.hands.visible = true
	fl_int.on_interact_start(player)

	for f in range(44, 120):
		if f == 44:
			# Seated 3:33 AM CH-0 Broadcast + Floating VHS VoiceBox -> Torn Paper B1 Diary at f=54
			gs.in_game_hours = 3.55
			player.mode = &"WALKING"
			player.set_mode(&"SEATED")
			player.yaw = deg_to_rad(14.0)
			player.pitch = deg_to_rad(-11.0)
			radar.set_channel(2)
			radar.set_frequency(float(radar.neg_zones[2][0]))
			ed.trigger_ch0_basement_broadcast()
		elif f >= 44 and f < 54:
			hud.voice_box._process(0.05)
		elif f == 54:
			radar.set_frequency(float(radar.target_freqs[2]))
			social.resolve_decision({"npc": social.npcs[0], "is_real": true}, true, dm)
			social.resolve_decision({"npc": social.npcs[1], "is_real": true}, true, dm)
			social.resolve_decision({"npc": social.npcs[3], "is_real": true}, true, dm)
			note.open_discipline_sheet(33.0)
			hud.voice_box.visible = false
		elif f == 66:
			# Hallway DP2 OFF: Visible Rising Black Puddle -> Flashlight beam forces hands under tiles!
			note.close_doc()
			radar.set_frequency(float(radar.target_freqs[2]))
			dm.trip_dp(&"dp2")
			player.set_mode(&"WALKING")
			player.set_flashlight(true)
			player.global_position = Vector3(0.42, 0.0, -5.65)
			player.yaw = deg_to_rad(-2.0)
			player.pitch = deg_to_rad(-19.0)
			if player.camera_rig != null:
				player.camera_rig.snap_to_target()
			for _k in range(18):
				scene._process(0.05)
		elif f > 66 and f < 92:
			player.global_position.z = lerpf(-5.65, -6.25, float(f - 66) / 25.0)
			if f == 78:
				drowned.accumulate_puddle_flashlight(0.95, true)
			scene._process(0.05)
		elif f == 92:
			# Under-Chin Uplight + FOV-Crunch Random Jumpscare Lunge!
			dm.repair_dp(&"dp2")
			hud.visible = false
			player.set_flashlight(false)
			player.mode = &"JUMPSCARE"
			if player.hands != null:
				player.hands.visible = false
			if player.camera_rig != null:
				player.camera_rig.global_position = Vector3(0.0, 1.50, -3.52)
				player.camera_rig.look_at(Vector3(0.0, 1.76, -4.22), Vector3.UP)
				if player.camera_rig.camera != null:
					player.camera_rig.camera.position = Vector3.ZERO
			js._spawn_rigged(&"mimic", &"04_Jumpscare_Lunge", Color(1.0, 0.26, 0.14), 4.2, 3.0)
			if js._stage_pivot != null:
				js._stage_pivot.global_position = Vector3(0.0, 0.0, -4.52)
			sd.set_blood_fx(0.30, 0.58)
		elif f > 92 and f < 104:
			if js._stage_pivot != null:
				js._stage_pivot.global_position.z = lerpf(-4.52, -4.18, float(f - 92) / 11.0)
			if player.camera_rig != null and player.camera_rig.camera != null:
				player.camera_rig.camera.fov = lerpf(64.0, 44.5, float(f - 92) / 11.0)
		elif f == 104:
			# Sunlit 6:30 AM True Ending 1C: Retro Torn Paper + -11 deg Red Rubber Stamp!
			js._clear_stage()
			sd.set_blood_fx(0.0, 0.0)
			gs.neg_coord_hits = 0
			gs.muddy_log_found = true
			scene.stage_3d_ending(&"dawn_6am", {"neg_coord_hits": 0, "complain": 0.0, "muddy_log_found": true})
			end_scr.show_ending(&"dawn_6am", {"neg_coord_hits": 0, "complain": 0.0, "muddy_log_found": true}, true)

		await process_frame
		_save_frame(f)

	print("RECORD_P8_CLIP_DONE")
	gs.shift_active = false
	scene.queue_free()
	await process_frame
	await process_frame
	quit(0)


func _save_frame(f: int) -> void:
	var img := root.get_texture().get_image()
	var out := ProjectSettings.globalize_path("res://qa_artifacts/raw_frames/p8_clip/frame_%04d.png" % f)
	img.save_png(out)
