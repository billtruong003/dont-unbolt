extends SceneTree

func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var eb := root.get_node("EventBus")

	var dm := DefenseManager.new()
	root.add_child(dm)
	await process_frame
	dm.init_seed(777)

	# 1. Normal decay vs 50% slowdown during door knock
	var d_before: float = dm.dp1_durability
	dm.step(10.0)
	var drop_normal: float = d_before - dm.dp1_durability

	dm.repair_dp(&"dp1")
	dm.door_knock_active = true
	dm.step(10.0)
	var drop_slow: float = 1.0 - dm.dp1_durability
	t.assert_true(absf(drop_slow - drop_normal * 0.5) < 0.01, "Door knock halves DP decay rate")
	dm.door_knock_active = false

	# 2. Repair restores 100%
	dm.trip_dp(&"dp1")
	t.assert_true(not dm.dp1_on, "DP1 tripped off")
	dm.repair_dp(&"dp1")
	t.assert_true(dm.dp1_on and dm.dp1_durability == 1.0, "DP1 repaired to 100%")

	# 3. Both DPs down > 25s triggers shrine_keeper fatal jumpscare
	var fatal_entity := [&""]
	eb.jumpscare_requested.connect(func(eid: StringName, fatal: bool) -> void:
		if fatal:
			fatal_entity[0] = eid
	)
	dm.trip_dp(&"dp1")
	dm.trip_dp(&"dp2")
	dm.step(24.0)
	t.assert_true(not dm.fatal_triggered, "Not fatal at 24s")
	dm.step(2.0)
	t.assert_true(dm.fatal_triggered, "Fatal triggered after >25s")
	t.assert_eq(fatal_entity[0], &"shrine_keeper", "Entity is shrine_keeper")

	# 4. Prefab scenes load
	t.assert_true(load("res://scenes/prefabs/defense_breaker.tscn") != null, "defense_breaker.tscn loaded")
	t.assert_true(load("res://scenes/prefabs/defense_incense.tscn") != null, "defense_incense.tscn loaded")

	dm.queue_free()
	await process_frame
	quit(t.finish("test_p2_defense"))
