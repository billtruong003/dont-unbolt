extends SceneTree

const OUT := "res://qa_artifacts/raw_frames/p17"
const RESIDENT_INDEX: Array[int] = [3, 3, 1, 0]

var _frame: int = 0
var _failed: bool = false


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var gs := root.get_node("GameState")
	var loc := root.get_node("Loc")
	var previous_lang: StringName = loc.lang
	var previous_difficulty: StringName = gs.difficulty
	root.get_node("ShaderDirector").fast_test_mode = true
	gs.set_difficulty(&"normal")
	gs.start_shift(&"standard", 17008)
	gs.play_cold_open = false
	gs.set_process(false)
	var scene := (load("res://scenes/apartment_shift.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	for idx: int in range(10):
		await process_frame
	var world := scene.get_node("SubViewportContainer/SubViewport")
	var player := world.get_node("Player") as PlayerController
	var radar := world.get_node("SafeRoom/CrtRig/RadarController") as RadarController
	var door := world.get_node("SafeRoom/IronDoor") as DoorController
	var ftue := scene.get_node("Systems/FtuePhone") as FtuePhone
	var hud := scene.get_node("FxOverlay/HUD") as HudController
	var residents: Array[NpcProfile] = NpcCatalog.get_all_npcs()
	ftue.finish_ftue()
	gs.in_game_hours = 2.35
	for path: String in ["Systems/EventDirector", "Systems/DefenseManager"]:
		scene.get_node(path).set_process(false)
	door.set_process(false)

	loc.set_lang(&"vi")
	player.set_mode(&"CRT_FOCUS")
	player.camera_rig.snap_to_target()
	var cases: Array[Dictionary] = [
		{"real": false, "type": &"wrong_evidence", "label": "ch1_wrong_evidence"},
		{"real": false, "type": &"ch2_phantom", "label": "ch2_phantom"},
		{"real": true, "type": &"", "label": "ch3_real"},
		{"real": false, "type": &"doppelganger", "label": "ch4_doppelganger_clean"},
	]
	for i: int in range(4):
		var npc: NpcProfile = residents[RESIDENT_INDEX[i]]
		var spec: Dictionary = cases[i]
		door.present_case({"npc": npc, "is_real": spec["real"], "mimic_type": spec["type"], "evidence_ok": spec["real"],
			"verification_stage": ShiftConfig.VerificationStage.PHONE})
		radar.set_channel(i + 1)
		radar.set_frequency(float(radar.target_freqs[i + 1]))
		radar.step(RadarController.CLUE_DWELL_SEC)
		hud.voice_box.visible = false
		await _snap("%d_%s" % [i + 1, spec["label"]])

	loc.set_lang(&"en")
	player.set_mode(&"SEATED")
	player.camera_rig.snap_to_target()
	hud.voice_box.enqueue_voice("Mrs. Nam", "My incense went out, please open up.", VisualVoiceBox.P0_CRITICAL)
	var notes := scene.find_children("*", "NoteOverlay", true, false)
	if not notes.is_empty():
		(notes[0] as NoteOverlay).open_discipline_sheet(40.0)
		await _snap("5_logbook_complaint_testimony_en")
		(notes[0] as NoteOverlay).visible = false
	var endings := scene.find_children("*", "EndingScreen", true, false)
	if not endings.is_empty():
		var es := endings[0] as EndingScreen
		var base := {"complain": 5.0, "neg_coord_hits": 0, "muddy_log_found": true}
		var full: Dictionary = base.duplicate()
		full["has_basement_report"] = true
		es.show_ending(&"dawn_6am", full, true)
		await _snap("6_ending_1c_full_en")
		var partial: Dictionary = base.duplicate()
		partial["has_basement_report"] = false
		es.show_ending(&"dawn_6am", partial, true)
		await _snap("7_ending_1c_partial_en")
		es.visible = false
	gs.shift_active = false
	scene.queue_free()
	await process_frame
	await process_frame

	loc.set_lang(&"vi")
	gs.set_difficulty(&"hard")
	var menu := (load("res://scenes/main_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	for idx: int in range(6):
		await process_frame
	await _snap("8_menu_hard_description_vi")
	menu.queue_free()
	await process_frame
	loc.set_lang(previous_lang)
	gs.set_difficulty(previous_difficulty)
	if not _failed:
		print("CAPTURE_P17_OK: %d Vulkan frames" % _frame)
	quit(1 if _failed else 0)


func _snap(label: String) -> void:
	for i: int in range(6):
		await RenderingServer.frame_post_draw
	var screen := root.get_texture().get_image()
	screen.resize(560, 315, Image.INTERPOLATE_BILINEAR)
	_failed = screen.save_png(ProjectSettings.globalize_path("%s/%s.png" % [OUT, label])) != OK or _failed
	_frame += 1
