extends SceneTree

const MENU_SCENE = preload("res://scenes/main_menu.tscn")
const CAMERA_VI: Array[String] = ["NHÀ XE", "HÀNH LANG", "SÂN PHƠI", "MIẾU CẦU THANG"]
const CAMERA_EN: Array[String] = ["GARAGE", "HALLWAY", "DRYING YARD", "STAIR SHRINE"]


func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var loc := root.get_node("Loc")
	loc.set_lang(&"vi")
	t.assert_eq(loc.t(&"SET_VSYNC"), "Đồng bộ dọc", "VI vertical sync label")
	t.assert_eq(loc.t(&"SET_FPS_CAP"), "Giới hạn FPS", "VI frame-rate label")
	t.assert_eq(loc.t(&"SET_SCARE_VOL"), "Âm lượng jumpscare", "VI jumpscare volume label")
	t.assert_true(str(loc.t(&"PROMPT_PEEPHOLE")).contains("Nhìn qua mắt thần"), "Peephole prompt uses sentence case")
	t.assert_true(str(loc.t(&"PROMPT_CRT")).contains("Kiểm tra camera"), "CRT prompt uses sentence case")
	t.assert_true(str(loc.t(&"PROMPT_INCENSE")).contains("Thắp nhang"), "Incense prompt uses sentence case")
	var menu := MENU_SCENE.instantiate() as MainMenu
	root.add_child(menu)
	for lang: StringName in [&"vi", &"en"]:
		loc.set_lang(lang)
		for n: int in range(4):
			var place: String = CAMERA_EN[n] if lang == &"en" else CAMERA_VI[n]
			t.assert_eq(loc.t(StringName("CCTV_FEED_%d" % (n + 1))), "CH-%d · %s" % [n + 1, place], "Live feed header %d/%s matches the canonical name" % [n + 1, lang])
		menu.open_credits(true)
		var overlay := menu.get_node("CreditsOverlay")
		var body := overlay.find_child("CreditsBody", true, false) as Label
		var attribution := overlay.find_child("Attribution", true, false) as ScrollContainer
		var license_text := overlay.find_child("LicenseText", true, false) as Label
		var toggle := overlay.find_child("AttributionButton", true, false) as Button
		var link := overlay.find_child("StudioLink", true, false) as Button
		t.assert_true(body.visible and body.text.contains("Bill The Dev Studio"), "Main credits show the studio in %s" % lang)
		t.assert_true(not body.text.contains("Godot") and not body.text.contains("Vulkan"), "Main credits have studio branding only")
		t.assert_eq(link.text, "billthedevstudio.com", "Studio link remains visible on main credits")
		t.assert_true(not attribution.visible, "Attribution is initially a separate view")
		toggle.pressed.emit()
		t.assert_true(attribution.visible and not body.visible and license_text.text.contains("Godot Engine") and license_text.text.contains("MinionsArt"), "Attribution opens with preserved credits and MIT license")
		toggle.pressed.emit()
		t.assert_true(body.visible and not attribution.visible, "Attribution returns to main credits")
		menu.open_credits(false)
	loc.set_lang(&"vi")
	menu.queue_free()
	await process_frame
	quit(t.finish("test_p18_ui_terms_credits"))
