extends SceneTree

var _failed: int = 0
var _passed: int = 0


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("ASSERT FAILED: " + msg)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	# 1. Refined hover_outline.gdshader parameters (subtle 1.65px warm amber)
	var out_sh := load("res://shaders/hover_outline.gdshader") as Shader
	_assert(out_sh != null, "hover_outline.gdshader compiles")
	_assert(out_sh.code.contains("1.65") and out_sh.code.contains("0.92, 0.76, 0.44"), "Refined 1.65px warm amber outline defaults")

	# 2. Upgraded psx_post.gdshader has Warm Halation & Micro-Scanlines
	var post_sh := load("res://shaders/psx_post.gdshader") as Shader
	_assert(post_sh != null, "psx_post.gdshader compiles")
	_assert(post_sh.code.contains("halation_strength") and post_sh.code.contains("scanline_strength"), "PSX Post Shader upgraded with Warm Halation & Micro-Scanlines")

	# 3. EvidenceShelf3D only highlights shelf_model frame (not 12 inner items!)
	var gs := root.get_node("GameState")
	gs.collected_evidence.clear()
	for eid: StringName in [&"EV_01", &"EV_02", &"EV_09"]:
		gs.collected_evidence.append(eid)
	var shelf := EvidenceShelf3D.new()
	root.add_child(shelf)
	await process_frame
	_assert(not shelf.interactable.highlight_target.is_empty(), "ShelfInteract targets only shelf frame")
	shelf.interactable.set_hovered(true)
	_assert(shelf.interactable._visual_meshes.size() == 1, "Shelf highlights ONLY wooden shelf mesh (1), got: %d" % shelf.interactable._visual_meshes.size())
	shelf.interactable.set_hovered(false)

	shelf.queue_free()
	if _failed == 0:
		print("PASS: test_p12_outline_shader (%d assertions)" % _passed)
		quit(0)
	else:
		print("FAIL: test_p12_outline_shader (%d failed, %d passed)" % [_failed, _passed])
		quit(1)
