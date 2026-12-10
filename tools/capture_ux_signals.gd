extends SceneTree

func _initialize() -> void:
	await process_frame
	var dir := DirAccess.open("res://")
	if dir != null:
		dir.make_dir_recursive("qa_artifacts/raw_frames/ux_views")

	var gs := root.get_node("GameState")
	gs.start_shift(&"standard", 777)
	var scene := (load("res://scenes/apartment_shift.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	await _wait_frames(12)

	var sv := scene.get_node("SubViewportContainer/SubViewport")
	var player := sv.get_node("Player") as PlayerController
	var radar := sv.get_node("SafeRoom/CrtRig/RadarController") as RadarController
	var door := sv.get_node("SafeRoom/IronDoor") as DoorController
	var social := scene.get_node("Systems/SocialDeduction") as SocialDeduction
	var dm := scene.get_node("Systems/DefenseManager") as DefenseManager
	var ftue := scene.get_node("Systems/FtuePhone") as FtuePhone

	# 1. SafeRoom FTUE Step 1 (Phone ringing + clear Objective + DP1/DP2 LEDs)
	player.set_mode(&"SEATED")
	player.yaw = 0.0
	player.pitch = deg_to_rad(-14.0)
	await _wait_frames(10)
	_save("res://qa_artifacts/raw_frames/ux_views/01_ftue_ringing.png")

	# 2. Main shift: DP1 OFF + Door Knock Active in SafeRoom
	ftue.finish_ftue()
	gs.in_game_hours = 2.0
	dm.trip_dp(&"dp1")
	door.present_case({"npc": social.npcs[3], "is_real": true, "evidence_ok": true, "doppelganger": false, "rule_violated": false})
	radar.set_channel(1)
	radar.set_frequency(float(radar.target_freqs[1]))
	await _wait_frames(18)
	_save("res://qa_artifacts/raw_frames/ux_views/02_dp1_off_saferoom.png")

	# 3. Hallway T-Junction during DP1 OFF (dim emergency light + directional sign)
	player.set_mode(&"WALKING")
	player.set_flashlight(true)
	player.global_position = Vector3(0.0, 0.0, -4.4)
	player.yaw = 0.0
	player.pitch = deg_to_rad(2.0)
	await _wait_frames(10)
	_save("res://qa_artifacts/raw_frames/ux_views/03_hallway_dp1_off.png")

	# 4. Garage DefenseBreaker DP1 OFF (sparks + red beacon + flipped lever + sign)
	player.global_position = Vector3(-3.8, 0.0, -11.4)
	player.yaw = 0.0
	player.pitch = deg_to_rad(-4.0)
	await _wait_frames(12)
	_save("res://qa_artifacts/raw_frames/ux_views/04_garage_dp1_sparks.png")

	print("CAPTURE_UX_DONE")
	quit(0)


func _wait_frames(n: int) -> void:
	for i in range(n):
		await process_frame


func _save(path: String) -> void:
	var img := root.get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(path))
