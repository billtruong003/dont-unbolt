extends SceneTree

func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()

	# 1. Verify all 7 V4 Rigged NPCs exist with 3 dialogue variants each & unique rewards
	var npcs := NpcCatalog.get_all_npcs()
	t.assert_eq(npcs.size(), 7, "All 7 V4 Rigged Vietnamese residents registered")
	for p in npcs:
		t.assert_true(p.dialogue_variants.size() >= 3, "%s has >=3 dialogue variants" % String(p.npc_id))
		t.assert_true(ResourceLoader.exists(p.model_path), "%s V4 rigged GLB exists" % String(p.npc_id))

	# 2. Verify CH-2 Phantom Mimic puts NpcActor on Layer 3 (mask=4) invisible to CCTV Cam (cull_mask=1)
	var sd := SocialDeduction.new()
	var door := (load("res://scenes/prefabs/iron_door.tscn") as PackedScene).instantiate() as DoorController
	var actor := NpcActor.new()
	door.get_node("NpcSpot").add_child(actor)
	root.add_child(sd)
	root.add_child(door)
	await process_frame
	door.bind_deduction(actor, sd, null)

	door.present_case({
		"npc": npcs[2],
		"is_real": false,
		"mimic_type": &"ch2_phantom",
		"fast_knock": false,
		"evidence_ok": false,
		"doppelganger": false,
		"rule_violated": false,
	})
	var any_mesh_layer := 0
	var stk: Array[Node] = [actor]
	while not stk.is_empty():
		var cur: Node = stk.pop_back()
		if cur is MeshInstance3D:
			any_mesh_layer = (cur as MeshInstance3D).layers
			break
		for c in cur.get_children():
			stk.append(c)
	t.assert_eq(any_mesh_layer, 4, "CH-2 Phantom renders on Layer 3 (mask 4: visible to Peephole mask 5, invisible to CCTV mask 1)")

	# 3. Verify 8-Waypoint Branch-Aware Graph tracks player into Garage DP1 (West) & Stairwell DP2 (East)
	var drowned := (load("res://scenes/prefabs/drowned_entity.tscn") as PackedScene).instantiate() as DrownedStalker
	var dummy_player := Node3D.new()
	root.add_child(dummy_player)
	root.add_child(drowned)
	await process_frame

	dummy_player.global_position = Vector3(-3.8, 0.0, -12.5) # Deep in Garage DP1 (WP 5)
	drowned.bind_player(dummy_player)
	drowned.set_in_hallway(true)
	var start_wp := drowned.current_wp
	drowned.advance_step()
	drowned.advance_step()
	drowned.advance_step()
	t.assert_true(drowned.global_position.x < -1.5, "Drowned branched LEFT into Lobby/Garage toward player (pos=%s, from wp=%d)" % [str(drowned.global_position), start_wp])

	drowned.set_in_hallway(false)
	dummy_player.global_position = Vector3(4.5, 0.0, -7.8) # Deep in Stairwell DP2 (WP 7)
	drowned.set_in_hallway(true)
	drowned.advance_step()
	drowned.advance_step()
	drowned.advance_step()
	t.assert_true(drowned.global_position.x > 1.5, "Drowned branched RIGHT into Stairwell toward player (pos=%s)" % str(drowned.global_position))

	# 4. Verify Radar subliminal negative dwell ratio (0.0 -> >0.5 before 1.5s explosion)
	var gs := root.get_node("GameState")
	gs.start_shift(&"standard", 909)
	gs.in_game_hours = 2.0
	var radar := RadarController.new()
	root.add_child(radar)
	await process_frame
	radar.init_seed(909)
	radar.set_channel(1)
	radar.set_frequency(float(radar.neg_zones[1][0]))
	radar.step(0.9)
	t.assert_true(radar.get_neg_dwell_ratio() > 0.5, "Subliminal negative frame dwell ratio active at 0.9s")

	for n in [radar, drowned, dummy_player, door, sd]:
		n.queue_free()
	await process_frame
	quit(t.finish("test_p6_deduction_stalker"))
