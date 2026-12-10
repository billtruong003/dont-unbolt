extends SceneTree

func _initialize() -> void:
	await process_frame
	var dir := DirAccess.open("res://")
	if dir != null:
		dir.make_dir_recursive("qa_artifacts/raw_frames/p1_clip")

	var scene := (load("res://scenes/apartment_shift.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame

	var player := scene.get_node("SubViewportContainer/SubViewport/Player") as PlayerController
	var door := scene.get_node("SubViewportContainer/SubViewport/SafeRoom/IronDoor") as DoorController
	var hlight := scene.get_node("SubViewportContainer/SubViewport/Hallway/HallwayLighting") as HallwayLighting

	for f in range(72):
		if f < 24:
			player.set_mode(&"SEATED")
			player.yaw = sin(float(f) * 0.14) * 0.45
		elif f == 24:
			door.set_door_open(true)
			player.set_mode(&"WALKING")
			player.set_flashlight(true)
			player.yaw = 0.0
		else:
			var t := float(f - 24) / 48.0
			player.global_position = Vector3(0.0, 0.0, lerpf(0.0, -7.5, t))
			if f == 40 or f == 56:
				hlight._set_lights_off(true)
			elif f == 44 or f == 60:
				hlight._set_lights_off(false)
		await process_frame
		var img := root.get_texture().get_image()
		var out := ProjectSettings.globalize_path("res://qa_artifacts/raw_frames/p1_clip/frame_%04d.png" % f)
		img.save_png(out)

	print("RECORD_P1_DONE")
	quit(0)
