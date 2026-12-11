extends SceneTree

const GameStateScript = preload("res://autoload/GameState.gd")


func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var gs := root.get_node("GameState") as GameStateScript
	var social := SocialDeduction.new()
	var door := DoorController.new()
	var defense := DefenseManager.new()
	var director := EventDirector.new()
	for node: Node in [social, door, defense, director]:
		root.add_child(node)
		node.set_process(false)
	director.bind_refs(null, null, door, social, defense)
	gs.set_process(false)
	gs.start_shift(&"standard", 14001)
	social.init_night(&"standard", 14001)
	social.force_next_fake = true
	director._spawn_door_knock(gs)
	t.assert_true(bool(door.active_case["is_real"]), "Midnight handover stays safe even if a mimic was in the draw")
	t.assert_eq(gs.get_verification_stage(), ShiftConfig.VerificationStage.HANDOVER, "Handover stage begins at 00:00")
	gs.advance_time(300.0)
	director._spawn_door_knock(gs)
	t.assert_eq(door.active_case["verification_stage"], ShiftConfig.VerificationStage.CRT, "01:00 introductions carry a CRT check")
	t.assert_true(not gs.permits_phone_verification(), "Verification calls stay locked until 02:00")
	gs.advance_time(240.0)
	t.assert_true(gs.permits_phone_verification(), "02:00 opens verification calls")
	gs.advance_time(240.0)
	social.force_next_fake = true
	director._spawn_door_knock(gs)
	t.assert_true(not bool(door.active_case["is_real"]) and not bool(door.active_case["fast_knock"]), "03:00 mimics suppress exaggerated knocks")
	gs.advance_time(240.0)
	t.assert_eq(gs.get_verification_stage(), ShiftConfig.VerificationStage.CLIMAX, "04:00 starts the climax")
	t.assert_true(gs.permits_phone_verification(), "Phone remains available after 04:00")
	for node: Node in [director, defense, door, social]:
		node.free()
	quit(t.finish("test_p14_hourly_rules"))
