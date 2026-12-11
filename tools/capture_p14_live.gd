extends SceneTree

const OUT := "res://qa_artifacts/raw_frames/p14"
const RESIDENT_INDEX: Array[int] = [3, 3, 1, 0]

var _frame: int = 0
var _failed: bool = false


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT + "/clip"))
	var gs := root.get_node("GameState")
	var loc := root.get_node("Loc")
	var previous_lang: StringName = loc.lang
	var previous_difficulty: StringName = gs.difficulty
	root.get_node("ShaderDirector").fast_test_mode = true
	gs.set_difficulty(&"normal")
	gs.start_shift(&"standard", 14008)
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
	var phone := world.get_node("SafeRoom/SecurityDesk/PhoneInteract") as Interactable
	var ftue := scene.get_node("Systems/FtuePhone") as FtuePhone
	var hud := scene.get_node("FxOverlay/HUD") as HudController
	var residents: Array[NpcProfile] = NpcCatalog.get_all_npcs()
	ftue.finish_ftue()
	gs.in_game_hours = 2.35
	for path: String in ["Systems/EventDirector", "Systems/DefenseManager"]:
		scene.get_node(path).set_process(false)
	door.set_process(false)
	for lang: StringName in [&"vi", &"en"]:
		loc.set_lang(lang)
		player.set_mode(&"CRT_FOCUS")
		player.camera_rig.snap_to_target()
		for i: int in range(4):
			var npc: NpcProfile = residents[RESIDENT_INDEX[i]]
			var is_real: bool = i % 2 == 0
			var data := _claim(npc, is_real)
			door.present_case(data)
			radar.set_channel(i + 1)
			radar.set_frequency(float(radar.target_freqs[i + 1]))
			radar.step(RadarController.CLUE_DWELL_SEC)
			hud.voice_box.visible = false
			await _record("%s_%d_cctv" % [lang, i + 1], 10)
		var caller: NpcProfile = residents[0]
		door.present_case(_claim(caller, lang == &"vi"))
		player.set_mode(&"PEEPHOLE")
		player.camera_rig.snap_to_target()
		hud.voice_box.visible = false
		await _record("%s_5_visitor" % lang, 14)
		player.set_mode(&"SEATED")
		player.camera_rig.snap_to_target()
		phone.on_interact_start(player)
		ftue._verify._process(VerifyPhone.CONNECT_SEC)
		hud.voice_box.advance_or_skip()
		await _record("%s_6_phone" % lang, 18)
	gs.shift_active = false
	scene.queue_free()
	await process_frame
	await process_frame
	loc.set_lang(previous_lang)
	gs.set_difficulty(previous_difficulty)
	if not _failed:
		print("CAPTURE_P14_OK: %d Vulkan frames" % _frame)
	quit(1 if _failed else 0)


func _claim(npc: NpcProfile, verified: bool) -> Dictionary:
	return {"npc": npc, "is_real": verified, "evidence_ok": verified,
		"doppelganger": not verified, "verification_stage": ShiftConfig.VerificationStage.PHONE}


func _record(label: String, frames: int) -> void:
	for index: int in range(frames):
		await RenderingServer.frame_post_draw
		var screen := root.get_texture().get_image()
		if index == frames - 1:
			_failed = screen.save_png(ProjectSettings.globalize_path("%s/%s.png" % [OUT, label])) != OK or _failed
		_failed = screen.save_png(ProjectSettings.globalize_path("%s/clip/frame_%04d.png" % [OUT, _frame])) != OK or _failed
		_frame += 1
