extends SceneTree

const GameStateScript = preload("res://autoload/GameState.gd")


func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var gs := root.get_node("GameState") as GameStateScript
	gs.difficulty = &"normal"
	gs.start_shift(&"standard", 13002)
	var scene: Node = (load("res://scenes/apartment_shift.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	await process_frame
	var world: Node = scene.get_node("SubViewportContainer/SubViewport")
	var door := world.get_node("SafeRoom/IronDoor") as DoorController
	var desk := world.get_node("SafeRoom/SecurityDesk") as DiegeticDesk
	var altar := world.get_node("StairwellDP2/DefenseIncense/Interact") as Interactable
	var dm := scene.get_node("Systems/DefenseManager") as DefenseManager
	var social := scene.get_node("Systems/SocialDeduction") as SocialDeduction
	var tea := scene.get_node("Systems/TeaCigaretteController") as TeaCigaretteController
	door.bind_deduction(null, social, dm)
	var sticks: Node = desk.get_node("IncenseReserve")
	var fuses: Node = desk.get_node("FuseReserve")
	var coffee := desk.get_node("BonusCoffeeCup") as Node3D

	t.assert_eq(_visible_props(sticks), 3, "Opening reserve shows one three-stick bundle")
	dm.repair_dp(&"dp2")
	t.assert_eq(gs.incense_sticks, 3, "A lit altar consumes no reserve")
	for remaining: int in range(2, -1, -1):
		dm.trip_dp(&"dp2")
		t.assert_true(altar.can_interact(), "An unlit altar can be used while stock remains")
		altar.on_interact_start(null)
		altar.on_interact_complete(null)
		t.assert_true(dm.dp2_on, "Completing the interaction relights the altar")
		t.assert_eq(gs.incense_sticks, remaining, "Relighting consumes exactly one stick")
		t.assert_eq(_visible_props(sticks), remaining, "The desk bundle visibly shrinks by one stick")
	dm.trip_dp(&"dp2")
	t.assert_true(not altar.can_interact(), "An empty reserve hides the relight interaction")
	dm.repair_dp(&"dp2")
	t.assert_true(not dm.dp2_on, "An empty reserve cannot relight the altar through the system API")

	var residents: Array[NpcProfile] = NpcCatalog.get_all_npcs()
	_visit(door, residents[0], false)
	t.assert_eq(gs.incense_sticks, 0, "A rejected resident leaves no incense behind")
	_visit(door, residents[0], true)
	t.assert_eq(gs.incense_sticks, 3, "Letting the incense supplier in grants one bundle")
	t.assert_eq(_visible_props(sticks), 3, "The delivery appears on the desk immediately")
	t.assert_true(not dm.dp2_on and altar.can_interact(), "A delivery supplies relighting without repairing remotely")
	_visit(door, residents[0], true)
	_visit(door, residents[0], true)
	t.assert_eq(gs.incense_sticks, 6, "The desk holds at most two bundles")

	_visit(door, residents[1], true)
	t.assert_eq(_visible_props(fuses), 1, "Admitting the fuse supplier places a spare on the desk")
	dm.trip_dp(&"dp1")
	dm.repair_dp(&"dp1")
	t.assert_eq(_visible_props(fuses), 0, "The next breaker repair uses the spare fuse")
	t.assert_true(dm.dp1_cycle_sec >= 105.0 * 1.45, "The spare fuse extends the breaker service life")
	_visit(door, residents[3], true)
	t.assert_true(tea.has_bonus_coffee and coffee.visible, "The delivery resident leaves usable coffee on the desk")

	gs.start_shift(&"standard", 13003)
	t.assert_eq(_visible_props(sticks), 3, "Starting a shift resets the desk reserve")
	gs.shift_active = false
	scene.queue_free()
	await process_frame
	quit(t.finish("test_p13_incense_economy"))


func _visit(door: DoorController, resident: NpcProfile, accept: bool) -> void:
	door.present_case({"npc": resident, "is_real": true})
	if accept:
		door.accept_active_case()
		door.set_door_open(false)
	else:
		door.reject_active_case()


func _visible_props(parent: Node) -> int:
	var visible: int = 0
	for prop: Node3D in parent.get_children():
		if prop.visible:
			visible += 1
	return visible
