extends SceneTree

const GameStateScript = preload("res://autoload/GameState.gd")
const EventBusScript = preload("res://autoload/EventBus.gd")
const VerifyPhoneScript = preload("res://scripts/verify_phone.gd")


func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var gs := root.get_node("GameState") as GameStateScript
	var eb := root.get_node("EventBus") as EventBusScript
	var door := DoorController.new()
	var phone := VerifyPhoneScript.new()
	root.add_child(door)
	root.add_child(phone)
	door.set_process(false)
	phone.set_process(false)
	phone.bind_door(door)
	gs.set_process(false)
	gs.set_difficulty(&"normal")
	gs.start_shift(&"standard", 14003)
	var npc: NpcProfile = NpcCatalog.get_all_npcs()[0]
	var lines: Array[String] = []
	eb.voice_requested.connect(func(_s: String, line: String, _p: int, _b: StringName, _d: float) -> void: lines.append(line))
	var loc := root.get_node("Loc")
	door.present_case({"npc": npc, "is_real": false})
	phone.call_current_apartment()
	t.assert_eq(gs.verification_calls_left, 2, "Calls do not spend uses before 02:00")
	gs.advance_time(540.0)
	phone.call_current_apartment()
	t.assert_eq(gs.verification_calls_left, 1, "A call consumes one use")
	t.assert_true(not door.active_case.has("phone_checked"), "The result waits for the line to connect")
	phone._process(VerifyPhoneScript.CONNECT_SEC)
	t.assert_true(bool(door.active_case.get("phone_checked", false)), "The completed call verifies the matching case")
	t.assert_eq(lines.back(), loc.t(&"VERIFY_PHONE_HOME"), "A real resident answers from home while the mimic waits outside")
	phone.call_current_apartment()
	t.assert_eq(gs.verification_calls_left, 1, "Calling about the same person twice spends nothing")
	door.present_case({"npc": npc, "is_real": true})
	phone.call_current_apartment()
	phone._process(VerifyPhoneScript.CONNECT_SEC)
	t.assert_eq(lines.back(), loc.t(&"VERIFY_PHONE_OUT"), "The household confirms a real resident went downstairs")
	door.present_case({"npc": npc, "is_real": true})
	phone.call_current_apartment()
	t.assert_eq(lines.back(), loc.t(&"VERIFY_PHONE_EMPTY"), "Exhausted allowance is explained")
	gs.set_difficulty(&"easy")
	gs.start_shift(&"standard", 14004)
	t.assert_eq(gs.verification_calls_left, 3, "Easy starts with three verification calls")
	gs.set_difficulty(&"normal")
	phone.free()
	door.free()
	quit(t.finish("test_p14_phone_verify"))
