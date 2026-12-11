extends SceneTree

const GameStateScript = preload("res://autoload/GameState.gd")
const SlipScript = preload("res://scripts/visitor_slip_ui.gd")


func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var gs := root.get_node("GameState") as GameStateScript
	var loc := root.get_node("Loc")
	var saved_lang: StringName = loc.lang
	loc.set_lang(&"en")
	var door := DoorController.new()
	var radar := RadarController.new()
	var slip := SlipScript.new()
	for node: Node in [door, radar, slip]:
		root.add_child(node)
		node.set_process(false)
	gs.start_shift(&"standard", 14004)
	gs.advance_time(300.0)
	slip.bind_door(door)
	var npc: NpcProfile = NpcCatalog.get_all_npcs()[0]
	var data := {"npc": npc, "is_real": true, "verification_stage": ShiftConfig.VerificationStage.CRT}
	door.present_case(data)
	slip.refresh()
	t.assert_true(slip.visible and slip._paper.text.contains("102"), "Visitor slip displays the room claimed by the resident")
	t.assert_eq(radar.get_hint_channel(), npc.cam_channel, "Only the requested channel blinks in the first CRT hour")
	door._pin_visitor_claim_at_peephole()
	slip.refresh()
	t.assert_true(slip._paper.text.contains("[x] Peephole") and slip._paper.text.contains("[ ] CCTV"), "Peephole and CRT checks stay independent")
	data["tv_checked"] = true
	data["phone_checked"] = true
	slip.refresh()
	t.assert_true(slip._paper.text.contains("[x] CCTV") and slip._paper.text.contains("[x] Phone"), "Checks are updated automatically as evidence arrives")
	t.assert_eq(radar.get_hint_channel(), 0, "Checking CRT stops the short hint")
	door.clear_unattended_case(false)
	slip.refresh()
	t.assert_true(not slip.visible, "The card disappears when a visitor leaves")
	loc.set_lang(saved_lang)
	slip.free()
	radar.free()
	door.free()
	quit(t.finish("test_p14_visitor_slip"))
