extends SceneTree


func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var gs := root.get_node("GameState")

	gs.start_shift(&"standard", 906)
	var scene := (load("res://scenes/apartment_shift.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame

	var sv := scene.get_node("SubViewportContainer/SubViewport")
	var note_int := sv.get_node("SafeRoom/SecurityDesk/NoteInteract") as Interactable
	var note_prop := sv.get_node("SafeRoom/SecurityDesk/NotePaper") as Node3D
	var thermos_int := sv.get_node("SafeRoom/SecurityDesk/ThermosInteract") as Interactable
	var kettle_prop := sv.get_node("SafeRoom/SecurityDesk/Kettle") as Node3D
	var dp1_int := sv.get_node("GarageDP1/DefenseBreaker/Interact") as Interactable
	var dp1_prop := sv.get_node("GarageDP1/DefenseBreaker") as Node3D

	# 1. Hovering NoteInteract applies hover_outline ShaderMaterial to NotePaper meshes!
	note_int.set_hovered(true)
	t.assert_true(note_int.is_hovered and _has_outline_overlay(note_prop),
		"Hovering NoteInteract applies 3D hover outline overlay to NotePaper")
	note_int.set_hovered(false)
	t.assert_true(not note_int.is_hovered and not _has_outline_overlay(note_prop),
		"Unhovering NoteInteract cleanly removes 3D outline overlay")

	# 2. Hovering ThermosInteract outlines Kettle
	thermos_int.set_hovered(true)
	t.assert_true(_has_outline_overlay(kettle_prop), "Hovering ThermosInteract outlines Rang Dong Kettle")
	thermos_int.set_hovered(false)

	# 3. Hovering parent-owned prop (DefenseBreaker/Interact) outlines DefenseBreaker
	dp1_int.set_hovered(true)
	t.assert_true(_has_outline_overlay(dp1_prop), "Hovering DefenseBreaker/Interact outlines Garage Breaker")
	dp1_int.set_hovered(false)

	gs.shift_active = false
	scene.queue_free()
	await process_frame
	quit(t.finish("test_p9_hover_outline"))


func _has_outline_overlay(n: Node) -> bool:
	var stk: Array[Node] = [n]
	while not stk.is_empty():
		var cur: Node = stk.pop_back()
		if cur is MeshInstance3D and (cur as MeshInstance3D).material_overlay != null:
			return true
		for ch in cur.get_children():
			stk.append(ch)
	return false
