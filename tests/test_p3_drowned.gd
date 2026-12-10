extends SceneTree

func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var gs := root.get_node("GameState")
	var eb := root.get_node("EventBus")

	var mirror := (load("res://scenes/prefabs/convex_mirror.tscn") as PackedScene).instantiate()
	var drowned := (load("res://scenes/prefabs/drowned_entity.tscn") as PackedScene).instantiate() as DrownedStalker
	root.add_child(mirror)
	root.add_child(drowned)
	await process_frame

	# 1. Verify MirrorCam cull_mask == 3 (Layer 1 + Layer 2 MirrorOnly)
	var mcam := mirror.get_node("MirrorViewport/MirrorCam") as Camera3D
	t.assert_eq(mcam.cull_mask, 3, "MirrorCam cull_mask includes Layer 1 and Layer 2")

	# 2. Verify DrownedEntity meshes are ONLY on Layer 2
	var found_mesh := [false]
	var stack: Array[Node] = [drowned]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is MeshInstance3D:
			found_mesh[0] = true
			t.assert_eq((cur as MeshInstance3D).layers, 2, "Drowned mesh is on MirrorOnly Layer 2")
		for c in cur.get_children():
			stack.append(c)
	t.assert_true(found_mesh[0], "DrownedEntity has MeshInstance3D")

	# 3. Verify step progression on tube_light_blinked and swipe at step 0
	gs.start_shift(&"standard", 55)
	var w0: float = gs.wakefulness
	var swiped := [false]
	eb.jumpscare_requested.connect(func(eid: StringName, fatal: bool) -> void:
		if eid == &"drowned" and not fatal:
			swiped[0] = true
	)
	drowned.set_in_hallway(true)
	t.assert_eq(drowned.step_pos, 4, "Starts at step 4")
	for _i in range(4):
		eb.tube_light_blinked.emit(true)
	t.assert_true(swiped[0], "Drowned swiped at step 0")
	t.assert_true(gs.wakefulness <= w0 - 35.0, "Swipe penalized -35 wakefulness")

	# 4. Verify flashlight 1.0s stun
	var stunned := [false]
	eb.drowned_stunned.connect(func() -> void: stunned[0] = true)
	drowned.stun_timer = 0.0
	drowned.activate_at_far_end()
	drowned.accumulate_flashlight(1.05, true)
	t.assert_true(stunned[0] and not drowned.active, "Flashlight 1s stunned The Drowned")
	t.assert_eq(drowned.stun_timer, 15.0, "Stun duration is 15s")

	drowned.queue_free()
	mirror.queue_free()
	await process_frame
	quit(t.finish("test_p3_drowned"))
