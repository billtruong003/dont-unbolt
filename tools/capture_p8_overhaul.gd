extends SceneTree


func _initialize() -> void:
	await process_frame
	var dir := DirAccess.open("res://")
	if dir != null:
		dir.make_dir_recursive("qa_artifacts/raw_frames/p8_overhaul")

	var gs := root.get_node("GameState")
	var loc := root.get_node("Loc")
	var sd := root.get_node("ShaderDirector")
	sd.fast_test_mode = false
	loc.set_lang(&"vi")
	gs.set_difficulty(&"normal")

	# 01: Retro Hand-Sketched MainMenu Cover (VI) — Boiling Crimson Underline & 3D Hallway Cam
	var menu := (load("res://scenes/main_menu.tscn") as PackedScene).instantiate() as MainMenu
	root.add_child(menu)
	await _wait_frames(8)
	_save("res://qa_artifacts/raw_frames/p8_overhaul/01_retro_sketch_menu_vi.png")

	# 02: Hand-Sketched Settings Screen (////////X----- Scribble Tally Sliders)
	menu.open_settings(true)
	await _wait_frames(6)
	_save("res://qa_artifacts/raw_frames/p8_overhaul/02_sketch_settings_sliders.png")

	# 03: Live English Localization (EN) Cover ("NEGATIVE COORDINATE" + Probation Difficulty)
	menu.open_settings(false)
	gs.set_difficulty(&"easy")
	loc.set_lang(&"en")
	menu._refresh_texts()
	await _wait_frames(6)
	_save("res://qa_artifacts/raw_frames/p8_overhaul/03_live_english_locale_en.png")
	loc.set_lang(&"vi")
	gs.set_difficulty(&"normal")
	menu.queue_free()
	await _wait_frames(3)

	# Boot Apartment Shift for Panels 04..09
	gs.play_cold_open = false
	gs.start_shift(&"standard", 808)
	var scene := (load("res://scenes/apartment_shift.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	await _wait_frames(8)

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

	# 04: 3-Shot Slow-Burn Cold Open — Shot 2 (Sealed Concrete Basement B1 Slab & Glowing DP2 Incense)
	hud.visible = false
	var cod := ColdOpenDirector.new()
	cod.name = "CaptureColdOpen"
	fx.add_child(cod)
	cod.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await process_frame
	cod._player = player
	cod._hud = hud
	player.mode = &"COLD_OPEN"
	if player.hands != null:
		player.hands.visible = false
	cod._skip_lbl.text = cod._t(&"INTRO_SKIP")
	cod._caption_lbl.text = cod._t(&"INTRO_SHOT_2")
	cod._caption_lbl.visible_characters = -1
	cod._fade_rect.color.a = 0.0
	cod.queue_redraw()
	if player.camera_rig != null:
		player.camera_rig.global_position = Vector3(3.62, 0.84, -8.12)
		player.camera_rig.look_at(Vector3(5.46, 0.72, -7.85), Vector3.UP)
		if player.camera_rig.camera != null:
			player.camera_rig.camera.position = Vector3.ZERO
			player.camera_rig.camera.fov = 54.0
	await _wait_frames(6)
	_save("res://qa_artifacts/raw_frames/p8_overhaul/04_cold_open_shot2_shrine.png")
	cod.queue_free()
	hud.visible = true
	hud.cold_open_active = false
	hud._last_obj_text = ""
	hud._refresh_vhs_objective()
	if player.hands != null:
		player.hands.visible = true
	if player.camera_rig != null and player.camera_rig.camera != null:
		player.camera_rig.camera.fov = 72.0
	player.mode = &"WALKING"
	player.set_mode(&"SEATED")
	await _wait_frames(4)

	# 05: Torn 1998 Lined Notebook Paper & Unlocked Basement B1 Diary ([Q] Flip View)
	gs.in_game_hours = 4.35
	social.resolve_decision({"npc": social.npcs[0], "is_real": true}, true, dm)
	social.resolve_decision({"npc": social.npcs[1], "is_real": true}, true, dm)
	social.resolve_decision({"npc": social.npcs[3], "is_real": true}, true, dm)
	note.open_discipline_sheet(33.0)
	hud.voice_box.visible = false
	await _wait_frames(6)
	_save("res://qa_artifacts/raw_frames/p8_overhaul/05_torn_lined_note_b1_diary.png")
	note.close_doc()
	await _wait_frames(3)

	# 06: 3:33 AM CH-0 // HẦM B1 [-13.4 MHz] Broadcast + Floating VHS Ink-Smudge VisualVoiceBox
	gs.in_game_hours = 3.55
	player.set_mode(&"SEATED")
	player.yaw = deg_to_rad(14.0)
	player.pitch = deg_to_rad(-11.0)
	if player.camera_rig != null:
		player.camera_rig.snap_to_target()
		player.camera_rig.update_rig(0.05, 0.0, player.pitch, player.yaw)
	radar.set_channel(2)
	radar.set_frequency(float(radar.neg_zones[2][0]))
	ed.trigger_ch0_basement_broadcast()
	for _i in range(42):
		hud.voice_box._process(0.04)
		await process_frame
	_save("res://qa_artifacts/raw_frames/p8_overhaul/06_vhs_voicebox_ch0_333am.png")
	radar.set_frequency(float(radar.target_freqs[2]))
	hud.voice_box.visible = false

	# 07: DP2 OFF — Visible Layer-1 Rising Black Puddle with Cô Thủy's Hair & Arms Emerging in Hallway!
	fl_int.on_interact_start(player)
	door.set_door_open(false)
	dm.trip_dp(&"dp2")
	player.set_mode(&"WALKING")
	player.set_flashlight(true)
	player.global_position = Vector3(0.42, 0.0, -5.85)
	player.yaw = deg_to_rad(-2.0)
	player.pitch = deg_to_rad(-20.0)
	if player.camera_rig != null:
		player.camera_rig.snap_to_target()
		player.camera_rig.update_rig(0.05, 0.0, player.pitch, player.yaw)
	for _i in range(28):
		scene._process(0.05)
		await process_frame
	_save("res://qa_artifacts/raw_frames/p8_overhaul/07_dp2_off_rising_black_puddle.png")
	dm.repair_dp(&"dp2")
	scene._process(0.05)

	# 08: Under-Chin Horror Uplight (y=0.68m) & FOV-Crunch (45 deg) Random Jumpscare Climax!
	hud.visible = false
	player.set_flashlight(false)
	player.mode = &"JUMPSCARE"
	if player.hands != null:
		player.hands.visible = false
	if player.camera_rig != null:
		player.camera_rig.global_position = Vector3(0.0, 1.50, -3.52)
		player.camera_rig.look_at(Vector3(0.0, 1.76, -4.22), Vector3.UP)
	js._spawn_rigged(&"mimic", &"04_Jumpscare_Lunge", Color(1.0, 0.26, 0.14), 4.2, 3.0)
	if js._stage_pivot != null:
		js._stage_pivot.global_position = Vector3(0.0, 0.0, -4.22)
		js._stage_pivot.rotation.y = 0.0
	if player.camera_rig != null and player.camera_rig.camera != null:
		player.camera_rig.camera.position = Vector3.ZERO
		player.camera_rig.camera.fov = 45.0
	sd.set_blood_fx(0.30, 0.58)
	await _wait_frames(8)
	_save("res://qa_artifacts/raw_frames/p8_overhaul/08_underchin_uplight_jumpscare.png")
	hud.visible = true
	js._clear_stage()
	sd.set_blood_fx(0.0, 0.0)
	if player.hands != null:
		player.hands.visible = true
	if player.camera_rig != null and player.camera_rig.camera != null:
		player.camera_rig.camera.fov = 72.0

	# 09: Retro VHS + Torn Paper + Tilted -11 deg Red Rubber Stamp Ending 1C (True Ending!)
	gs.neg_coord_hits = 0
	gs.muddy_log_found = true
	scene.stage_3d_ending(&"dawn_6am", {"neg_coord_hits": 0, "complain": 0.0, "muddy_log_found": true})
	end_scr.show_ending(&"dawn_6am", {"neg_coord_hits": 0, "complain": 0.0, "muddy_log_found": true}, true)
	await _wait_frames(8)
	_save("res://qa_artifacts/raw_frames/p8_overhaul/09_retro_red_stamp_ending_1c.png")

	print("CAPTURE_P8_OVERHAUL_DONE")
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
