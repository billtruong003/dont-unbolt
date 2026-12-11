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
	var audio := root.get_node_or_null("AudioSynth")
	var gs := root.get_node_or_null("GameState")
	_assert(audio != null and gs != null, "AudioSynth & GameState available")

	audio.set_ambient_volume(0.25)
	var amb_idx := AudioServer.get_bus_index(&"Ambient")
	_assert(amb_idx >= 0 and AudioServer.get_bus_volume_db(amb_idx) < -10.0, "Ambient bus volume controlled")

	audio.set_sfx_volume(0.50)
	var sfx_idx := AudioServer.get_bus_index(&"SFX")
	_assert(sfx_idx >= 0 and AudioServer.get_bus_volume_db(sfx_idx) < -5.0, "SFX bus volume controlled")

	gs.user_ambient_vol = 0.42
	gs.user_sfx_vol = 0.67
	gs.save_settings()
	gs.user_ambient_vol = 0.0
	gs.user_sfx_vol = 0.0
	gs.load_settings()
	_assert(is_equal_approx(float(gs.user_ambient_vol), 0.42), "user_ambient_vol persisted")
	_assert(is_equal_approx(float(gs.user_sfx_vol), 0.67), "user_sfx_vol persisted")

	var mm := (load("res://scenes/main_menu.tscn") as PackedScene).instantiate() as MainMenu
	root.add_child(mm)
	await process_frame
	_assert(mm._sliders.size() == 6, "MainMenu has all 6 sliders (4 Audio + Sens + Gamma), got: %d" % mm._sliders.size())
	mm.queue_free()

	var pm := (load("res://scenes/ui/pause_menu.tscn") as PackedScene).instantiate() as PauseMenu
	root.add_child(pm)
	await process_frame
	_assert(pm._sliders.size() == 6, "PauseMenu has all 6 sliders (4 Audio + Sens + Gamma), got: %d" % pm._sliders.size())
	pm.queue_free()

	audio.set_ambient_volume(0.80)
	audio.set_sfx_volume(0.90)
	if _failed == 0:
		print("PASS: test_p12_audio_settings (%d assertions)" % _passed)
		quit(0)
	else:
		print("FAIL: test_p12_audio_settings (%d failed, %d passed)" % [_failed, _passed])
		quit(1)
