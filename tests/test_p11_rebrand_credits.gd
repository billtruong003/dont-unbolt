extends SceneTree

var _failed: int = 0
var _passed: int = 0


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("ASSERT FAILED: " + msg)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var loc := root.get_node_or_null("Loc")
	_assert(loc != null, "Loc autoload available")
	loc.set_lang(&"vi")
	_assert(loc.t(&"GAME_TITLE") == "ĐỪNG MỞ CỬA CHO CHÚNG", "VI title rebranded: " + str(loc.t(&"GAME_TITLE")))
	loc.set_lang(&"en")
	_assert(loc.t(&"GAME_TITLE") == "DON'T UNBOLT", "EN title rebranded: " + str(loc.t(&"GAME_TITLE")))
	loc.set_lang(&"vi")

	_assert(ResourceLoader.exists("res://assets/icon_dont_unbolt.png"), "PNG app icon exists")
	_assert(FileAccess.file_exists("res://assets/icon_dont_unbolt.ico"), "ICO app icon exists")

	var mm := (load("res://scenes/main_menu.tscn") as PackedScene).instantiate() as MainMenu
	root.add_child(mm)
	await process_frame
	var title_txt: String = (mm.get_node("%TitleLabel") as Label).text
	_assert(title_txt == "ĐỪNG MỞ CỬA CHO CHÚNG", "MainMenu displays new VI title: " + title_txt)
	_assert(mm.STUDIO_NAME == "Bill The Dev Studio" and mm.STUDIO_URL == "https://billthedevstudio.com", "Current studio branding constants set")
	mm.open_credits(true)
	_assert(mm.credits_open and mm.get_node_or_null("CreditsOverlay") != null, "Credits overlay opens with current branding")
	mm.open_credits(false)
	_assert(not mm.credits_open, "Credits overlay closes cleanly")

	mm.queue_free()
	if _failed == 0:
		print("PASS: test_p11_rebrand_credits (%d assertions)" % _passed)
		quit(0)
	else:
		print("FAIL: test_p11_rebrand_credits (%d failed, %d passed)" % [_failed, _passed])
		quit(1)
