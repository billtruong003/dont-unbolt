extends SceneTree


func _initialize() -> void:
	await process_frame
	var dir := DirAccess.open("res://")
	if dir != null:
		dir.make_dir_recursive("qa_artifacts/raw_frames/p7_polish")

	var gs := root.get_node("GameState")
	gs.start_shift(&"standard", 777)
	var scene := (load("res://scenes/apartment_shift.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	await _wait_frames(8)

	var sv := scene.get_node("SubViewportContainer/SubViewport")
	var player := sv.get_node("Player") as PlayerController
	var desk := sv.get_node("SafeRoom/SecurityDesk") as DiegeticDesk
	var door := sv.get_node("SafeRoom/IronDoor") as DoorController
	var fl_int := sv.get_node("SafeRoom/SecurityDesk/FlashlightInteract") as Interactable
	var sw_int := sv.get_node("SafeRoom/RoomLightSwitch/Interact") as Interactable
	var lamp_int := sv.get_node("SafeRoom/SecurityDesk/LampInteract") as Interactable
	var drowned := sv.get_node("DrownedEntity") as DrownedStalker
	var hud := scene.get_node("FxOverlay/HUD") as HudController

	# 01: Seated aiming directly at Rang Dong Kettle showing live ThermosInteract prompt!
	hud.voice_box.visible = false
	player.set_mode(&"SEATED")
	player.yaw = deg_to_rad(-34.0)
	player.pitch = deg_to_rad(-11.0)
	if player.camera_rig != null:
		player.camera_rig.snap_to_target()
		player.camera_rig.update_rig(0.05, 0.0, player.pitch, player.yaw)
	player._physics_process(0.033)
	await _wait_frames(6)
	_save("res://qa_artifacts/raw_frames/p7_polish/01_thermos_interact_prompt.png")

	# 02: Dark SafeRoom (both Ceiling Light & Green DeskLamp toggled OFF) showing glowing amber SwitchLocatorLed!
	fl_int.on_interact_start(player)
	sw_int.on_interact_start(player)
	lamp_int.on_interact_start(player)
	hud.voice_box.visible = false
	player.set_mode(&"WALKING")
	player.set_flashlight(false)
	player.global_position = Vector3(-0.62, 0.0, -0.92)
	player.yaw = deg_to_rad(12.0)
	player.pitch = deg_to_rad(2.0)
	if player.camera_rig != null:
		player.camera_rig.snap_to_target()
		player.camera_rig.update_rig(0.05, 0.0, player.pitch, player.yaw)
	player._physics_process(0.033)
	await _wait_frames(6)
	_save("res://qa_artifacts/raw_frames/p7_polish/02_dark_room_switch_led.png")
	sw_int.on_interact_start(player)
	lamp_int.on_interact_start(player)

	# 03: Walking down Main Hallway: T-Junction ConvexMirror dead-ahead reflecting Drowned + Layer-1 WetPuddle!
	door.set_door_open(false)
	hud.voice_box.visible = false
	player.set_flashlight(true)
	player.global_position = Vector3(0.20, 0.0, -6.35)
	player.yaw = deg_to_rad(-8.0)
	player.pitch = deg_to_rad(-9.0)
	drowned.set_in_hallway(true)
	drowned.global_position = Vector3(0.15, 0.0, -7.85)
	drowned._face_target(Vector3(0.55, 0.0, -9.28))
	drowned.step_pos = 2
	if player.camera_rig != null:
		player.camera_rig.snap_to_target()
		player.camera_rig.update_rig(0.05, 0.0, player.pitch, player.yaw)
	scene._process(0.05)
	await _wait_frames(8)
	_save("res://qa_artifacts/raw_frames/p7_polish/03_tjunction_mirror_and_puddle.png")

	# 04: Standing at WaterCooler: Eye-Line ConvexMirror right above WaterCooler showing Drowned clearly + cyan danger rim!
	drowned.global_position = Vector3(-1.45, 0.0, -8.05)
	drowned._face_target(Vector3(-2.12, 0.0, -9.02))
	drowned.step_pos = 1
	drowned.mirror_glare_flash = 0.0
	player.set_flashlight(false)
	player.set_carrying_thermos(true)
	player.global_position = Vector3(-3.08, 0.0, -8.78)
	player.yaw = deg_to_rad(-40.0)
	player.pitch = deg_to_rad(10.0)
	if player.camera_rig != null:
		player.camera_rig.snap_to_target()
		player.camera_rig.update_rig(0.05, 0.0, player.pitch, player.yaw)
	scene._process(0.05)
	await _wait_frames(8)
	_save("res://qa_artifacts/raw_frames/p7_polish/04_watercooler_eyeline_mirror.png")

	# 05: Active Mirror Flashlight Bounce Repel (diagonal golden specular flare + Drowned pushed back!)
	player.set_flashlight(true)
	drowned.recoil_from_mirror_flash()
	scene._process(0.02)
	for _i in range(24):
		hud.voice_box._process(0.04)
		await process_frame
	_save("res://qa_artifacts/raw_frames/p7_polish/05_mirror_flashlight_bounce.png")
	drowned.set_in_hallway(false)
	hud.voice_box.visible = false

	# 06: Locked NightStairGrille blocking upward F2 Staircase void!
	player.set_carrying_thermos(false)
	player.global_position = Vector3(3.05, 0.0, -8.15)
	player.yaw = 0.0
	player.pitch = deg_to_rad(-2.0)
	if player.camera_rig != null:
		player.camera_rig.snap_to_target()
		player.camera_rig.update_rig(0.05, 0.0, player.pitch, player.yaw)
	player._physics_process(0.033)
	await _wait_frames(6)
	_save("res://qa_artifacts/raw_frames/p7_polish/06_locked_night_stair_grille.png")

	print("CAPTURE_P7_POLISH_DONE")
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
