extends SceneTree

const LocDataScript = preload("res://data/loc_data.gd")

const REWARD_WORDS := {
	&"refill_dp2": {&"vi": "nhang", &"en": "incense"},
	&"tuner_grounding": {&"vi": "nhang", &"en": "incense"},
	&"refill_dp1": {&"vi": "cầu chì", &"en": "fuse"},
	&"ginger_tea_dp1": {&"vi": "cầu chì", &"en": "fuse"},
	&"iced_coffee": {&"vi": "cà phê", &"en": "coffee"},
	&"thermos_topup": {&"vi": "trà", &"en": "tea"},
	&"calm_complain": {&"vi": "ban quản lý", &"en": "management"},
}
const REPAIR_CLAIMS := {
	&"vi": ["thắp lại", "đóng chặt", "kiểm tra hộ", "tiếp đất", "chỉnh lại"],
	&"en": ["check the breaker", "grounded", "light the incense", "wiring"],
}


func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var gs := root.get_node("GameState")
	var loc := root.get_node("Loc")
	var door := DoorController.new()
	root.add_child(door)
	door.set_process(false)

	for lang: StringName in [&"vi", &"en"]:
		loc.set_lang(lang)
		for npc: NpcProfile in NpcCatalog.get_all_npcs():
			var line: String = door._get_thank_line(npc.npc_id).to_lower()
			var needed: String = str(REWARD_WORDS[npc.reward_id][lang])
			t.assert_true(line.contains(needed), "%s thank line (%s) mentions what they really give: '%s'" % [npc.npc_id, lang, needed])
			for banned: String in REPAIR_CLAIMS[lang]:
				t.assert_true(not line.contains(banned), "%s thank line (%s) does not claim a repair: '%s'" % [npc.npc_id, lang, banned])
	loc.set_lang(&"vi")
	door.free()

	var expected_fire := {&"easy": 4, &"normal": 3, &"hard": 2}
	var strings: Dictionary = LocDataScript.STRINGS
	for diff: StringName in [&"easy", &"normal", &"hard"]:
		var profile: Dictionary = gs.DIFF_PROFILES[diff]
		t.assert_eq(ShiftConfig.strikes_to_fire(float(profile["complain_strike"])), expected_fire[diff], "%s: complaints needed to be fired" % diff)
		for lang: StringName in [&"vi", &"en"]:
			var text := ShiftConfig.format_difficulty(profile, str(strings[&"DIFF_DESC_FMT"][lang]))
			t.assert_true(not text.is_empty(), "%s description (%s) is generated" % [diff, lang])
			t.assert_true(text.ends_with(str(expected_fire[diff]) + (" lần khiếu nại" if lang == &"vi" else " complaints")), "%s description (%s) states the real firing threshold" % [diff, lang])
			t.assert_true(not text.contains("2:30"), "%s description (%s) makes no unverifiable timing claim" % [diff, lang])
	t.assert_eq(ShiftConfig.format_difficulty({}, "x"), "", "Unknown difficulty gives an empty description")

	var scales := {&"easy": 0.20, &"normal": 0.20, &"hard": 0.50}
	for diff: StringName in scales.keys():
		gs.difficulty = diff
		gs.set_document_inspect_dilation(true, &"note")
		t.assert_true(is_equal_approx(gs.inspect_time_scale, float(scales[diff])), "%s: note reading time scale comes from ShiftConfig" % diff)
	gs.set_document_inspect_dilation(true, &"manual")
	t.assert_eq(gs.inspect_time_scale, 0.0, "Manual pauses time")
	gs.set_document_inspect_dilation(false)
	gs.difficulty = &"normal"

	for key: StringName in [&"DIFF_DESC_FMT", &"LOGBOOK_COMPLAINT_LEVEL"]:
		t.assert_true(strings.has(key) and strings[key].has(&"vi") and strings[key].has(&"en"), "%s exists in VI and EN" % key)
		t.assert_eq(str(strings[key][&"vi"]).count("%"), str(strings[key][&"en"]).count("%"), "%s has matching placeholders in VI and EN" % key)
	quit(t.finish("test_p17_rule_text_config"))
