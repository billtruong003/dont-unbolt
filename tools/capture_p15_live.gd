extends SceneTree

const OUT := "res://qa_artifacts/raw_frames/p15"
var _frame: int = 0
var _error: bool = false


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT + "/clip"))
	var loc := root.get_node("Loc")
	var gs := root.get_node("GameState")
	var devices := root.get_node("InputDeviceManager")
	var start_lang: StringName = loc.lang
	var saved_captions: bool = gs.user_sfx_captions
	var saved_prompts: bool = gs.user_show_prompts
	gs.user_sfx_captions = true
	gs.user_show_prompts = true
	for lang: StringName in [&"vi", &"en"]:
		loc.set_lang(lang)
		var menu := (load("res://scenes/main_menu.tscn") as PackedScene).instantiate() as MainMenu
		root.add_child(menu)
		menu.open_settings(true)
		await _capture_menu_option(menu, "ControlsOptions", "ControlsSettings", "%s_1_controls" % lang)
		await _capture_menu_option(menu, "VideoOptions", "VideoSettings", "%s_2_video" % lang)
		await _capture_menu_option(menu, "AccessibilityOptions", "AccessibilitySettings", "%s_3_accessibility" % lang)
		menu.queue_free()
		await process_frame
	gs.start_shift(&"standard", 15008)
	gs.play_cold_open = false
	var scene := (load("res://scenes/apartment_shift.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	for idx: int in range(8):
		await process_frame
	var player := scene.get_node("SubViewportContainer/SubViewport/Player") as PlayerController
	var hud := scene.get_node("FxOverlay/HUD") as HudController
	var ftue := scene.get_node("Systems/FtuePhone") as FtuePhone
	ftue.finish_ftue()
	player.set_physics_process(false)
	player.camera_rig.rotate_y(deg_to_rad(-31.0))
	hud._on_mode_changed(&"WALKING")
	hud.voice_box.visible = false
	for lang: StringName in [&"vi", &"en"]:
		loc.set_lang(lang)
		devices._set_device(false, -1)
		hud.set_interact_prompt("PROMPT_FLASHLIGHT", 0.0)
		await _shot("%s_4_keyboard" % lang, 12)
		devices._set_device(true, 0)
		await _shot("%s_5_gamepad" % lang, 12)
		hud.set_interact_prompt("", 0.0)
		root.get_node("AudioSynth").play_sfx(&"door_knock")
		await _shot("%s_6_captions" % lang, 12)
	gs.user_sfx_captions = saved_captions
	gs.user_show_prompts = saved_prompts
	loc.set_lang(start_lang)
	devices._set_device(false, -1)
	gs.shift_active = false
	scene.queue_free()
	await process_frame
	gs.save_settings()
	if not _error:
		print("CAPTURE_P15_OK: %d Vulkan frames" % _frame)
	quit(1 if _error else 0)


func _capture_menu_option(menu: MainMenu, option_name: String, dialog_name: String, label: String) -> void:
	var option := menu.find_child(option_name, true, false) as Button
	if option == null:
		_error = true
		return
	option.pressed.emit()
	var window := option.get_node_or_null(NodePath(dialog_name)) as Window
	if window == null:
		_error = true
		return
	await _shot(label, 12)
	window.queue_free()
	await process_frame


func _shot(label: String, frames: int) -> void:
	for index: int in range(frames):
		await RenderingServer.frame_post_draw
		var screen := root.get_texture().get_image()
		if index == frames - 1:
			_error = screen.save_png(ProjectSettings.globalize_path("%s/%s.png" % [OUT, label])) != OK or _error
		_error = screen.save_png(ProjectSettings.globalize_path("%s/clip/frame_%04d.png" % [OUT, _frame])) != OK or _error
		_frame += 1
