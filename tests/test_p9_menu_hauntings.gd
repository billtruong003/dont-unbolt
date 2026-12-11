extends SceneTree


func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()

	var menu := (load("res://scenes/main_menu.tscn") as PackedScene).instantiate() as MainMenu
	root.add_child(menu)
	await process_frame

	# 1. Ceiling Crawler silent crawl across hallway ceiling (zero jumpscare)
	t.assert_true(menu.trigger_haunt(&"ceiling_crawler"), "Ceiling crawler haunting spawned cleanly")
	t.assert_eq(menu.active_haunt, &"ceiling_crawler", "Active haunt is ceiling_crawler")
	var start_x := menu._haunt_node.position.x
	menu._update_menu_hauntings(2.2)
	t.assert_true(menu._haunt_node.position.x > start_x + 0.8, "Ceiling crawler crawls smoothly across ceiling")
	menu._update_menu_hauntings(3.0)
	t.assert_eq(menu.active_haunt, &"", "Ceiling crawler exits cleanly into shadow after crossing")

	# 2. Red Fluorescent Flicker + Eyeless Face Flash (non-jumpscare atmospheric flash)
	t.assert_true(menu.trigger_haunt(&"red_eyeless_flash"), "Red eyeless face flash spawned cleanly")
	menu._update_menu_hauntings(0.10)
	t.assert_true(menu._haunt_node.visible and menu._menu_light.light_color.r > 0.9,
		"Red flicker illuminates eyeless face in crimson light")
	menu._update_menu_hauntings(0.65)
	t.assert_eq(menu.active_haunt, &"", "Eyeless face vanishes completely when green tube stabilizes")

	# 3. Subtle Doorway Peek Silhouette
	t.assert_true(menu.trigger_haunt(&"doorway_peek"), "Doorway peek silhouette spawned cleanly")
	menu._update_menu_hauntings(1.6)
	t.assert_true(menu._haunt_node != null and menu._haunt_node.position.x < 0.45, "Silhouette peeks into hallway view")
	menu._update_menu_hauntings(2.2)
	t.assert_eq(menu.active_haunt, &"", "Doorway peek retreats cleanly into shadows")

	menu.queue_free()
	await process_frame
	quit(t.finish("test_p9_menu_hauntings"))
