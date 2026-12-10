extends SceneTree

func _initialize() -> void:
	await process_frame
	var dir := DirAccess.open("res://")
	if dir != null:
		dir.make_dir_recursive("qa_artifacts/raw_frames/p2_views")

	var scene := (load("res://scenes/apartment_shift.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame

	var player := scene.get_node("SubViewportContainer/SubViewport/Player") as PlayerController
	var radar := scene.get_node("SubViewportContainer/SubViewport/SafeRoom/CrtRig/RadarController") as RadarController
	var dm := scene.get_node("Systems/DefenseManager") as DefenseManager
	var tc := scene.get_node("Systems/TeaCigaretteController") as TeaCigaretteController

	# 1. CRT CH-1 Clear
	player.set_mode(&"SEATED")
	player.yaw = deg_to_rad(8.0)
	player.pitch = deg_to_rad(-16.0)
	radar.set_channel(1)
	radar.set_frequency(float(radar.target_freqs[1]))
	await _wait_frames(5)
	_save("res://qa_artifacts/raw_frames/p2_views/01_crt_ch1_clear.png")

	# 2. CRT Negative Coord Red Glitch
	radar.set_frequency(float(radar.neg_zones[1][0]))
	radar.step(1.6)
	await _wait_frames(5)
	_save("res://qa_artifacts/raw_frames/p2_views/02_crt_neg_red.png")

	# 3. Cigarette Smoke Obscure
	radar.glitch_timer = 0.0
	radar.set_channel(3)
	radar.set_frequency(float(radar.target_freqs[3]))
	tc.smoke_cigarette()
	await _wait_frames(5)
	_save("res://qa_artifacts/raw_frames/p2_views/03_cig_smoke.png")

	# 4. Water Cooler Lobby
	tc.smoke_timer = 0.0
	tc.step(0.1)
	player.set_mode(&"WALKING")
	player.set_flashlight(true)
	player.global_position = Vector3(-2.6, 0.0, -7.2)
	player.yaw = deg_to_rad(5.0)
	player.pitch = deg_to_rad(-10.0)
	await _wait_frames(5)
	_save("res://qa_artifacts/raw_frames/p2_views/04_water_cooler.png")

	# 5. DP1 Breaker Tripped + HUD Alert
	dm.trip_dp(&"dp1")
	player.global_position = Vector3(-3.8, 0.0, -11.4)
	player.yaw = 0.0
	await _wait_frames(5)
	_save("res://qa_artifacts/raw_frames/p2_views/05_dp1_breaker.png")

	# 6. DP2 Incense Shrine
	player.global_position = Vector3(2.8, 0.0, -7.1)
	player.yaw = deg_to_rad(-90.0)
	await _wait_frames(5)
	_save("res://qa_artifacts/raw_frames/p2_views/06_dp2_incense.png")

	print("CAPTURE_P2_DONE")
	quit(0)


func _wait_frames(n: int) -> void:
	for i in range(n):
		await process_frame


func _save(path: String) -> void:
	var img := root.get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(path))
