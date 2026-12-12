extends SceneTree

const UI_DATA = preload("res://data/loc_data.gd")
const STORY_REACTIONS: Array[StringName] = [
	&"DOOR_EMPTY_VOICE", &"DOOR_MIMIC_FADES", &"SCARE_TREMOR", &"SCARE_SURGE",
	&"SCARE_EVIDENCE_WHISPER", &"SCARE_MIRROR_PHANTOM", &"SCARE_TJUNCTION",
	&"SCARE_PEEPHOLE_EYE", &"SCARE_PHONE_BAIT", &"SCARE_PHONE_RING", &"SCARE_HALL_SHADOW",
	&"SCARE_CRT_REFLECTION", &"SCARE_DOOR_SLAM", &"SCARE_MIRROR_TEASE", &"FEAR_CRITICAL",
]


func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var labels := RegEx.new()
	labels.compile("(?i)\\b(?:kẻ giả|mimic|drowned|dp[12])\\b")
	var swearing := RegEx.new()
	swearing.compile("(?i)chết mẹ|what the hell|fuck|địt|đụ má")
	var reactions: Dictionary = {}
	for key: StringName in LocStoryData.STRINGS:
		if key in STORY_REACTIONS or String(key).begins_with("CONSEQUENCE_"):
			reactions[key] = LocStoryData.STRINGS[key]
	for key: StringName in UI_DATA.STRINGS:
		if String(key).begins_with("DROWNED_") or String(key).begins_with("JS_") or String(key).begins_with("HUD_DROWSY_"):
			reactions[key] = UI_DATA.STRINGS[key]
	for lang: StringName in [&"vi", &"en"]:
		var swear_count: int = 0
		for key: StringName in reactions:
			var line: String = reactions[key][lang]
			t.assert_true(not line.is_empty() and line.length() <= 108, "%s/%s is a short spontaneous reaction" % [key, lang])
			t.assert_true(labels.search(line) == null, "%s/%s avoids entity labels or system codes" % [key, lang])
			var occurrences := swearing.search_all(line).size()
			if occurrences > 0:
				t.assert_eq(key, &"SCARE_PEEPHOLE_EYE", "Strong language is tied to the one-time peephole scare")
			swear_count += occurrences
		t.assert_eq(swear_count, 1, "One mild profanity in %s" % lang)
	quit(t.finish("test_p18_protagonist_voice"))
