extends SceneTree

const GameStateScript = preload("res://autoload/GameState.gd")
const EventBusScript = preload("res://autoload/EventBus.gd")


func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var gs := root.get_node("GameState") as GameStateScript
	var eb := root.get_node("EventBus") as EventBusScript
	var systems := Node.new()
	root.add_child(systems)
	var dm := DefenseManager.new()
	var tea := TeaCigaretteController.new()
	tea.name = "TeaCigaretteController"
	var social := SocialDeduction.new()
	var director := EventDirector.new()
	var door := DoorController.new()
	for node: Node in [dm, tea, social, director, door]:
		systems.add_child(node)
		node.set_process(false)
	door.bind_deduction(null, social, dm)
	director.bind_refs(null, null, door, social, dm)
	gs.difficulty = &"normal"
	gs.start_shift(&"standard", 13003)
	var fatal_flags: Array[bool] = []
	eb.jumpscare_requested.connect(func(id: StringName, fatal: bool) -> void:
		if id == &"mimic":
			fatal_flags.append(fatal)
	)
	var resident: NpcProfile = social.npcs[0]
	_admit_fake(door, resident, &"doppelganger")
	t.assert_true(not dm.dp2_on, "A double blows out the live incense")
	t.assert_eq(gs.last_door_sabotage, &"dp2", "The shift records the extinguished incense")
	_admit_fake(door, resident, &"ch2_phantom")
	t.assert_true(not dm.dp1_on, "The shadowless mimic trips the breaker")
	_admit_fake(door, resident, &"wrong_evidence")
	t.assert_eq(tea.tea_cups, 0, "A mimic with false evidence spills the tea")
	t.assert_eq(fatal_flags, [false, false, false], "Sabotage keeps each separate scare survivable")
	t.assert_true(gs.shift_active and not door.is_open, "The shift continues with the door secured")
	t.assert_eq(gs.incense_sticks, 3, "No fake visitor awards a supply drop")

	var rng := RandomNumberGenerator.new()
	var return_seed: int = 1
	while true:
		rng.seed = return_seed ^ 13003
		if rng.randf() < EventDirector.MIMIC_RETURN_CHANCE:
			break
		return_seed += 1
	gs.start_shift(&"standard", return_seed)
	dm.init_seed(return_seed)
	door.present_case({"npc": resident, "is_real": true})
	door.reject_active_case()
	t.assert_eq(gs.complain, 34.0, "Rejecting the resident tallies a complaint")
	t.assert_eq(gs.incense_sticks, 3, "Rejecting the supplier forfeits the new bundle")
	gs.advance_time(EventDirector.MIMIC_RETURN_DELAY_SEC + 2.0)
	director.step(EventDirector.MIMIC_RETURN_DELAY_SEC + 2.0)
	t.assert_true(door.active_case.get("npc") == resident and not bool(door.active_case.get("is_real", true)),
		"A scheduled impostor replaces the same resident at a later knock")

	gs.shift_active = false
	systems.free()
	quit(t.finish("test_p13_door_consequences"))


func _admit_fake(door: DoorController, resident: NpcProfile, mimic_type: StringName) -> void:
	door.present_case({"npc": resident, "is_real": false, "mimic_type": mimic_type})
	door.accept_active_case()
