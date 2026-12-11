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
	var gs := root.get_node_or_null("GameState")
	_assert(gs != null, "GameState available")
	gs.start_shift(&"standard", 103)

	# 1. All 12 catalog items have real GLB paths and instantiate cleanly
	for it in EvidenceCatalog.ITEMS:
		var eid: StringName = it["id"] as StringName
		var mpath: String = str(it.get("model_path", ""))
		_assert(ResourceLoader.exists(mpath), "GLB exists for %s: %s" % [String(eid), mpath])
	var sample_prop := EvidenceCatalog.instantiate_evidence_mesh(&"EV_01", 0.22)
	_assert(sample_prop != null and sample_prop.get_child_count() > 0, "EV_01 GLB instantiates cleanly")
	sample_prop.queue_free()

	# 2. EvidenceInspector3D opens, rotates 360, zooms, cycles, slows time to 0.20x
	var insp := EvidenceInspector3D.new()
	root.add_child(insp)
	await process_frame
	insp.open_evidence(&"EV_01", [&"EV_01", &"EV_09"])
	_assert(insp.is_open and insp.visible, "3D Inspector opens")
	_assert(is_equal_approx(float(gs.inspect_time_scale), 0.20), "3D Inspector sets 0.20x slow-mo")
	var yaw0 := insp.rot_yaw
	insp.rotate_by(80.0, -25.0)
	_assert(insp.rot_yaw > yaw0 + 0.5, "360-degree drag rotation works")
	var d0 := insp.cam_dist
	insp.zoom_by(-0.10)
	_assert(insp.cam_dist < d0, "Mouse scroll zoom works")
	insp.step_browse(1)
	_assert(insp.current_ev_id == &"EV_09", "Browse next switches to EV_09")
	insp.close_inspector()
	_assert(not insp.is_open and is_equal_approx(float(gs.inspect_time_scale), 1.0), "Close restores 1.0x time")

	# 3. EvidenceShelf3D mounts H16_EvidenceShelf_VN.glb and displays collected items
	gs.collected_evidence.clear()
	gs.collect_evidence(&"EV_01")
	gs.collect_evidence(&"EV_09")
	gs.collect_evidence(&"EV_12")
	var shelf := EvidenceShelf3D.new()
	shelf.bind_inspector(insp)
	root.add_child(shelf)
	await process_frame
	_assert(shelf.shelf_model != null, "H16_EvidenceShelf_VN.glb mounted")
	_assert(shelf.placed_count == 3, "Shelf displays 3 collected 3D evidence items, got: %d" % shelf.placed_count)
	_assert(shelf.interactable != null, "Shelf has Interactable collider")

	shelf.queue_free()
	insp.queue_free()
	if _failed == 0:
		print("PASS: test_p10_shelf_inspector (%d assertions)" % _passed)
		quit(0)
	else:
		print("FAIL: test_p10_shelf_inspector (%d failed, %d passed)" % [_failed, _passed])
		quit(1)
