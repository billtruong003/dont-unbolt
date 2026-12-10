extends SceneTree

func _initialize() -> void:
	await process_frame
	var dir := DirAccess.open("res://")
	if dir != null:
		dir.make_dir_recursive("qa_artifacts/raw_frames/p1_views")

	var scene := (load("res://scenes/apartment_shift.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame

	var player := scene.get_node("SubViewportContainer/SubViewport/Player") as PlayerController
	var rig := player.camera_rig

	# 1. SafeRoom Desk
	player.set_mode(&"SEATED")
	player.yaw = 0.0
	player.pitch = deg_to_rad(-18.0)
	await _wait_frames(3)
	_save("res://qa_artifacts/raw_frames/p1_views/01_saferoom_desk.png")

	# 2. Hallway Dark
	player.set_mode(&"WALKING")
	player.global_position = Vector3(0.0, 0.0, -2.6)
	player.yaw = 0.0
	player.pitch = -0.05
	player.set_flashlight(true)
	await _wait_frames(4)
	_save("res://qa_artifacts/raw_frames/p1_views/02_hallway_dark.png")

	# 3. Lobby Left
	player.global_position = Vector3(-1.8, 0.0, -8.0)
	player.yaw = deg_to_rad(90.0)
	await _wait_frames(4)
	_save("res://qa_artifacts/raw_frames/p1_views/03_lobby_left.png")

	# 4. Garage DP1
	player.global_position = Vector3(-4.0, 0.0, -9.5)
	player.yaw = 0.0
	await _wait_frames(4)
	_save("res://qa_artifacts/raw_frames/p1_views/04_garage_dp1.png")

	# 5. Stairwell DP2
	player.global_position = Vector3(1.6, 0.0, -8.0)
	player.yaw = deg_to_rad(-90.0)
	await _wait_frames(4)
	_save("res://qa_artifacts/raw_frames/p1_views/05_stairwell_dp2.png")

	# 6. F1 Debug Panel in SafeRoom
	player.set_flashlight(false)
	player.global_position = Vector3(0.0, 0.0, 0.25)
	player.yaw = 0.0
	player.pitch = deg_to_rad(-18.0)
	player.set_mode(&"SEATED")
	var sd := root.get_node_or_null("ShaderDirector")
	if sd != null:
		sd.toggle_debug_panel()
	await _wait_frames(4)
	_save("res://qa_artifacts/raw_frames/p1_views/06_f1_debug_panel.png")

	print("CAPTURE_P1_DONE")
	quit(0)


func _wait_frames(n: int) -> void:
	for i in range(n):
		await process_frame


func _save(path: String) -> void:
	var img := root.get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(path))
