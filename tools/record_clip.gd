extends SceneTree

func _initialize() -> void:
	await process_frame
	var dir := DirAccess.open("res://")
	if dir != null:
		dir.make_dir_recursive("qa_artifacts/raw_frames/p3_clip")

	var scene := (load("res://scenes/apartment_shift.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame

	var sv := scene.get_node("SubViewportContainer/SubViewport")
	var player := sv.get_node("Player") as PlayerController
	var door := sv.get_node("SafeRoom/IronDoor") as DoorController
	var social := scene.get_node("Systems/SocialDeduction") as SocialDeduction
	var drowned := sv.get_node("DrownedEntity") as DrownedStalker
	var hlight := sv.get_node("Hallway/HallwayLighting") as HallwayLighting
	var mirror_vp := sv.get_node("LobbyLeft/ConvexMirror/MirrorViewport") as SubViewport

	door.present_case({"npc": social.npcs[3], "is_real": true, "evidence_ok": true, "doppelganger": false, "rule_violated": false})

	for f in range(72):
		if f == 0:
			player.set_mode(&"PEEPHOLE")
		elif f == 20:
			player.set_mode(&"WALKING")
			player.set_flashlight(true)
			drowned.set_in_hallway(true)
			mirror_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			player.global_position = Vector3(-2.4, 0.0, -8.2)
			player.yaw = deg_to_rad(-18.0)
			player.pitch = deg_to_rad(14.0)
		elif f == 32 or f == 44 or f == 56:
			hlight._set_lights_off(true)
		elif f == 35 or f == 47 or f == 59:
			hlight._set_lights_off(false)
		await process_frame
		var img := root.get_texture().get_image()
		var out := ProjectSettings.globalize_path("res://qa_artifacts/raw_frames/p3_clip/frame_%04d.png" % f)
		img.save_png(out)

	print("RECORD_P3_DONE")
	quit(0)
