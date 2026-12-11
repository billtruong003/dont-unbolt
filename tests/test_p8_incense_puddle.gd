extends SceneTree


func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var gs := root.get_node("GameState")
	var eb := root.get_node("EventBus")
	gs.set_difficulty(&"normal")
	gs.start_shift(&"standard", 803)

	var scene := (load("res://scenes/apartment_shift.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame

	var sv := scene.get_node("SubViewportContainer/SubViewport")
	var dm := scene.get_node("Systems/DefenseManager") as DefenseManager
	var drowned := sv.get_node("DrownedEntity") as DrownedStalker
	var rising_trap := sv.get_node_or_null("RisingPuddleTrap") as Node3D
	var door_seep := sv.get_node_or_null("DoorSeepPuddle") as MeshInstance3D

	t.assert_true(rising_trap != null and door_seep != null, "RisingPuddleTrap & DoorSeepPuddle spawned on Layer 1")

	# 1. While DP2 Incense is ON, stepping into hallway does NOT spawn annoying Drowned stalker!
	t.assert_true(dm.dp2_on and drowned.seal_protected, "DP2 Incense seal starts intact")
	eb.hallway_entered.emit(true)
	scene._process(0.05)
	t.assert_true(not drowned.active and not drowned.puddle_trap_active and not rising_trap.visible,
		"DP2 ON seals The Drowned completely (0 hallway harassment while incense burns)")

	# 2. Pre-warning fires before DP2 burns out
	var prewarned := [false]
	eb.dp2_prewarning.connect(func(_s: float) -> void: prewarned[0] = true)
	dm.dp2_durability = 0.08
	dm.step(0.5)
	t.assert_true(prewarned[0], "DP2 pre-warning signal fires ~10s before incense dies")

	# 3. When DP2 goes OFF, Stage-1 Rising Black Puddle emerges visibly on Layer 1!
	dm.trip_dp(&"dp2")
	scene._process(0.05)
	t.assert_true(drowned.puddle_trap_active and rising_trap.visible, "DP2 OFF triggers visible Layer-1 RisingPuddleTrap")

	# 4. Shining flashlight onto rising puddle submerges arms/hair safely for 12s
	var banished := drowned.accumulate_puddle_flashlight(0.85, true)
	t.assert_true(banished and drowned.is_puddle_submerged() and drowned.puddle_banish_count == 1,
		"Shining flashlight 0.75s forces rising puddle hands under tiles")
	t.assert_true(not drowned.check_player_puddle_step(drowned.puddle_world_pos),
		"Player can sprint safely over submerged puddle to relight DP2")

	# 5. Stage-2 Escalation: Ignoring DP2 > 20s causes black water to seep under SafeRoom Iron Door!
	drowned._process(21.0)
	scene._process(0.05)
	t.assert_true(drowned.door_seep_active and door_seep.visible,
		"Ignoring DP2 > 20s causes black basement water to seep under SafeRoom Iron Door")

	# 6. Relighting DP2 clears all puddles & restores basement seal!
	dm.repair_dp(&"dp2")
	scene._process(0.05)
	t.assert_true(drowned.seal_protected and not drowned.puddle_trap_active and not drowned.door_seep_active and not rising_trap.visible and not door_seep.visible,
		"Relighting DP2 incense restores basement seal and evaporates all black puddles")

	gs.shift_active = false
	scene.queue_free()
	await create_timer(0.12).timeout
	quit(t.finish("test_p8_incense_puddle"))
