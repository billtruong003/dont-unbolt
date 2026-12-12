extends SceneTree


func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var residents: Array[NpcProfile] = NpcCatalog.get_all_npcs()
	var hau: NpcProfile = null
	for r: NpcProfile in residents:
		if r.npc_id == &"anh_hau":
			hau = r
	t.assert_true(hau != null and hau.cam_channel == 1, "Resident anh_hau is bound to CH-1")

	var real := {"npc": hau, "is_real": true}
	t.assert_eq(NpcCatalog.get_cctv_clue(1, real), &"CCTV_1_CLEAR", "Real resident: own feed is clear")
	t.assert_eq(NpcCatalog.get_cctv_clue(2, real), &"CCTV_2_CLEAR", "Real resident: hallway is clear")
	t.assert_eq(NpcCatalog.get_cctv_clue(3, real), &"", "Unrelated channel gives no clue")

	var phantom := {"npc": hau, "is_real": false, "mimic_type": &"ch2_phantom"}
	t.assert_eq(NpcCatalog.get_cctv_clue(2, phantom), &"CCTV_2_ODD", "Shadowless mimic shows only on the hallway feed")
	t.assert_eq(NpcCatalog.get_cctv_clue(1, phantom), &"CCTV_1_CLEAR", "Shadowless mimic leaves the garage feed clean")

	var wrong := {"npc": hau, "is_real": false, "mimic_type": &"wrong_evidence"}
	t.assert_eq(NpcCatalog.get_cctv_clue(1, wrong), &"CCTV_1_ODD", "False-evidence mimic shows on its claimed feed")
	t.assert_eq(NpcCatalog.get_cctv_clue(2, wrong), &"CCTV_2_CLEAR", "False-evidence mimic leaves the hallway clean")

	for silent: StringName in [&"doppelganger", &"rule_violation", &""]:
		var quiet := {"npc": hau, "is_real": false, "mimic_type": silent}
		t.assert_eq(NpcCatalog.get_cctv_clue(1, quiet), &"CCTV_1_CLEAR", "Mimic type '%s' is invisible on its own feed" % silent)
		t.assert_eq(NpcCatalog.get_cctv_clue(2, quiet), &"CCTV_2_CLEAR", "Mimic type '%s' is invisible on the hallway feed" % silent)
	quit(t.finish("test_p17_cctv_clues"))
