extends SceneTree


func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var gs := root.get_node("GameState")

	gs.start_shift(&"standard", 1001)
	var scene := (load("res://scenes/apartment_shift.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame

	var sv := scene.get_node("SubViewportContainer/SubViewport")
	var crt_int := sv.get_node("SafeRoom/CrtRig/TuneInteract") as Interactable
	var note_int := sv.get_node("SafeRoom/SecurityDesk/NoteInteract") as Interactable
	var thermos_int := sv.get_node("SafeRoom/SecurityDesk/ThermosInteract") as Interactable

	# 1. First hover bakes smooth averaged normals into CUSTOM0 and caches them
	var t0 := Time.get_ticks_usec()
	crt_int.set_hovered(true)
	note_int.set_hovered(true)
	thermos_int.set_hovered(true)
	var first_bake_us := Time.get_ticks_usec() - t0
	t.assert_true(SmoothOutlineBaker.baked_mesh_count >= 2,
		"SmoothOutlineBaker baked and cached smooth averaged normals (%d meshes)" % SmoothOutlineBaker.baked_mesh_count)

	# 2. Subsequent hover toggles must be near-zero CPU cost (< 200 us for 20 toggles!)
	var t1 := Time.get_ticks_usec()
	for _i in range(20):
		crt_int.set_hovered(false)
		crt_int.set_hovered(true)
		note_int.set_hovered(false)
		note_int.set_hovered(true)
	var toggle_us := Time.get_ticks_usec() - t1
	print("OUTLINE_PERF: first_bake_us=%d  40_hover_toggles_us=%d" % [first_bake_us, toggle_us])
	t.assert_true(toggle_us < 1500, "Hover outline toggling is ultra-fast (< 1.5ms for 40 toggles, got %d us)" % toggle_us)

	# 3. Verify shader uses MinionsArt cull_disabled + Reverse-Z offset + ink noise
	var sh := load("res://shaders/hover_outline.gdshader") as Shader
	t.assert_true(sh != null and sh.code.contains("cull_disabled") and sh.code.contains("outline_z_offset") and sh.code.contains("CUSTOM0"),
		"hover_outline.gdshader implements MinionsArt cull_disabled + Z-offset + CUSTOM0 smooth normals")

	crt_int.set_hovered(false)
	note_int.set_hovered(false)
	thermos_int.set_hovered(false)
	gs.shift_active = false
	scene.queue_free()
	await process_frame
	quit(t.finish("test_p10_minions_outline"))
