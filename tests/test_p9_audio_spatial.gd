extends SceneTree


func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var gs := root.get_node("GameState")
	var audio := root.get_node("AudioSynth")

	# 1. Verify SubViewport has 3D Audio Listener ENABLED so 3D spatial sounds actually play!
	gs.start_shift(&"standard", 901)
	var scene := (load("res://scenes/apartment_shift.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	await process_frame
	var sv := scene.get_node("SubViewportContainer/SubViewport") as SubViewport
	t.assert_true(sv != null and sv.audio_listener_enable_3d,
		"Main SubViewport has audio_listener_enable_3d = true (3D spatial hallway sounds audible)")

	# 2. Verify Triple-Attenuation eliminated on buses and CLIP_DEFAULT_DB
	var amb_idx := AudioServer.get_bus_index(&"Ambient")
	var sfx_idx := AudioServer.get_bus_index(&"SFX")
	var hall_idx := AudioServer.get_bus_index(&"World3D_Hallway")
	t.assert_true(amb_idx >= 0 and AudioServer.get_bus_volume_db(amb_idx) >= -5.0,
		"Ambient bus rebalanced >= -5 dB (was -14 dB)")
	t.assert_true(sfx_idx >= 0 and AudioServer.get_bus_volume_db(sfx_idx) >= -3.0,
		"SFX bus rebalanced >= -3 dB (was -7 dB)")
	t.assert_true(hall_idx >= 0 and AudioServer.get_bus_volume_db(hall_idx) >= -2.5,
		"World3D_Hallway bus rebalanced >= -2.5 dB (was -5.5 dB)")
	t.assert_true(float(audio.CLIP_DEFAULT_DB[&"footstep"]) >= -6.0 and float(audio.CLIP_DEFAULT_DB[&"door_knock"]) >= -1.0,
		"CLIP_DEFAULT_DB gain rebalanced for pre-normalized real WAV assets")
	t.assert_true(audio.has_method("start_menu_ambient"), "AudioSynth provides start_menu_ambient() for MainMenu")

	gs.shift_active = false
	scene.queue_free()
	await process_frame
	quit(t.finish("test_p9_audio_spatial"))
