extends SceneTree

const PAIRS: Array[Array] = [
	[&"SFX_CAPTION_INCENSE", "mõ gỗ", "wooden prayer block"],
	[&"DIFF_HARD", "rằm", "full moon"],
	[&"CCTV_3_CLEAR", "bình nước", "water bottle"],
	[&"PROMPT_FLASK_DRINK", "phích", "thermos"],
	[&"RULE_NO_DI_NAM", "về quê giỗ con", "anniversary of her child's death"],
	[&"DOOR_THANK_HAU", "cà phê sữa đá", "iced coffee with condensed milk"],
	[&"ENDING_3_STORY", "trà đá", "iced tea"],
	[&"ENDING_ENTITY_GLITCH", "đèn hình crt nổ", "crt picture tube imploded"],
	[&"ENDING_1C_STORY_PARTIAL", "biên bản gốc", "original written order"],
	[&"ENDING_1C_STAMP", "khởi tố vụ án", "criminal case opened"],
	[&"ENDING_1C_STAMP_PARTIAL", "chờ xác minh", "pending review"],
]


func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var glossary := FileAccess.get_file_as_string("res://docs/LOC_GLOSSARY.md").to_lower()
	for entry: Array in PAIRS:
		var key: StringName = entry[0]
		var text: Dictionary = LocData.STRINGS.get(key, LocStoryData.STRINGS.get(key, {}))
		var vi: String = entry[1]
		var en: String = entry[2]
		t.assert_true(str(text.get(&"vi", "")).to_lower().contains(vi), "%s keeps the VI meaning" % key)
		t.assert_true(str(text.get(&"en", "")).to_lower().contains(en), "%s keeps the same fact in EN" % key)
		t.assert_true(glossary.contains(vi) and glossary.contains(en), "%s is covered by the glossary" % key)
	var lan: NpcProfile = NpcCatalog.get_all_npcs()[2]
	var base_case := {"npc": lan, "is_real": true}
	t.assert_eq(NpcCatalog.get_cctv_clue(3, base_case), &"CCTV_3_LIGHT_CLEAR", "Lan's actual complaint is about the light")
	base_case["is_real"] = false
	base_case["mimic_type"] = &"wrong_evidence"
	t.assert_eq(NpcCatalog.get_cctv_clue(3, base_case), &"CCTV_3_LIGHT_ODD", "Wrong evidence contradicts Lan's story")
	base_case["mimic_type"] = &"doppelganger"
	t.assert_eq(NpcCatalog.get_cctv_clue(3, base_case), &"CCTV_3_LIGHT_CLEAR", "Doppelganger has no distinct CCTV text clue")
	quit(t.finish("test_p18_meaning_parity"))
