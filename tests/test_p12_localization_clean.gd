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
	var loc := root.get_node("Loc")
	loc.set_lang(&"vi")
	_assert(loc.t(&"MENU_SETTINGS") == "CÀI ĐẶT", "Natural VI settings label")
	_assert(loc.t(&"MENU_QUIT") == "THOÁT GAME", "Natural VI quit label")
	_assert(not str(loc.t(&"HUD_OBJ_DEFAULT")).contains("PLAY ▶"), "VI HUD has zero stray English 'PLAY'")
	_assert(not str(loc.t(&"PAUSE_TITLE")).contains("PAUSE"), "VI Pause title has zero stray English 'PAUSE'")
	_assert(not str(loc.t(&"INTRO_SHOT_3")).contains("mày"), "VI Intro tone polished (no harsh 'mày')")

	loc.set_lang(&"en")
	_assert(loc.t(&"MENU_SETTINGS") == "SETTINGS", "Clean EN settings label")
	_assert(loc.t(&"MENU_QUIT") == "QUIT GAME", "Clean EN quit label")
	_assert(loc.t(&"PAUSE_TITLE") == "PAUSED", "Clean EN pause label")
	loc.set_lang(&"vi")

	if _failed == 0:
		print("PASS: test_p12_localization_clean (%d assertions)" % _passed)
		quit(0)
	else:
		print("FAIL: test_p12_localization_clean (%d failed, %d passed)" % [_failed, _passed])
		quit(1)
