extends SceneTree

func _initialize() -> void:
	await process_frame
	var dir := DirAccess.open("res://")
	if dir != null:
		dir.make_dir_recursive("qa_artifacts/raw_frames/p2_clip")

	var scene := (load("res://scenes/apartment_shift.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame

	var player := scene.get_node("SubViewportContainer/SubViewport/Player") as PlayerController
	var radar := scene.get_node("SubViewportContainer/SubViewport/SafeRoom/CrtRig/RadarController") as RadarController
	var tc := scene.get_node("Systems/TeaCigaretteController") as TeaCigaretteController

	player.set_mode(&"SEATED")
	player.yaw = deg_to_rad(8.0)
	player.pitch = deg_to_rad(-16.0)
	radar.set_channel(1)
	var tf1: float = float(radar.target_freqs[1])

	for f in range(72):
		if f < 24:
			radar.set_frequency(lerpf(tf1 - 15.0, tf1, float(f) / 23.0))
		elif f == 24:
			radar.set_frequency(float(radar.neg_zones[1][0]))
			radar.step(1.6)
		elif f == 44:
			radar.glitch_timer = 0.0
			radar.set_channel(3)
			radar.set_frequency(float(radar.target_freqs[3]))
			tc.smoke_cigarette()
		await process_frame
		var img := root.get_texture().get_image()
		var out := ProjectSettings.globalize_path("res://qa_artifacts/raw_frames/p2_clip/frame_%04d.png" % f)
		img.save_png(out)

	print("RECORD_P2_DONE")
	quit(0)
