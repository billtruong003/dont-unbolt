extends SceneTree

const OUT := "res://qa_artifacts/raw_frames/p16"
var _frame: int = 0
var _error: bool = false


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT + "/clip"))
	var gs := root.get_node("GameState")
	var loc := root.get_node("Loc")
	var saved_lang: StringName = loc.lang
	var saved_endings: Array = gs.unlocked_endings.duplicate()
	var telemetry := gs.get_node_or_null("PlaytestTelemetry")
	if telemetry != null:
		telemetry.output_path = "user://qa_capture_p16_telemetry.json"
	root.get_node("ShaderDirector").fast_test_mode = true
	gs.set_process(false)
	gs.start_shift(&"standard", 16005)
	gs.play_cold_open = false
	loc.set_lang(&"vi")
	var scene := (load("res://scenes/apartment_shift.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	for index: int in range(12):
		await process_frame
	var world := scene.get_node("SubViewportContainer/SubViewport")
	var player := world.get_node("Player") as PlayerController
	var door := world.get_node("SafeRoom/IronDoor") as DoorController
	var hud := scene.get_node("FxOverlay/HUD") as HudController
	var ending := scene.get_node("FxOverlay/EndingScreen") as EndingScreen
	var atmosphere := world.get_node("HourlyAtmosphere") as HourlyAtmosphere
	var ftue := scene.get_node("Systems/FtuePhone") as FtuePhone
	ftue.finish_ftue()
	for path: String in ["Systems/EventDirector", "Systems/DefenseManager"]:
		scene.get_node(path).set_process(false)
	player.set_physics_process(false)
	player.hands.hide()
	hud.hide()
	var hallway := world.get_node("Hallway/HallwayLighting") as HallwayLighting
	hallway.set_process(false)
	hallway._set_lights_off(false)
	var camera := player.camera_rig
	_pose(camera, Vector3(0.05, 1.52, -3.02), Vector3(-0.08, 1.25, -9.4), 67.0)
	for hour: int in [0, 3, 5]:
		gs.in_game_hours = float(hour)
		atmosphere.apply_hour(float(hour))
		await _shot("0%d_hour_%d" % [hour + 1, hour], 12)
	gs.in_game_hours = 3.0
	atmosphere.apply_hour(3.0)
	_pose(camera, Vector3(0.14, 1.52, -2.95), Vector3(-0.12, 1.05, -8.90), 66.0)
	player.pickup_flashlight()
	player.set_flashlight(true)
	player._update_flashlight_output(0.12, 0.2)
	await _shot("07_flashlight", 14)
	player.set_flashlight(false)
	_pose(camera, player.seat_anchor.global_position, Vector3(0.37, 1.13, -1.66), 68.0)
	await _shot("08_booth", 14)
	var npc: NpcProfile = NpcCatalog.get_all_npcs()[2]
	door.present_case({"npc": npc, "is_real": true, "verification_stage": ShiftConfig.VerificationStage.SUBTLE})
	player.set_mode(&"PEEPHOLE")
	camera.global_transform = player.peephole_anchor.global_transform
	camera.camera.position = Vector3.ZERO
	camera.camera.rotation = Vector3.ZERO
	camera.camera.fov = 62.0
	await _shot("09_resident", 12)
	door.clear_unattended_case(false)
	player.set_mode(&"WALKING")
	_pose(camera, Vector3(0.38, 1.36, -3.5), Vector3(-0.12, 1.35, -8.7), 55.0)
	await _still("cover_art")
	_pose(camera, Vector3(0.07, 1.42, -2.95), Vector3(0.67, 1.28, -9.1), 75.0)
	await _still("banner_art")
	gs.end_shift(&"dawn_6am")
	ending.show_ending(&"dawn_6am", ending._ending_stats)
	ending.set_page(3, true)
	await _shot("10_report_vi", 12)
	loc.set_lang(&"en")
	await _shot("11_report_en", 12)
	scene.queue_free()
	await process_frame
	await process_frame
	for lang: StringName in [&"vi", &"en"]:
		loc.set_lang(lang)
		var menu := (load("res://scenes/main_menu.tscn") as PackedScene).instantiate() as MainMenu
		root.add_child(menu)
		await _shot("12_menu_%s" % lang, 14)
		menu.queue_free()
		await process_frame
	gs.unlocked_endings.assign(saved_endings)
	loc.set_lang(saved_lang)
	gs.save_settings()
	if not _error:
		print("CAPTURE_P16_OK: %d Vulkan frames" % _frame)
	quit(1 if _error else 0)


func _pose(rig: CameraRig, position: Vector3, target: Vector3, fov: float) -> void:
	rig.global_position = position
	rig.look_at(target, Vector3.UP)
	rig.camera.position = Vector3.ZERO
	rig.camera.rotation = Vector3.ZERO
	rig.camera.fov = fov


func _still(label: String) -> void:
	for index: int in range(5):
		await RenderingServer.frame_post_draw
	_save(root.get_texture().get_image(), "%s/%s.png" % [OUT, label])


func _shot(label: String, frames: int) -> void:
	for index: int in range(frames):
		await RenderingServer.frame_post_draw
		var screen := root.get_texture().get_image()
		if index == frames - 1:
			_save(screen, "%s/%s.png" % [OUT, label])
		_save(screen, "%s/clip/frame_%04d.png" % [OUT, _frame])
		_frame += 1


func _save(screen: Image, path: String) -> void:
	_error = screen == null or screen.save_png(ProjectSettings.globalize_path(path)) != OK or _error
