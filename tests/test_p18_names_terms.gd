extends SceneTree

const UI_DATA = preload("res://data/loc_data.gd")
const NPC_NAMES := {
	&"di_nam": ["Dì Năm", "Auntie Nam"],
	&"hoang_gymer": ["Hoàng", "Hoang"],
	&"chi_lan": ["Chị Lan", "Lan"],
	&"anh_hau": ["Hậu", "Hau"],
	&"chu_tu": ["Chú Tư", "Uncle Tu"],
	&"em_minh": ["Minh", "Minh"],
	&"sv_bach_khoa": ["Nam", "Nam"],
}


func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var forbidden := RegEx.new()
	forbidden.compile("(?i)\\b(?:gymer|shipper|shaker|nda|moktak|blood moon)\\b")
	var profiles: Array[NpcProfile] = NpcCatalog.get_all_npcs()
	t.assert_eq(profiles.size(), NPC_NAMES.size(), "All seven visitor profiles retain distinct IDs")
	for npc: NpcProfile in profiles:
		var expected: Array = NPC_NAMES.get(npc.npc_id, [])
		t.assert_eq([npc.get_name_localized(false), npc.get_name_localized(true)], expected, "Short name for %s" % npc.npc_id)
		for line: String in npc.dialogue_variants + npc.dialogue_variants_en:
			t.assert_true(forbidden.search(line) == null, "%s dialogue avoids modern terms" % npc.npc_id)
		for line: String in [npc.real_evidence_text, npc.fake_evidence_text, npc.doppelganger_text]:
			t.assert_true(forbidden.search(line) == null, "%s clue avoids modern terms" % npc.npc_id)
	for table: Dictionary in [UI_DATA.STRINGS, LocStoryData.STRINGS]:
		for key: StringName in table:
			var pair: Dictionary = table[key]
			for lang: StringName in [&"vi", &"en"]:
				t.assert_true(forbidden.search(str(pair[lang])) == null, "%s/%s avoids modern terms" % [key, lang])
			t.assert_true(not str(pair[&"vi"]).to_lower().contains("main menu"), "%s avoids English menu terms in VI" % key)
	for item: Dictionary in EvidenceCatalog.ITEMS:
		for field: String in ["title_vi", "title_en", "story_vi", "story_en", "hint_vi", "hint_en"]:
			t.assert_true(forbidden.search(str(item.get(field, ""))) == null, "%s/%s avoids modern terms" % [item["id"], field])
	var tuan: Dictionary = LocStoryData.STRINGS[&"FTUE_TUAN"]
	t.assert_eq(tuan[&"vi"], "Anh Tuấn", "Vietnamese handover speaker")
	t.assert_eq(tuan[&"en"], "Tuan", "English handover speaker")
	var box := VisualVoiceBox.new()
	t.assert_eq(box._infer_blip("Lan"), &"blip_female", "Lan retains her English voice")
	box.free()
	quit(t.finish("test_p18_names_terms"))
