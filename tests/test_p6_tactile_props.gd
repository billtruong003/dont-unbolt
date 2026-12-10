extends SceneTree

func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var gs := root.get_node("GameState")
	gs.start_shift(&"standard", 604)

	var scene := (load("res://scenes/apartment_shift.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame

	var sv := scene.get_node("SubViewportContainer/SubViewport")
	var player := sv.get_node("Player") as PlayerController
	var tc := scene.get_node("Systems/TeaCigaretteController") as TeaCigaretteController
	var dm := scene.get_node("Systems/DefenseManager") as DefenseManager
	var hud := scene.get_node("FxOverlay/HUD") as HudController

	# 1. Flashlight starts on desk (must pick up before toggling ON)
	t.assert_true(not player.has_flashlight, "Flashlight starts on desk, not magically in hand")
	player.toggle_flashlight()
	t.assert_true(not player.flashlight_on, "Cannot turn on flashlight before picking it up")
	var fl_int := sv.get_node("SafeRoom/SecurityDesk/FlashlightInteract") as Interactable
	fl_int.on_interact_start(player)
	t.assert_true(player.has_flashlight, "Picked up H12_Flashlight_90s from desk")
	player.toggle_flashlight()
	t.assert_true(player.flashlight_on, "Flashlight turns ON after pickup")

	# 2. Pure RoomLightSwitch toggles ceiling light with 0 wakefulness penalty
	var sw_int := sv.get_node("SafeRoom/RoomLightSwitch/Interact") as Interactable
	var sr_light := sv.get_node("SafeRoom/SafeRoomLight") as OmniLight3D
	var w_before: float = gs.wakefulness
	sw_int.on_interact_start(player)
	scene._process(0.05)
	t.assert_eq(sr_light.light_energy, 0.0, "Wall switch turned ceiling light OFF cleanly")
	t.assert_true(absf(gs.wakefulness - w_before) < 0.1, "Pure light switch has 0 wakefulness penalty")
	sw_int.on_interact_start(player)
	scene._process(0.05)
	t.assert_true(sr_light.light_energy > 1.0, "Wall switch turned ceiling light back ON")

	# 3. Tea -> empty -> pick up Thermos -> WaterCooler precheck & refill -> -1 cup slosh
	gs.wakefulness = 40.0
	var tea_int := sv.get_node("SafeRoom/SecurityDesk/TeaInteract") as Interactable
	tea_int.on_interact_start(player) # drinks initial 1 cup -> 0 left
	t.assert_eq(tc.tea_cups, 0, "Initial tea cup drunk")
	var water_int := sv.get_node("LobbyLeft/WaterCooler/Interact") as Interactable
	water_int.on_interact_start(player) # forgot thermos!
	t.assert_true(hud.voice_box.current_full_text.contains("phích"), "WaterCooler reminds player when thermos forgotten")
	tea_int.on_interact_start(player) # picks up empty thermos
	t.assert_true(player.carrying_thermos, "Picked up empty Rang Dong thermos into left hand")
	water_int.on_interact_start(player)
	water_int.on_interact_complete(player)
	t.assert_eq(tc.tea_cups, 2, "Refilled 2 cups into carried thermos")
	tc.lose_tea() # Drowned slosh rule: loses ONLY 1/2 (2 -> 1), NOT 0!
	t.assert_eq(tc.tea_cups, 1, "Drowned swipe spills only -1 cup (2 -> 1)")

	# 4. Bonus Iced Coffee physical desk prop & Panic-Release Decay (-30%/s) on DP1
	tc.grant_bonus_coffee()
	var coffee_int := sv.get_node("SafeRoom/SecurityDesk/CoffeeInteract") as Interactable
	coffee_int.enabled = true
	gs.wakefulness = 30.0
	coffee_int.on_interact_start(player)
	t.assert_true(gs.wakefulness >= 64.5 and not tc.has_bonus_coffee, "Bonus iced coffee healed +35 from desk")

	dm.trip_dp(&"dp1")
	var dp1_int := sv.get_node("GarageDP1/DefenseBreaker/Interact") as Interactable
	dp1_int.on_interact_start(player)
	dp1_int.on_interact_progress(0.80)
	dp1_int.on_interact_cancel()
	t.assert_true(absf(dp1_int.banked_ratio - 0.80) < 0.01, "Panic release preserved 80% lever progress")
	dp1_int._process(1.0)
	t.assert_true(absf(dp1_int.banked_ratio - 0.50) < 0.03, "Lever progress decayed smoothly by 30%/s to 50%")

	gs.shift_active = false
	scene.queue_free()
	await process_frame
	quit(t.finish("test_p6_tactile_props"))
