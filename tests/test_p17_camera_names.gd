extends SceneTree

const LocDataScript = preload("res://data/loc_data.gd")


func _place(text: String) -> String:
	return text.split(" · ")[0].strip_edges().to_upper()


func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var s: Dictionary = LocDataScript.STRINGS
	for lang: StringName in [&"vi", &"en"]:
		for n in range(1, 5):
			var osd: String = str(s[StringName("CAM_OSD_%d" % n)][lang]).to_upper()
			var clear_place := _place(str(s[StringName("CCTV_%d_CLEAR" % n)][lang]))
			var odd_place := _place(str(s[StringName("CCTV_%d_ODD" % n)][lang]))
			t.assert_eq(clear_place, odd_place, "CH-%d clue prefix identical (CLEAR/ODD) in %s" % [n, lang])
			t.assert_true(osd.begins_with("CH-%d" % n), "OSD CH-%d uses CH- naming in %s" % [n, lang])
			t.assert_true(osd.contains(clear_place), "OSD CH-%d contains clue place '%s' in %s" % [n, clear_place, lang])
		var manual: String = str(s[&"MANUAL_CAMERA_MAP"][lang]).to_upper()
		for n in range(1, 5):
			var place := _place(str(s[StringName("CCTV_%d_CLEAR" % n)][lang]))
			t.assert_true(manual.contains(place) or manual.contains(place.replace("MIẾU CẦU THANG", "MIẾU CẦU THANG")), "Manual lists place '%s' in %s" % [place, lang])
	quit(t.finish("test_p17_camera_names"))
