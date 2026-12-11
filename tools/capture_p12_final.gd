extends SceneTree

const OUT_DIR := "res://qa_artifacts/raw_frames/p12_final"


func _initialize() -> void:
	call_deferred("_run")


func _snap(idx: int, label: String) -> void:
	for _i in range(8):
		await process_frame
	var img := root.get_texture().get_image()
	if img != null:
		img.save_png(ProjectSettings.globalize_path("%s/%02d_%s.png" % [OUT_DIR, idx, label]))


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var gs := root.get_node("GameState")
	var loc := root.get_node("Loc")
	var sd := root.get_node("ShaderDirector")
	sd.fast_test_mode = true

	gs.collected_evidence.clear()
	for eid: StringName in [&"EV_01", &"EV_02", &"EV_04", &"EV_09"]:
		gs.collected_evidence.append(eid)
	gs.start_shift(&"standard", 125)
	gs.in_game_hours = 1.5

	var scene := (load("res://scenes/apartment_shift.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	for _i in range(10):
		await process_frame

	var sv := scene.get_node("SubViewportContainer/SubViewport")
	var player := sv.get_node("Player") as PlayerController
	var door := sv.get_node("SafeRoom/IronDoor") as DoorController
	var social := scene.get_node("Systems/SocialDeduction") as SocialDeduction
	var shelf := sv.get_node_or_null("SafeRoom/EvidenceShelf") as EvidenceShelf3D
	if shelf != null:
		shelf.refresh_collected_items()

	# 1. Peephole view showing visitor clearly lit at Z=-1.08
	var c := social.generate_case(1.5, true, true, false)
	c["is_real"] = true
	c["mimic_type"] = &""
	door.present_case(c)
	door._on_peephole_interacted(player)
	if player.camera_rig != null:
		player.camera_rig.snap_to_target()
		player.camera_rig.update_rig(0.05, 0.0, 0.0, 0.0)
	await _snap(1, "peephole_npc_visible")

	# 2. Boosted Flashlight (4.8 energy, 22m range, 38 deg) shining down the dark corridor + Halation
	player.set_mode(&"WALKING")
	player.pickup_flashlight()
	player.set_flashlight(true)
	player.global_position = Vector3(0.0, 0.0, -3.2)
	player.yaw = 0.0
	player.pitch = deg_to_rad(-4.0)
	if player.camera_rig != null:
		player.camera_rig.snap_to_target()
		player.camera_rig.update_rig(0.05, 0.0, player.pitch, player.yaw)
	await _snap(2, "flashlight_boosted_hall")

	# 3. Refined 1.65px warm-amber outline ONLY on EvidenceShelf frame
	player.set_flashlight(false)
	player.global_position = Vector3(0.18, 0.0, 0.42)
	player.yaw = deg_to_rad(-90.0)
	player.pitch = deg_to_rad(-16.0)
	if player.camera_rig != null:
		player.camera_rig.snap_to_target()
		player.camera_rig.update_rig(0.05, 0.0, player.pitch, player.yaw)
	if shelf != null and shelf.interactable != null:
		shelf.interactable.set_hovered(true)
	await _snap(3, "refined_amber_outline_shelf")
	if shelf != null and shelf.interactable != null:
		shelf.interactable.set_hovered(false)

	scene.queue_free()
	await process_frame
	await process_frame

	# 4. MainMenu Settings showing 4 Audio Sliders + Sens + Gamma
	loc.set_lang(&"vi")
	var mm := (load("res://scenes/main_menu.tscn") as PackedScene).instantiate() as MainMenu
	root.add_child(mm)
	mm.open_settings(true)
	await _snap(4, "settings_4_audio_sliders")

	# 5. Clean 100% Vietnamese MainMenu
	mm.open_settings(false)
	await _snap(5, "clean_vi_menu")

	# 6. Clean 100% English MainMenu
	loc.set_lang(&"en")
	await _snap(6, "clean_en_menu")
	loc.set_lang(&"vi")

	mm.queue_free()
	print("CAPTURE_P12_FINAL_OK")
	quit(0)
