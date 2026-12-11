extends SceneTree


func _initialize() -> void:
	await process_frame
	var dir := DirAccess.open("res://")
	if dir != null:
		dir.make_dir_recursive("qa_artifacts/raw_frames/p10_outline")

	var gs := root.get_node("GameState")
	gs.play_cold_open = false
	gs.start_shift(&"standard", 1001)
	var scene := (load("res://scenes/apartment_shift.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	await _wait_frames(8)

	var sv := scene.get_node("SubViewportContainer/SubViewport")
	var player := sv.get_node("Player") as PlayerController
	var hud := scene.get_node("FxOverlay/HUD") as HudController
	var crt_int := sv.get_node("SafeRoom/CrtRig/TuneInteract") as Interactable
	var thermos_int := sv.get_node("SafeRoom/SecurityDesk/ThermosInteract") as Interactable
	var phone_int := sv.get_node("SafeRoom/SecurityDesk/PhoneInteract") as Interactable
	hud.voice_box.visible = false

	# 01: MinionsArt Smooth Ink Outline on CRT Monitor (no jagged split box corners!)
	player.set_mode(&"SEATED")
	player.yaw = deg_to_rad(6.0)
	player.pitch = deg_to_rad(-16.0)
	if player.camera_rig != null:
		player.camera_rig.snap_to_target()
		player.camera_rig.update_rig(0.05, 0.0, player.pitch, player.yaw)
	crt_int.set_hovered(true)
	await _wait_frames(6)
	_save("res://qa_artifacts/raw_frames/p10_outline/01_minions_crt_ink_outline.png")
	crt_int.set_hovered(false)

	# 02: MinionsArt Smooth Ink Outline on Thermos Kettle + Rotary Phone
	player.yaw = deg_to_rad(-14.0)
	player.pitch = deg_to_rad(-18.0)
	if player.camera_rig != null:
		player.camera_rig.snap_to_target()
		player.camera_rig.update_rig(0.05, 0.0, player.pitch, player.yaw)
	thermos_int.set_hovered(true)
	phone_int.set_hovered(true)
	await _wait_frames(6)
	_save("res://qa_artifacts/raw_frames/p10_outline/02_minions_thermos_phone_outline.png")
	thermos_int.set_hovered(false)
	phone_int.set_hovered(false)

	print("CAPTURE_P10_OUTLINE_DONE")
	gs.shift_active = false
	scene.queue_free()
	await _wait_frames(3)
	quit(0)


func _wait_frames(n: int) -> void:
	for i in range(n):
		await process_frame


func _save(path: String) -> void:
	var img := root.get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(path))
