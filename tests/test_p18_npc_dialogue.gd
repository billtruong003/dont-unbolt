extends SceneTree

const REQUIRED_VISIT_DETAILS := {
	&"di_nam": ["phòng 102", "nhang", "cầu thang"],
	&"hoang_gymer": ["bình nước xanh", "sân phơi", "lầu 3"],
	&"chi_lan": ["404", "đèn sân phơi", "lầu 3"],
	&"anh_hau": ["phòng 204", "Dream", "lầu 3", "cổng nhà xe"],
	&"chu_tu": ["Dream", "cổng nhà xe", "ắc quy"],
	&"em_minh": ["phòng 308", "bình nước xanh", "sân phơi"],
	&"sv_bach_khoa": ["lầu 2", "nhang", "cầu thang"],
}


func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var loc := root.get_node("Loc")
	loc.set_lang(&"vi")
	var door := DoorController.new()
	root.add_child(door)
	var jargon := RegEx.new()
	jargon.compile("(?i)\\b(?:dp[12]|mimic|cctv|mhz|ch-[0-4])\\b")
	for npc: NpcProfile in NpcCatalog.get_all_npcs():
		var variants := npc.get_dialogues_localized(false)
		t.assert_eq(variants.size(), 3, "All original dialogue slots for %s" % npc.npc_id)
		t.assert_eq(npc.dialogue, variants[0], "Fallback is the first variant for %s" % npc.npc_id)
		var joined := " ".join(variants).to_lower()
		for detail: String in REQUIRED_VISIT_DETAILS[npc.npc_id]:
			t.assert_true(joined.contains(detail.to_lower()), "%s retains %s" % [npc.npc_id, detail])
		var lore: Array = LocStoryData.POST_OPEN_VOICE[npc.npc_id]
		var thank_you: String = door._get_thank_line(npc.npc_id)
		t.assert_true(not thank_you.is_empty(), "%s has a reward thank-you" % npc.npc_id)
		t.assert_true(jargon.search(joined + str(lore[1]) + thank_you) == null, "%s leaves technical instructions to the notebook" % npc.npc_id)
		for line: String in variants:
			t.assert_true(line.length() <= 180, "%s negotiation fits a concise spoken line" % npc.npc_id)
			if npc.npc_id == &"em_minh":
				t.assert_true(line.begins_with("Dạ") and (line.ends_with("ạ?") or line.ends_with("ạ.")), "Minh is consistently hesitant and polite")
			if npc.npc_id == &"anh_hau" or npc.npc_id == &"chu_tu":
				t.assert_true(line.contains("cổng nhà xe"), "Garage visitor anchors each variant to their camera")
	var tuan: Array = LocStoryData.POST_OPEN_VOICE[&"chu_tu"]
	t.assert_true(str(tuan[1]).contains("chạy chân không") and str(tuan[2]).contains("running barefoot"), "Chú Tư saw Tuấn flee in both languages")
	var nam: Array = LocStoryData.POST_OPEN_VOICE[&"sv_bach_khoa"]
	t.assert_true(str(nam[1]).contains("bốn kênh") and str(nam[1]).contains("năm sợi"), "Nam retains the extra cable testimony")
	door.free()
	quit(t.finish("test_p18_npc_dialogue"))
