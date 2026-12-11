extends SceneTree


func _initialize() -> void:
	await process_frame
	var dir := DirAccess.open("res://")
	if dir != null:
		dir.make_dir_recursive("qa_artifacts/raw_frames/p9_menu_haunt")

	var loc := root.get_node("Loc")
	loc.set_lang(&"vi")

	var menu := (load("res://scenes/main_menu.tscn") as PackedScene).instantiate() as MainMenu
	root.add_child(menu)
	await _wait_frames(8)

	# 01: Normal Quiet Menu Hallway
	_save("res://qa_artifacts/raw_frames/p9_menu_haunt/01_normal_menu.png")

	# 02: Ceiling Crawler Silently Crawling Across Hallway Ceiling
	menu.trigger_haunt(&"ceiling_crawler")
	menu._update_menu_hauntings(2.15)
	await _wait_frames(6)
	_save("res://qa_artifacts/raw_frames/p9_menu_haunt/02_ceiling_crawler.png")

	# 03: Red Fluorescent Flicker + Eyeless Hollow-Socket Face Flash!
	menu.trigger_haunt(&"red_eyeless_flash")
	menu._update_menu_hauntings(0.08)
	await _wait_frames(4)
	_save("res://qa_artifacts/raw_frames/p9_menu_haunt/03_red_eyeless_flash.png")

	# 04: Subtle Doorway Peek Silhouette Watching From Shadows
	menu.trigger_haunt(&"doorway_peek")
	menu._update_menu_hauntings(1.6)
	await _wait_frames(6)
	_save("res://qa_artifacts/raw_frames/p9_menu_haunt/04_doorway_peek.png")

	print("CAPTURE_P9_MENU_HAUNT_DONE")
	menu.queue_free()
	await _wait_frames(3)
	quit(0)


func _wait_frames(n: int) -> void:
	for i in range(n):
		await process_frame


func _save(path: String) -> void:
	var img := root.get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(path))
