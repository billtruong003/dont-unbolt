extends SceneTree

const LocDataScript = preload("res://data/loc_data.gd")


func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var story: Dictionary = LocStoryData.STRINGS
	var ui: Dictionary = LocDataScript.STRINGS
	var clock := RegEx.new()
	clock.compile("\\b\\d{1,2}:\\d{2}\\b")

	for key: StringName in story.keys():
		var name := String(key)
		if name.begins_with("SCARE_") or name.begins_with("VERIFY_") or name.begins_with("HINT_") or name.begins_with("FTUE_"):
			for lang: StringName in [&"vi", &"en"]:
				t.assert_true(clock.search(str(story[key][lang])) == null, "%s (%s) has no hardcoded clock time" % [name, lang])

	for lang: StringName in [&"vi", &"en"]:
		t.assert_true(not str(story[&"SCARE_CH0_BROADCAST"][lang]).contains("03:33"), "Basement broadcast line no longer names 03:33 (%s)" % lang)

	t.assert_true(str(story[&"SCARE_PHONE_RING"][&"vi"]).contains("đường dây ra ngoài"), "VI ring line says the outside line is dead")
	t.assert_true(str(story[&"SCARE_PHONE_RING"][&"en"]).contains("outside line"), "EN ring line says the outside line is dead")
	t.assert_true(str(story[&"SCARE_PHONE_BAIT"][&"vi"]).contains("Đường dây ngoài"), "VI bait line says the outside line is cut")
	t.assert_true(str(story[&"SCARE_PHONE_BAIT"][&"en"]).contains("outside line"), "EN bait line says the outside line is cut")
	t.assert_true(str(story[&"VERIFY_PHONE_LOCKED"][&"vi"]).contains("nội bộ"), "VI locked line explains the internal line")
	t.assert_true(str(story[&"VERIFY_PHONE_LOCKED"][&"en"]).contains("internal line"), "EN locked line explains the internal line")
	t.assert_true(str(ui[&"VERIFY_PHONE_PROMPT"][&"vi"]).contains("nội bộ"), "VI call prompt names the internal call")
	t.assert_true(str(ui[&"VERIFY_PHONE_PROMPT"][&"en"]).contains("apartment"), "EN call prompt names the apartment")
	quit(t.finish("test_p17_lore_consistency"))
