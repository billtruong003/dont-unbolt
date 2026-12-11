extends SceneTree

const GameStateScript = preload("res://autoload/GameState.gd")
const EventBusScript = preload("res://autoload/EventBus.gd")

func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var gs := root.get_node("GameState") as GameStateScript
	var eb := root.get_node("EventBus") as EventBusScript

	var endings: Array[StringName] = []
	eb.shift_ended.connect(func(eid: StringName, _s: Dictionary) -> void: endings.append(eid))

	# 1. Standard decay still reaches critical before the 24-minute dawn.
	gs.difficulty = &"normal"
	gs.start_shift(&"standard", 12345)
	for _i in range(69):
		gs.advance_time(10.0)
	t.assert_true(is_equal_approx(gs.wakefulness, 8.0), "690 seconds of base decay leaves 8 wakefulness")
	t.assert_eq(gs.wake_state, &"CRITICAL", "State is CRITICAL below 25")

	# 2. Sleeper skip 30 mins (+0.5h) when wakefulness hits 0
	var h_before: float = gs.in_game_hours
	gs.modify_wakefulness(-50.0, &"test_sleep")
	t.assert_true(absf(gs.in_game_hours - (h_before + 0.5)) < 0.01, "Sleeper skips 30 in-game mins")
	t.assert_eq(gs.wakefulness, 35.0, "Wakefulness restored to 35 after Sleeper")
	t.assert_eq(gs.wake_state, &"DROWSY", "State is DROWSY at 35")

	# 3. 6:00 AM Dawn ending
	gs.start_shift(&"standard", 12345)
	gs.ftue_safety_lock = true
	gs.advance_time(1439.0)
	t.assert_true(gs.shift_active, "The shift remains active before dawn")
	gs.advance_time(1.0)
	t.assert_true(endings.has(&"dawn_6am"), "6AM triggers dawn_6am ending")

	# 4. Complain 100 -> madman ending
	gs.start_shift(&"standard", 12345)
	gs.modify_complain(34.0)
	gs.modify_complain(34.0)
	gs.modify_complain(34.0)
	t.assert_true(endings.has(&"madman"), "Complain 100 triggers madman ending")

	# 5. Endless save/load
	gs.start_shift(&"endless", 99)
	gs.in_game_hours = 8.5
	gs.save_best_record()
	gs.best_endless_hours = 0.0
	var loaded: float = gs.load_best_record()
	t.assert_true(loaded >= 8.5, "Endless best record persisted and loaded")

	quit(t.finish("test_p2_gamestate"))
