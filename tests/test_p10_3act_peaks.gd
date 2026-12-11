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
	gs.start_shift(&"standard", 105)

	var ed := EventDirector.new()
	root.add_child(ed)
	await process_frame

	# Act 1 Peak at 2:30 AM
	gs.in_game_hours = 2.52
	ed.step(0.05)
	_assert(ed.triggered_act_peaks.has(&"act1_230_surge"), "Act 1 Peak (2:30 AM power surge) fired")
	_assert(float(gs.fear) >= 5.5, "Act 1 Peak added Fear: %.1f" % float(gs.fear))

	# Act 2 Peak at 3:33 AM (CH-0 Basement B1 Broadcast)
	gs.in_game_hours = 3.55
	ed.step(0.05)
	_assert(ed.ch0_broadcast_fired and ed.triggered_act_peaks.has(&"act2_333_ch0"), "Act 2 Peak (3:33 AM CH-0) fired")

	# Act 3 Peak at 4:45 AM (Concrete Slab Tremor)
	gs.in_game_hours = 4.78
	ed.step(0.05)
	_assert(ed.triggered_act_peaks.has(&"act3_445_tremor"), "Act 3 Peak (4:45 AM tremor) fired")
	_assert(ed.triggered_act_peaks.size() == 3, "All 3 Midnight Escalation Peaks fired once each")

	ed.queue_free()
	if _failed == 0:
		print("PASS: test_p10_3act_peaks (%d assertions)" % _passed)
		quit(0)
	else:
		print("FAIL: test_p10_3act_peaks (%d failed, %d passed)" % [_failed, _passed])
		quit(1)
