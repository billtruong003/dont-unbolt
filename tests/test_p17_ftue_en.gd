extends SceneTree

const GameStateScript = preload("res://autoload/GameState.gd")
const EventBusScript = preload("res://autoload/EventBus.gd")

var _vi_re := RegEx.new()


func _initialize() -> void:
	await process_frame
	_vi_re.compile("[àáảãạăằắẳẵặâầấẩẫậèéẻẽẹêềếểễệìíỉĩịòóỏõọôồốổỗộơờớởỡợùúủũụưừứửữựỳýỷỹỵđ]")
	var t := GdTestRunner.new()
	var gs := root.get_node("GameState") as GameStateScript
	var eb := root.get_node("EventBus") as EventBusScript
	var loc := root.get_node("Loc")

	loc.set_lang(&"en")
	var lines: Array[String] = []
	eb.voice_requested.connect(func(_speaker: String, text: String, _p: int, _blip: StringName, _d: float) -> void:
		lines.append(text)
	)
	var door := DoorController.new()
	root.add_child(door)
	door.set_process(false)
	var hau: NpcProfile = NpcCatalog.get_all_npcs()[3]
	t.assert_true(hau.dialogue_variants_en.size() > 0, "Hau has English dialogue variants")
	door.present_case({"npc": hau, "is_real": true, "mimic_type": &"", "fast_knock": false, "evidence_ok": true, "doppelganger": false, "rule_violated": false})
	t.assert_true(lines.size() > 0 and not lines[lines.size() - 1].is_empty(), "FTUE visitor speaks on arrival")
	t.assert_true(lines.size() > 0 and _vi_re.search(lines[lines.size() - 1]) == null, "FTUE visitor line has no Vietnamese in English mode")
	door.free()

	gs.difficulty = &"normal"
	gs.start_shift(&"standard", 17003)
	gs.ftue_clock_hold = true
	gs.advance_time(2000.0)
	t.assert_true(gs.shift_active, "Shift is still running while the tutorial holds the clock")
	t.assert_true(gs.in_game_hours < 1.0 and gs.in_game_hours > 0.9, "Clock is held just before 01:00 (got %.3f)" % gs.in_game_hours)
	gs.ftue_clock_hold = false
	gs.advance_time(400.0)
	t.assert_true(gs.in_game_hours >= 1.0, "Clock moves past 01:00 after the tutorial is released")
	gs.start_shift(&"standard", 17004)
	t.assert_true(not gs.ftue_clock_hold, "A new shift never inherits the tutorial hold")

	gs.shift_active = false
	loc.set_lang(&"vi")
	quit(t.finish("test_p17_ftue_en"))
