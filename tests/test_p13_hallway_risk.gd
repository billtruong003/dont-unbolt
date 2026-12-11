extends SceneTree

const GameStateScript = preload("res://autoload/GameState.gd")
const EventBusScript = preload("res://autoload/EventBus.gd")


func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var gs := root.get_node("GameState") as GameStateScript
	var eb := root.get_node("EventBus") as EventBusScript
	gs.set_process(false)
	gs.set_difficulty(&"normal")
	var world := Node3D.new()
	var social := SocialDeduction.new()
	var door := DoorController.new()
	var dm := DefenseManager.new()
	var director := EventDirector.new()
	root.add_child(world)
	for node: Node in [social, door, dm, director]:
		world.add_child(node)
		node.set_process(false)
	director.bind_refs(null, null, door, social, dm)
	director.bind_scare_refs(world, null, null, null, null, null)
	door.bind_deduction(null, social, dm)
	gs.start_shift(&"standard", 13005)
	social.init_night(&"standard", 13005)
	gs.advance_time(300.0)
	gs.in_hallway = true
	eb.hallway_entered.emit(true)
	gs.advance_time(12.0)
	t.assert_true(is_equal_approx(gs.fear, 3.12), "Hallway exposure adds Fear over effective shift time")
	director.knock_cooldown = 0.0
	director.step(1.0)
	t.assert_true(not door.active_case.is_empty(), "Visitors arrive when the booth is empty")
	door.present_case({"npc": social.npcs[0], "is_real": true})
	door._process(door.get_knock_timeout_sec())
	t.assert_true(door.active_case.is_empty() and gs.missed_residents == 1, "An unanswered resident leaves once")
	t.assert_true(gs.complain > 0.0 and gs.real_residents_helped == 0, "A missed resident files a complaint and supplies nothing")
	door.present_case({"npc": social.npcs[0], "is_real": false})
	director.step(EventDirector.BOOTH_INTRUSION_DELAY)
	t.assert_true(not director.pending_visitor, "Maintained defenses keep a mimic outside the empty booth")
	dm.trip_dp(&"dp1")
	director.step(EventDirector.BOOTH_INTRUSION_DELAY)
	t.assert_true(director.pending_visitor and door.active_case.is_empty() and gs.booth_intrusions == 1,
		"A mimic hides inside when defenses fail and nobody answers")
	t.assert_true(is_instance_valid(director._hidden_mimic), "A physical mimic occupies the hiding spot")
	var fear_before: float = gs.fear
	gs.in_hallway = false
	eb.hallway_entered.emit(false)
	director.step(1.0)
	t.assert_true(director.pending_visitor, "The ambush waits for the player to step inside")
	director.step(1.5)
	t.assert_true(not director.pending_visitor and gs.fear == fear_before + 26.0, "Returning resolves exactly one ambush")
	gs.advance_time(5.0)
	t.assert_eq(gs.fear, fear_before + 26.0, "The booth stops hallway exposure")
	world.queue_free()
	await process_frame
	quit(t.finish("test_p13_hallway_risk"))
