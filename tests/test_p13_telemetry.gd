extends SceneTree

const TelemetryScript = preload("res://scripts/playtest_telemetry.gd")
const GameStateScript = preload("res://autoload/GameState.gd")
const EventBusScript = preload("res://autoload/EventBus.gd")


func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var gs := root.get_node("GameState") as GameStateScript
	var eb := root.get_node("EventBus") as EventBusScript
	var telemetry := TelemetryScript.new()
	telemetry.output_path = "user://test_p13_telemetry_%d.json" % OS.get_process_id()
	root.add_child(telemetry)
	telemetry.bind(gs, eb)
	gs.set_process(false)
	gs.start_shift(&"standard", 13008)
	gs.advance_time(12.25)
	eb.player_mode_changed.emit(&"WALKING")
	gs.advance_time(4.75)
	eb.player_mode_changed.emit(&"CRT_FOCUS")
	gs.advance_time(1.0)
	eb.player_mode_changed.emit(&"WALKING")
	eb.door_decision_made.emit(false, false, &"anh_hau")
	gs.end_shift(&"madman")
	eb.door_decision_made.emit(false, true, &"chi_lan")
	await process_frame
	gs.start_shift(&"standard", 13009)
	gs.end_shift(&"dawn_6am")
	await process_frame
	var file: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(telemetry.output_path))
	var runs: Array = file.get("shifts", [])
	t.assert_eq(runs.size(), 2, "Telemetry appends one run per completed shift")
	if runs.size() == 2:
		var first: Dictionary = runs[0]
		t.assert_eq(first.get("first_stand_sec"), 12.25, "Only the first stand is measured")
		t.assert_eq(first.get("first_crt_sec"), 17.0, "First CRT use is measured")
		t.assert_eq(first.get("decisions"), 2.0, "Final decision is included")
		t.assert_true(first.get("rejected_all") and first.get("rejected_ratio") == 1.0, "Reject-all tactic is counted")
		t.assert_eq(first.get("loss_cause"), "madman", "Failure cause is recorded")
		t.assert_eq(runs[1].get("first_stand_sec"), null, "Unused interactions are recorded as missing")
		t.assert_eq(runs[1].get("loss_cause"), null, "Dawn is a successful shift")
	DirAccess.remove_absolute(telemetry.output_path)
	telemetry.queue_free()
	await process_frame
	quit(t.finish("test_p13_telemetry"))
