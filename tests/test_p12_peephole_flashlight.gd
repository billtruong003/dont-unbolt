extends SceneTree

var _failed: int = 0
var _passed: int = 0


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("ASSERT FAILED: " + msg)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var gs := root.get_node("GameState")
	gs.start_shift(&"standard", 121)
	var scene := (load("res://scenes/apartment_shift.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame

	var sv := scene.get_node("SubViewportContainer/SubViewport")
	var player := sv.get_node("Player") as PlayerController
	var door := sv.get_node("SafeRoom/IronDoor") as DoorController
	var npc_actor := sv.get_node("SafeRoom/IronDoor/NpcSpot/NpcActor") as NpcActor
	var npc_spot := door.get_npc_spot()
	var face_light := door.get_node("PeepholeFaceLight") as OmniLight3D

	# 1. Peephole framing & lighting
	_assert(npc_spot.position.z <= -1.0, "NpcSpot pushed back for clean peephole framing: %.2f" % npc_spot.position.z)
	_assert(face_light.light_energy >= 1.8, "PeepholeFaceLight boosted >= 1.8: %.2f" % face_light.light_energy)

	# 2. Visitor visible when looking through Peephole
	var social := scene.get_node("Systems/SocialDeduction") as SocialDeduction
	var case_d := social.generate_case(1.5, true, true, false)
	door.present_case(case_d)
	_assert(npc_actor.visible, "NpcActor visible immediately on door knock")
	npc_actor.visible = false # simulate edge-case desync
	door._on_peephole_interacted(player)
	_assert(npc_actor.visible and player.mode == &"PEEPHOLE", "Peephole safety re-sync ensures NPC is 100% visible")

	# 3. Flashlight brightness & range boosted
	_assert(player.flashlight_spot.light_energy >= 4.5, "Flashlight energy >= 4.5: %.2f" % player.flashlight_spot.light_energy)
	_assert(player.flashlight_spot.spot_range >= 20.0, "Flashlight range >= 20m: %.2f" % player.flashlight_spot.spot_range)
	_assert(player.flashlight_spot.spot_angle >= 36.0, "Flashlight beam angle >= 36 deg: %.1f" % player.flashlight_spot.spot_angle)

	scene.queue_free()
	if _failed == 0:
		print("PASS: test_p12_peephole_flashlight (%d assertions)" % _passed)
		quit(0)
	else:
		print("FAIL: test_p12_peephole_flashlight (%d failed, %d passed)" % [_failed, _passed])
		quit(1)
