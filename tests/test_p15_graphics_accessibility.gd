extends SceneTree


func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var gs := root.get_node("GameState")
	var saved_fov: float = gs.user_fov
	var saved_psx: float = gs.user_psx_intensity
	var saved_flash: bool = gs.user_reduce_flashing
	var saved_cap: int = gs.user_frame_cap
	gs.user_fov = 95.0
	gs.user_psx_intensity = 0.35
	gs.user_frame_cap = 60
	gs.user_reduce_flashing = true
	gs.apply_video_settings(false)
	t.assert_eq(gs.get_gameplay_fov(72.0), 95.0, "Standard playback honors the selected FOV")
	t.assert_eq(gs.get_gameplay_fov(54.0), 77.0, "CRT framing keeps its relative zoom")
	t.assert_eq(Engine.max_fps, 60, "The selected frame limit is applied")
	gs.user_fov = 200.0
	gs.user_psx_intensity = -1.0
	gs.apply_video_settings(false)
	t.assert_eq(gs.user_fov, 100.0, "FOV remains in its supported range")
	t.assert_eq(gs.user_psx_intensity, 0.0, "Display intensity is clamped")
	var player := PlayerController.new()
	root.add_child(player)
	player.set_physics_process(false)
	player.set_flashlight(true)
	player._update_flashlight_output(0.01, 1.0)
	t.assert_true(player._is_flashlight_shining(), "Reduced flashing replaces hard beam interruptions with a dimmer beam")
	player.queue_free()
	gs.user_fov = saved_fov
	gs.user_psx_intensity = saved_psx
	gs.user_reduce_flashing = saved_flash
	gs.user_frame_cap = saved_cap
	gs.apply_video_settings(false)
	await process_frame
	quit(t.finish("test_p15_graphics_accessibility"))
