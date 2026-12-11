extends SceneTree

const GameStateScript = preload("res://autoload/GameState.gd")
const EventBusScript = preload("res://autoload/EventBus.gd")


func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var gs := root.get_node("GameState") as GameStateScript
	var eb := root.get_node("EventBus") as EventBusScript
	gs.set_process(false)
	_check_weighted_clock(t, gs, eb)
	_check_visitor_cadence(t, gs, eb)
	quit(t.finish("test_p13_shift_pacing"))


func _check_weighted_clock(t: GdTestRunner, gs: GameStateScript, eb: EventBusScript) -> void:
	var hours: Array[int] = []
	var record_hour := func(hour: int) -> void: hours.append(hour)
	eb.hour_changed.connect(record_hour)
	gs.start_shift(&"standard", 13001)
	gs.ftue_safety_lock = true
	gs.advance_time(150.0)
	t.assert_eq(gs.in_game_hours, 0.5, "150 seconds is half of the first hour")
	gs.advance_time(270.0)
	t.assert_eq(gs.in_game_hours, 1.5, "One advance crosses from a 300s hour into a 240s hour")
	gs.advance_time(600.0)
	t.assert_eq(gs.in_game_hours, 4.0, "Fourth hour starts at 17 real minutes")
	gs.advance_time(210.0)
	t.assert_eq(gs.in_game_hours, 5.0, "Fifth hour starts at 20.5 real minutes")
	gs.advance_time(209.0)
	t.assert_true(gs.shift_active, "Shift remains active one second before dawn")
	gs.advance_time(2.0)
	t.assert_eq(gs.in_game_hours, 6.0, "Clock stops exactly at dawn")
	t.assert_true(not gs.shift_active, "Dawn ends the standard shift")
	t.assert_eq(gs.elapsed_real_sec, 1440.0, "Overshoot does not add time to a completed shift")
	t.assert_eq(hours, [0, 1, 2, 3, 4, 5, 6], "Large ticks publish every crossed hour in order")
	eb.hour_changed.disconnect(record_hour)


func _check_visitor_cadence(t: GdTestRunner, gs: GameStateScript, eb: EventBusScript) -> void:
	var social := SocialDeduction.new()
	var door := DoorController.new()
	var dm := DefenseManager.new()
	var director := EventDirector.new()
	for node: Node in [social, door, dm, director]:
		root.add_child(node)
		node.set_process(false)
	door.bind_deduction(null, social, dm)
	director.bind_refs(null, null, door, social, dm)
	gs.difficulty = &"normal"
	gs.start_shift(&"standard", 13001)
	gs.ftue_safety_lock = true
	social.init_night(&"standard", 13001)
	var arrivals: Array[float] = []
	var record_visitor := func(_case: Dictionary) -> void: arrivals.append(gs.in_game_hours)
	eb.door_knock_started.connect(record_visitor)
	var wait_seconds: int = 0
	for second: int in range(1440):
		if door.active_case.is_empty():
			wait_seconds = 0
		else:
			wait_seconds += 1
			if wait_seconds == 45:
				door.reject_active_case()
				gs.complain = 0.0
		gs.advance_time(1.0)
		director.step(1.0)
	t.assert_true(arrivals.size() >= 12 and arrivals.size() <= 14,
		"A maintained booth with 45s decisions gets 12–14 knocks (got %d)" % arrivals.size())
	var early: int = 0
	var late: int = 0
	var quiet_window_respected: bool = true
	for hour: float in arrivals:
		if hour < 2.0:
			early += 1
		if hour >= 4.0:
			late += 1
		quiet_window_respected = quiet_window_respected and (hour < 3.15 or hour > 3.42) and hour < 5.91
	t.assert_true(early > 0 and late > early, "Final two hours have more arrivals than the first two")
	t.assert_true(quiet_window_respected, "Arrival schedule leaves the broadcast trough and pre-dawn quiet")
	eb.door_knock_started.disconnect(record_visitor)
	for node: Node in [director, dm, door, social]:
		node.free()
