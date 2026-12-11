extends SceneTree

func _initialize() -> void:
	await process_frame
	var out_dir := "res://qa_artifacts/raw_frames/e2e_v61"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	var loc := root.get_node_or_null("Loc")
	var gs := root.get_node_or_null("GameState")
	if loc != null:
		loc.set_lang(&"en")

	# 1. MainMenu EN
	var menu_scn := load("res://scenes/main_menu.tscn") as PackedScene
	var menu := menu_scn.instantiate()
	root.add_child(menu)
	for _i in range(5):
		await process_frame
	await _snap(out_dir, "01_menu_en.png")
	menu.queue_free()
	await process_frame

	# 2. Apartment Shift EN
	var game_scn := load("res://scenes/apartment_shift.tscn") as PackedScene
	var game := game_scn.instantiate()
	root.add_child(game)
	for _i in range(8):
		await process_frame
	await _snap(out_dir, "02_booth_en.png")

	# 3. CRT CCTV + Visitor Slip EN
	var door := game.find_children("*", "DoorController", true, false)
	var social := game.find_children("*", "SocialDeduction", true, false)
	if not door.is_empty() and not social.is_empty():
		var dc := door[0] as DoorController
		var sd := social[0] as SocialDeduction
		if not sd.npcs.is_empty():
			dc.present_case({"npc": sd.npcs[0], "is_real": true, "verification_stage": gs.get_verification_stage() if gs != null else 1})
	var radar := game.find_children("*", "RadarController", true, false)
	if not radar.is_empty():
		(radar[0] as RadarController).set_channel(2)
	for _i in range(4):
		await process_frame
	await _snap(out_dir, "03_cctv_slip_en.png")

	# 4. Peephole NPC EN
	if not door.is_empty():
		var cam := (door[0] as DoorController).get_node_or_null("PeepholeCam") as Camera3D
		if cam != null:
			cam.make_current()
	for _i in range(4):
		await process_frame
	await _snap(out_dir, "04_peephole_en.png")

	# 5. Evidence Inspector 3D EN
	var found_insp := game.find_children("*", "EvidenceInspector3D", true, false)
	if not found_insp.is_empty():
		var insp := found_insp[0] as EvidenceInspector3D
		if gs != null:
			gs.collected_evidence.assign([&"EV_05"])
		insp.open_evidence(&"EV_05", [&"EV_05"])
		for _i in range(4):
			await process_frame
		await _snap(out_dir, "05_inspector_en.png")
		insp.close_inspector()

	# 6. Pause Menu EN
	var found_pause := game.find_children("*", "PauseMenu", true, false)
	if not found_pause.is_empty():
		var pm := found_pause[0] as Control
		pm.visible = true
		for _i in range(4):
			await process_frame
		await _snap(out_dir, "06_pause_en.png")

	if loc != null:
		loc.set_lang(&"vi")
	print("CAPTURE_E2E_V61_OK: 6 frames")
	quit(0)


func _snap(dir_path: String, fname: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	img.resize(480, 270, Image.INTERPOLATE_BILINEAR)
	img.save_png(ProjectSettings.globalize_path(dir_path + "/" + fname))
