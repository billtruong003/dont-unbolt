extends SceneTree

func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()

	var scene := (load("res://scenes/apartment_shift.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame

	var player := scene.get_node("SubViewportContainer/SubViewport/Player") as PlayerController
	var sd := root.get_node("ShaderDirector")

	t.assert_eq(player.mode, &"SEATED", "Starts SEATED in apartment_shift")
	player.set_mode(&"WALKING")
	t.assert_eq(player.mode, &"WALKING", "Switched to WALKING")
	player.set_mode(&"PEEPHOLE")
	t.assert_eq(player.mode, &"PEEPHOLE", "Switched to PEEPHOLE")
	player.set_mode(&"SEATED")
	t.assert_eq(player.mode, &"SEATED", "Returned to SEATED")

	for preset in range(4):
		sd.apply_resolution_preset(preset)
		t.assert_eq(sd.resolution_preset, preset, "Resolution preset %d applied" % preset)
	sd.apply_resolution_preset(2)

	scene.queue_free()
	await process_frame
	quit(t.finish("test_p1_integration"))
