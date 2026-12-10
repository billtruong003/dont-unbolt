extends SceneTree

func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var gs := root.get_node("GameState")
	var eb := root.get_node("EventBus")

	var sd := SocialDeduction.new()
	var dm := DefenseManager.new()
	root.add_child(sd)
	root.add_child(dm)
	await process_frame

	var mimic_types: Dictionary = {}
	for s in range(1, 201):
		sd.init_night(&"full_moon" if s % 2 == 0 else &"standard", s * 3571)
		var hr: float = float(s % 6)
		var dp1: bool = (s % 5) != 0
		var dp2: bool = (s % 7) != 0
		var c := sd.generate_case(hr, dp1, dp2, not dp2)
		var npc := c["npc"] as NpcProfile
		if c["is_real"]:
			t.assert_true(not sd.is_npc_forbidden(npc.npc_id, hr, dp1, dp2), "Real case never violates rules (seed %d)" % s)
			t.assert_true(c["evidence_ok"] and not c["doppelganger"], "Real case has valid evidence")
		else:
			var has_clue: bool = (not c["evidence_ok"]) or c["doppelganger"] or c["rule_violated"] or c["fast_knock"]
			t.assert_true(has_clue, "Mimic case always has >=1 clue (seed %d)" % s)
			mimic_types[c["mimic_type"]] = true

	t.assert_true(mimic_types.has(&"wrong_evidence"), "wrong_evidence appeared")
	t.assert_true(mimic_types.has(&"doppelganger"), "doppelganger appeared")
	t.assert_true(mimic_types.has(&"rule_violation"), "rule_violation appeared")

	# Test all 4 buffs + ignore real + mimic jumpscare
	gs.start_shift(&"standard", 99)
	gs.wakefulness = 50.0
	gs.complain = 40.0
	dm.trip_dp(&"dp1")
	dm.trip_dp(&"dp2")
	for npc in sd.npcs:
		sd.resolve_decision({"npc": npc, "is_real": true}, true, dm)
	t.assert_true(dm.dp1_on and dm.dp2_on, "Hoang & Di Nam buffs repaired DP1 & DP2")
	t.assert_true(gs.complain <= 11.0, "Chi Lan & Anh Hau buffs reduced complain")
	t.assert_true(gs.wakefulness >= 94.0, "Chi Lan & Anh Hau buffs restored wakefulness")

	var c_before: float = gs.complain
	sd.resolve_decision({"npc": sd.npcs[0], "is_real": true}, false, dm)
	t.assert_true(gs.complain >= c_before + 34.0, "Ignoring real adds +34 complain")

	var mimic_js := [false]
	eb.jumpscare_requested.connect(func(eid: StringName, fatal: bool) -> void:
		if eid == &"mimic" and fatal:
			mimic_js[0] = true
	)
	sd.resolve_decision({"npc": sd.npcs[0], "is_real": false}, true, dm)
	t.assert_true(mimic_js[0], "Opening for Mimic triggers fatal mimic jumpscare")

	dm.queue_free()
	sd.queue_free()
	await process_frame
	quit(t.finish("test_p3_deduction"))
