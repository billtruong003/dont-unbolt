extends SceneTree

func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var gs := root.get_node("GameState")
	var eb := root.get_node("EventBus")

	var scene := (load("res://scenes/apartment_shift.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame

	var sv := scene.get_node("SubViewportContainer/SubViewport")
	var door := sv.get_node("SafeRoom/IronDoor") as DoorController
	var social := scene.get_node("Systems/SocialDeduction") as SocialDeduction
	var dm := scene.get_node("Systems/DefenseManager") as DefenseManager
	var drowned := sv.get_node("DrownedEntity") as DrownedStalker
	var stk: Array[Node] = [drowned]
	while not stk.is_empty():
		var cur: Node = stk.pop_back()
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			for i in range(mi.mesh.get_surface_count() if mi.mesh != null else 0):
				mi.set_surface_override_material(i, null)
		for c in cur.get_children():
			stk.append(c)
	var note := scene.get_node("FxOverlay/NoteOverlay") as NoteOverlay

	# 1. Real NPC -> open door -> buff
	door.bind_deduction(null, social, dm)
	gs.start_shift(&"standard", 77)
	gs.wakefulness = 50.0
	gs.complain = 30.0
	var hau := social.npcs[3] # Anh Hau Shipper (+35 wake, -15 complain)
	door.present_case({"npc": hau, "is_real": true, "evidence_ok": true, "doppelganger": false, "rule_violated": false})
	door.set_door_open(true)
	t.assert_true(gs.wakefulness >= 84.0 and gs.complain <= 16.0, "Real NPC buff applied on door open")

	# 2. Mimic -> reject safely
	door.set_door_open(false)
	door.present_case({"npc": hau, "is_real": false, "evidence_ok": false, "doppelganger": false, "rule_violated": false})
	door.reject_active_case()
	t.assert_true(not gs.shift_ended_flag, "Rejecting mimic keeps shift alive")

	# 3. Hallway -> Drowned active -> flashlight stun
	drowned.set_in_hallway(true)
	t.assert_true(drowned.active and drowned.step_pos == 4, "Drowned active in hallway")
	drowned.accumulate_flashlight(1.1, true)
	t.assert_true(not drowned.active and drowned.stun_timer > 10.0, "Drowned stunned by flashlight")
	drowned.set_in_hallway(false)

	# 4. Sleeper curse -> red ink rule added
	var rules_before: int = social.active_rules.size()
	social.add_sleeper_curse()
	note.set_rules(social.active_rules)
	t.assert_eq(social.active_rules.size(), rules_before + 1, "Sleeper curse rule added")
	eb.sleeper_reality_shifted.emit("test")

	scene.queue_free()
	await process_frame
	quit(t.finish("test_p3_integration"))
