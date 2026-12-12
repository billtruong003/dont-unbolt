extends SceneTree

const GameStateScript = preload("res://autoload/GameState.gd")
const EventBusScript = preload("res://autoload/EventBus.gd")


func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var gs := root.get_node("GameState") as GameStateScript
	var eb := root.get_node("EventBus") as EventBusScript
	var radar := RadarController.new()
	var door := DoorController.new()
	root.add_child(radar)
	root.add_child(door)
	radar.set_process(false)
	door.set_process(false)
	gs.start_shift(&"standard", 14002)
	var residents: Array[NpcProfile] = NpcCatalog.get_all_npcs()
	var observed: Array[StringName] = []
	for channel: int in range(1, 5):
		var npc: NpcProfile = residents[3] if channel <= 2 else (residents[1] if channel == 3 else residents[0])
		var data := {"npc": npc, "is_real": true, "verification_stage": ShiftConfig.VerificationStage.CRT}
		var fake: Dictionary = data.duplicate()
		fake.merge({"is_real": false, "mimic_type": &"ch2_phantom" if channel == 2 else &"wrong_evidence", "fast_knock": true}, true)
		t.assert_eq(door.get_visitor_appearance(data), door.get_visitor_appearance(fake), "Peephole visuals match on channel %d" % channel)
		door.present_case(data)
		radar.set_channel(channel)
		radar.set_frequency(float(radar.target_freqs[channel]))
		eb.player_mode_changed.emit(&"CRT_FOCUS")
		radar.step(RadarController.CLUE_DWELL_SEC)
		var clue: StringName = radar.inspect_channel_clue()
		t.assert_true(not clue.is_empty() and not observed.has(clue), "Channel %d has its own clue" % channel)
		observed.append(clue)
		t.assert_true(bool(data.get("tv_checked", false)), "Holding a clear feed marks the corresponding visitor as checked")
		door.present_case(fake)
		t.assert_true(radar.inspect_channel_clue() != clue, "The impostor leaves a different clue in the feed")
		radar.set_frequency(0.0)
		t.assert_eq(radar.inspect_channel_clue(), &"", "An untuned feed cannot verify the claim")
	gs.shift_active = false
	door.free()
	radar.free()
	quit(t.finish("test_p14_tv_clues"))
