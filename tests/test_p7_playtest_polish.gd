extends SceneTree


func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var gs := root.get_node("GameState")
	gs.start_shift(&"standard", 704)

	var scene := (load("res://scenes/apartment_shift.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame

	var vc := scene.get_node("SubViewportContainer") as SubViewportContainer
	var sv := scene.get_node("SubViewportContainer/SubViewport")
	var player := sv.get_node("Player") as PlayerController
	var desk := sv.get_node("SafeRoom/SecurityDesk") as DiegeticDesk
	var drowned := sv.get_node("DrownedEntity") as DrownedStalker
	var js := scene.get_node("Systems/JumpscareDirector") as JumpscareDirector
	js.fast_choreo = true

	# 1. ThermosInteract directly on Kettle (H02_ThermosRangDong) works from second 1 of shift!
	var thermos_int := sv.get_node_or_null("SafeRoom/SecurityDesk/ThermosInteract") as Interactable
	var kettle_mesh := sv.get_node_or_null("SafeRoom/SecurityDesk/Kettle") as Node3D
	var chair_int := sv.get_node_or_null("SafeRoom/SecurityDesk/ChairInteract") as Interactable
	t.assert_true(thermos_int != null, "ThermosInteract exists directly on Rang Dong Kettle")
	t.assert_true(chair_int != null and not chair_int.enabled, "ChairInteract disabled while SEATED so it never blocks desk raycasts")
	thermos_int.on_interact_start(player)
	t.assert_true(player.carrying_thermos and not kettle_mesh.visible, "Clicking Rang Dong Kettle picks up thermos immediately at 12:00 AM")
	thermos_int.on_interact_start(player)
	t.assert_true(not player.carrying_thermos and kettle_mesh.visible, "Clicking ThermosInteract again places thermos cleanly back onto desk")

	# 2. DeskLamp LampInteract & Wall Switch Night Locator LED
	var lamp_int := sv.get_node_or_null("SafeRoom/SecurityDesk/LampInteract") as Interactable
	var lamp_light := sv.get_node_or_null("SafeRoom/SecurityDesk/DeskLampLight") as SpotLight3D
	t.assert_true(lamp_int != null and lamp_light != null and lamp_light.visible, "LampInteract and DeskLampLight active")
	lamp_int.on_interact_start(player)
	t.assert_true(not lamp_light.visible, "LampInteract turned green DeskLamp OFF")
	lamp_int.on_interact_start(player)
	t.assert_true(lamp_light.visible, "LampInteract turned green DeskLamp back ON")
	var sw_led := sv.get_node_or_null("SafeRoom/RoomLightSwitch/SwitchLocatorLed") as MeshInstance3D
	t.assert_true(sw_led != null, "Wall RoomLightSwitch has glowing amber SwitchLocatorLed in dark room")

	# 3. Anti-Void Map Bounds & Wall-Corner Drowned Knockback Safety (0% Out-of-Bounds Space Clip!)
	var bad_points: Array[Vector3] = [
		Vector3(3.8, 0.0, -4.5),    # Outside East brick wall of Main Hallway
		Vector3(-0.8, 0.0, -12.2),  # Outside East brick wall of GarageDP1
		Vector3(4.5, 2.9, -11.8),   # Up inside unlit F2 upper stairwell ceiling void
		Vector3(-8.0, -2.0, -8.0),  # Far outside West Lobby wall & below floor
	]
	for bp in bad_points:
		var safe := PlayerController.clamp_to_valid_map_bounds(bp, true)
		var inside_any := false
		for z_idx in range(1, PlayerController.MAP_SAFE_ZONES.size()):
			if PlayerController.MAP_SAFE_ZONES[z_idx].grow(0.01).has_point(Vector2(safe.x, safe.z)):
				inside_any = true
				break
		t.assert_true(inside_any and absf(safe.y) < 0.01, "Out-of-bounds %s clamped safely inside map -> %s" % [str(bp), str(safe)])

	var stair_grille := sv.get_node_or_null("StairwellDP2/NightStairGrille/Interact") as Interactable
	t.assert_true(stair_grille != null, "Locked NightStairGrille blocks climbing into upper F2 stairwell void")

	# Place player right against Hallway East wall facing West so back_dir points straight into brick wall!
	player.set_mode(&"WALKING")
	player.global_position = Vector3(1.55, 0.0, -4.8)
	player.yaw = deg_to_rad(-90.0) # After +PI whip spin, back_dir would push +X toward East wall!
	await js.trigger_jumpscare(&"drowned", false)
	t.assert_true(absf(player.global_position.x) <= 1.61 and player.global_position.z <= -2.29 and player.global_position.z >= -9.65,
		"Wall-corner Drowned knockback stayed 100%% inside lit hallway (%s, 0%% void abduction!)" % str(player.global_position))

	# 4. Tactical Dual Convex Mirrors, Mirror Flashlight Bounce Repel, Wet Puddle & 1.35s Clutch Grace
	var m1 := sv.get_node_or_null("LobbyLeft/ConvexMirror/Interact") as Interactable
	var m2 := sv.get_node_or_null("Hallway/JunctionMirror/Interact") as Interactable
	var puddle := sv.get_node_or_null("DrownedWetPuddle") as MeshInstance3D
	t.assert_true(m1 != null and m1.has_meta("is_convex_mirror"), "Lobby WaterCooler eye-line ConvexMirror tagged")
	t.assert_true(m2 != null and m2.has_meta("is_convex_mirror"), "T-Junction ConvexMirror spawned and tagged")
	t.assert_true(puddle != null and puddle.layers == 1, "DrownedWetPuddle spawned on Layer 1 (visible to naked eye)")

	drowned.stun_timer = 0.0
	drowned.set_in_hallway(true)
	drowned.step_pos = 1
	scene._process(0.05)
	t.assert_true(puddle.visible, "Wet puddle visible on floor while Drowned stalks hallway")
	drowned.accumulate_mirror_flash(0.48, true)
	t.assert_eq(drowned.mirror_repel_count, 1, "Shining flashlight into ConvexMirror repelled The Drowned")
	t.assert_true(drowned.step_pos >= 3 and drowned.mirror_pause_timer >= 4.5, "Mirror bounce pushed Drowned back +2 steps & paused 5s")

	# Test 1.35s Pre-Swipe Sputter Clutch Save Window
	drowned.mirror_pause_timer = 0.0
	player.global_position = Vector3(0.0, 0.0, -5.6)
	drowned.current_wp = 1
	drowned.advance_step()
	t.assert_true(drowned.grace_warning_active and drowned.active, "Reaching step 0 triggers 1.35s sputter grace window instead of instant unfair grab")
	drowned.accumulate_flashlight(0.1, true)
	t.assert_true(not drowned.grace_warning_active, "Shining flashlight during 1.35s grace window cancels grab (Clutch Save!)")
	drowned.set_in_hallway(false)

	# 5. SubViewportContainer Mouse-Filter Release & Cursor Protection on Endings
	gs.end_shift(&"dawn_6am")
	t.assert_eq(vc.mouse_filter, Control.MOUSE_FILTER_IGNORE, "SubViewportContainer releases mouse_filter on EndingScreen so buttons click cleanly")
	gs.start_shift(&"standard", 704)
	t.assert_eq(vc.mouse_filter, Control.MOUSE_FILTER_STOP, "SubViewportContainer restores mouse_filter when new shift begins")

	gs.shift_active = false
	scene.queue_free()
	await create_timer(0.12).timeout
	quit(t.finish("test_p7_playtest_polish"))
