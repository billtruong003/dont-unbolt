extends SceneTree

const SHIFT_SCENE = preload("res://scenes/apartment_shift.tscn")
const MENU_SCENE = preload("res://scenes/main_menu.tscn")
const TILE := Vector2i(560, 315)
const GUTTER: int = 8
const ARTIFACT := "res://qa_artifacts/sheet_P18.png"

var _frames: Array[Image] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("P18 capture requires live Vulkan")
		quit(1)
		return
	var gs := root.get_node("GameState")
	var loc := root.get_node("Loc")
	var previous_lang: StringName = loc.lang
	var previous_difficulty: StringName = gs.difficulty
	var previous_evidence: Array[StringName] = gs.collected_evidence.duplicate()
	root.get_node("ShaderDirector").fast_test_mode = true
	gs.set_difficulty(&"normal")
	gs.start_shift(&"standard", 18009)
	gs.play_cold_open = false
	gs.set_process(false)
	var scene := SHIFT_SCENE.instantiate()
	root.add_child(scene)
	for i: int in range(10):
		await process_frame
	var ftue := scene.get_node("Systems/FtuePhone") as FtuePhone
	ftue.finish_ftue()
	gs.in_game_hours = 2.35
	gs.collected_evidence.assign([&"EV_12"])
	for path: String in ["Systems/EventDirector", "Systems/DefenseManager"]:
		scene.get_node(path).set_process(false)

	var world := scene.get_node("SubViewportContainer/SubViewport")
	var player := world.get_node("Player") as PlayerController
	var radar := world.get_node("SafeRoom/CrtRig/RadarController") as RadarController
	var door := world.get_node("SafeRoom/IronDoor") as DoorController
	var hud := scene.get_node("FxOverlay/HUD") as HudController
	var note := scene.get_node("FxOverlay/NoteOverlay") as NoteOverlay
	var inspector := scene.get_node("FxOverlay/EvidenceInspector3D") as EvidenceInspector3D
	var ending := scene.find_children("*", "EndingScreen", true, false)[0] as EndingScreen
	var residents: Array[NpcProfile] = NpcCatalog.get_all_npcs()
	door.set_process(false)

	var languages: Array[StringName] = [&"vi", &"en"]
	for npc: NpcProfile in residents:
		for lang: StringName in languages:
			loc.set_lang(lang)
			player.set_mode(&"SEATED")
			door.present_case(_real_case(npc))
			player.set_mode(&"PEEPHOLE")
			player.camera_rig.snap_to_target()
			hud.voice_box.advance_or_skip()
			await _snap()

	player.set_mode(&"CRT_FOCUS")
	player.camera_rig.snap_to_target()
	for channel: int in [3, 4]:
		for lang: StringName in languages:
			loc.set_lang(lang)
			var visitor: NpcProfile = residents[2 if channel == 3 else 0]
			door.present_case(_real_case(visitor))
			radar.set_channel(channel)
			radar.set_frequency(float(radar.target_freqs[channel]))
			radar.step(RadarController.CLUE_DWELL_SEC)
			hud.voice_box.hide()
			await _snap(radar._stage._sub_viewport)
			var feed_key := StringName("CCTV_FEED_%d" % channel)
			if radar._stage._osd_cam_lbl.text != str(loc.t(feed_key)):
				push_error("P18 live camera header mismatch: %s" % feed_key)

	player.set_mode(&"SEATED")
	player.camera_rig.snap_to_target()
	hud.hide()
	for lang: StringName in languages:
		loc.set_lang(lang)
		VisualVoiceBox.testimony_log.clear()
		door._play_real_visitor_greeting_and_leave(door._case_seq_id, residents[4])
		note.open_discipline_sheet(22.0)
		hud.voice_box.hide()
		await _snap()
		note.close_doc()

	for lang: StringName in languages:
		loc.set_lang(lang)
		inspector.open_evidence(&"EV_12")
		await _snap()
		inspector.close_inspector()

	for has_order: bool in [true, false]:
		for page: int in [1, 2]:
			for lang: StringName in languages:
				loc.set_lang(lang)
				ending.show_ending(&"dawn_6am", {"muddy_log_found": true, "has_basement_report": has_order}, true)
				ending.set_page(page, true)
				await _snap()
				ending.hide()

	gs.shift_active = false
	gs.collected_evidence = previous_evidence
	scene.queue_free()
	await process_frame
	var menu := MENU_SCENE.instantiate() as MainMenu
	root.add_child(menu)
	for lang: StringName in languages:
		loc.set_lang(lang)
		menu.open_credits(true)
		await _snap()
		menu.open_credits(false)
	menu.queue_free()
	await process_frame
	loc.set_lang(previous_lang)
	gs.set_difficulty(previous_difficulty)
	var result := _save_sheet()
	if result == OK:
		print("CAPTURE_P18_OK: %d Vulkan frames" % _frames.size())
	else:
		push_error("P18 contact sheet could not be saved: %s" % error_string(result))
	quit(0 if result == OK else 1)


func _real_case(npc: NpcProfile) -> Dictionary:
	return {"npc": npc, "is_real": true, "mimic_type": &"", "evidence_ok": true,
		"verification_stage": ShiftConfig.VerificationStage.PHONE}


func _snap(viewport: Viewport = null) -> void:
	for i: int in range(5):
		await RenderingServer.frame_post_draw
	var source: Viewport = viewport if viewport != null else root
	var shot := source.get_texture().get_image()
	shot.convert(Image.FORMAT_RGB8)
	shot.resize(TILE.x, TILE.y, Image.INTERPOLATE_BILINEAR)
	_frames.append(shot)


func _save_sheet() -> Error:
	const COLS: int = 4
	var rows := ceili(float(_frames.size()) / COLS)
	var pitch := TILE + Vector2i(GUTTER, GUTTER)
	var sheet := Image.create_empty(pitch.x * COLS + GUTTER, pitch.y * rows + GUTTER, false, Image.FORMAT_RGB8)
	sheet.fill(Color(0.06, 0.06, 0.07))
	for idx: int in range(_frames.size()):
		var row := floori(float(idx) / COLS)
		var pos := Vector2i((idx % COLS) * pitch.x + GUTTER, row * pitch.y + GUTTER)
		sheet.blit_rect(_frames[idx], Rect2i(Vector2i.ZERO, TILE), pos)
	return sheet.save_png(ProjectSettings.globalize_path(ARTIFACT))
