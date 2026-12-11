extends SceneTree

const TestGameState = preload("res://autoload/GameState.gd")
const TestEventBus = preload("res://autoload/EventBus.gd")


func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var gs := root.get_node("GameState") as TestGameState
	var eb := root.get_node("EventBus") as TestEventBus
	var loc := root.get_node("Loc")
	var audio := root.get_node("AudioSynth")
	var director := EventDirector.new()
	root.add_child(director)
	director.set_process(false)
	var spoken: Array[String] = []
	eb.voice_requested.connect(func(_s: String, line: String, _p: int, _b: StringName, _d: float) -> void: spoken.append(line))
	gs.set_process(false)
	gs.set_difficulty(&"normal")
	gs.start_shift(&"standard", 14006)
	gs.modify_fear(82.0, &"test")
	director._step_stuck_hint(17.0, gs)
	t.assert_true(spoken.is_empty(), "Normal difficulty waits before offering a hint")
	director._step_stuck_hint(1.0, gs)
	t.assert_eq(spoken.back(), loc.t(&"HINT_STUCK_PANIC"), "The hint addresses the blocking problem")
	director._step_stuck_hint(20.0, gs)
	t.assert_eq(spoken.size(), 1, "A persistent problem does not spam hints")
	gs.set_difficulty(&"hard")
	gs.start_shift(&"standard", 14007)
	gs.modify_fear(82.0, &"test")
	director._step_stuck_hint(30.0, gs)
	t.assert_eq(spoken.size(), 1, "Hard mode offers no adaptive hints")
	var bank: Dictionary = audio.THREAT_CUES
	t.assert_true(bank.size() == 3 and bank.values()[0] != bank.values()[1] and bank.values()[1] != bank.values()[2] and bank.values()[0] != bank.values()[2],
		"Breaker, incense and intrusion have distinct sound cues")
	gs.set_difficulty(&"normal")
	director.free()
	quit(t.finish("test_p14_hints_audio_ftue"))
