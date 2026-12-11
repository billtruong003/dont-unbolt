extends SceneTree

const OUT := "res://qa_artifacts/raw_frames/p13"
const CLIP := OUT + "/clip"

var _frame: int = 0
var _write_errors: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CLIP))
	var gs := root.get_node("GameState")
	var loc := root.get_node("Loc")
	var bus := root.get_node("EventBus")
	var language_before: StringName = loc.lang
	var endings_before: Array = gs.unlocked_endings.duplicate()
	var telemetry := gs.get_node_or_null("PlaytestTelemetry")
	if telemetry != null:
		telemetry.output_path = "user://qa_capture_p13_telemetry.json"
	root.get_node("ShaderDirector").fast_test_mode = true
	gs.start_shift(&"standard", 13009)
	gs.play_cold_open = false
	loc.set_lang(&"vi")
	var scene := (load("res://scenes/apartment_shift.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	for i: int in range(12):
		await process_frame
	var world := scene.get_node("SubViewportContainer/SubViewport")
	var player := world.get_node("Player") as PlayerController
	var panel := world.get_node("SafeRoom/StatusLedPanel") as StatusLedPanel
	var desk := world.get_node("SafeRoom/SecurityDesk") as Node3D
	var defense := scene.get_node("Systems/DefenseManager") as DefenseManager
	var ending := scene.get_node("FxOverlay/EndingScreen") as EndingScreen
	var hud := scene.get_node("FxOverlay/HUD") as HudController
	var ftue := scene.get_node("Systems/FtuePhone") as FtuePhone
	ftue.finish_ftue()
	hud.visible = false
	player.set_physics_process(false)
	player.hands.hide()
	var camera: Camera3D = player.camera_rig.camera
	var rig: CameraRig = player.camera_rig
	camera.position = Vector3.ZERO
	camera.rotation = Vector3.ZERO
	rig.global_position = player.seat_anchor.global_position
	await _shot("01_booth_from_seat", rig, Vector3(0.10, 1.24, -1.35), panel.global_position, 18)
	defense.trip_dp(&"dp1")
	defense.dp2_prewarn_emitted = true
	bus.dp2_prewarning.emit(5.0)
	rig.global_position = panel.global_position + Vector3(-0.16, 0.14, 0.90)
	await _shot("02_panel_vi", rig, panel.global_position + Vector3(-0.09, 0.04, 0.0), panel.global_position, 18)
	loc.set_lang(&"en")
	await _shot("03_panel_en", rig, panel.global_position, panel.global_position + Vector3(0.07, -0.03, 0.0), 18)
	defense.repair_dp(&"dp1")
	var reserve := desk.get_node("IncenseReserve") as Node3D
	rig.global_position = reserve.global_position + Vector3(0.14, 0.42, 0.33)
	gs.receive_incense_bundle()
	await _shot("04_incense_reserve", rig, reserve.global_position + Vector3(-0.10, 0.0, 0.04), reserve.global_position + Vector3(0.0, 0.0, 0.03), 22)
	loc.set_lang(&"vi")
	gs.unlocked_endings.erase(&"1A")
	bus.door_decision_made.emit(true, true, &"anh_hau")
	bus.door_decision_made.emit(false, true, &"chi_lan")
	bus.door_decision_made.emit(false, false, &"di_nam")
	gs.missed_residents = 1
	gs.end_shift(&"dawn_6am")
	await process_frame
	ending.set_page(3, true)
	await _shot("05_report_vi", null, Vector3.ZERO, Vector3.ZERO, 27)
	loc.set_lang(&"en")
	ending.show_ending(ending.last_ending_id, ending._ending_stats)
	ending.set_page(3, true)
	await _shot("06_report_en", null, Vector3.ZERO, Vector3.ZERO, 27)
	scene.queue_free()
	await process_frame
	await process_frame
	gs.unlocked_endings.assign(endings_before)
	loc.set_lang(language_before)
	gs.save_settings()
	if _write_errors == 0:
		print("CAPTURE_P13_OK: %d Vulkan frames" % _frame)
	quit(0 if _write_errors == 0 else 1)


func _shot(label: String, rig: CameraRig, from: Vector3, to: Vector3, frames: int) -> void:
	for index: int in range(frames):
		if rig != null:
			rig.look_at(from.lerp(to, smoothstep(0.0, 1.0, float(index) / (frames - 1))))
		await RenderingServer.frame_post_draw
		var shot := root.get_texture().get_image()
		if index == frames - 1:
			_save(shot, "%s/%s.png" % [OUT, label])
		_save(shot, "%s/frame_%04d.png" % [CLIP, _frame])
		_frame += 1


func _save(shot: Image, path: String) -> void:
	if shot == null or shot.save_png(ProjectSettings.globalize_path(path)) != OK:
		_write_errors += 1
