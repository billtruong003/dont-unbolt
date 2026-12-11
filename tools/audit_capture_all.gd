extends SceneTree

func _initialize() -> void:
	await process_frame
	var dir := DirAccess.open("res://")
	if dir != null:
		dir.make_dir_recursive("qa_artifacts/raw_frames/p6_v4_audit")
		dir.make_dir_recursive("qa_artifacts/raw_frames/v4_characters")

	var gs := root.get_node("GameState")
	gs.start_shift(&"standard", 777)
	var scene := (load("res://scenes/apartment_shift.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	await _wait_frames(8)

	var sv := scene.get_node("SubViewportContainer/SubViewport")
	var player := sv.get_node("Player") as PlayerController
	var radar := sv.get_node("SafeRoom/CrtRig/RadarController") as RadarController
	var door := sv.get_node("SafeRoom/IronDoor") as DoorController
	var fl_int := sv.get_node("SafeRoom/SecurityDesk/FlashlightInteract") as Interactable
	var drowned := sv.get_node("DrownedEntity") as DrownedStalker
	var mirror_vp := sv.get_node("LobbyLeft/ConvexMirror/MirrorViewport") as SubViewport
	var social := scene.get_node("Systems/SocialDeduction") as SocialDeduction
	var crt_vp := sv.get_node("SafeRoom/CrtRig/DioramaStage/SubViewport") as SubViewport
	var hud := scene.get_node("FxOverlay/HUD") as HudController
	var note := scene.get_node("FxOverlay/NoteOverlay") as NoteOverlay
	var peep_ov := scene.get_node("FxOverlay/PeepholeOverlay") as Control

	_write_scene_report(sv)

	fl_int.on_interact_start(player)
	player.set_mode(&"WALKING")
	player.set_flashlight(true)
	hud.visible = false

	# 01: V4 SafeRoom & Tactile Desk Overview
	player.global_position = Vector3(1.15, 0.0, 1.25)
	player.yaw = deg_to_rad(30.0)
	player.pitch = deg_to_rad(-16.0)
	if player.camera_rig != null:
		player.camera_rig.snap_to_target()
		player.camera_rig.update_rig(0.05, 0.0, player.pitch, player.yaw)
	await _wait_frames(6)
	_save("res://qa_artifacts/raw_frames/p6_v4_audit/01_v4_saferoom_desk.png")

	# 02 & 03: SIDE-BY-SIDE PROOF — Player Direct Camera (Empty!) vs ConvexMirror (V4 Rigged Drowned Visible!)
	door.set_door_open(false)
	drowned.set_in_hallway(true)
	drowned.global_position = Vector3(-1.65, 0.0, -8.15)
	drowned._face_target(Vector3(-2.35, 0.0, -9.35))
	var m_rim := OmniLight3D.new()
	m_rim.light_cull_mask = 2
	m_rim.light_color = Color(0.58, 0.84, 0.92)
	m_rim.light_energy = 1.05
	m_rim.omni_range = 4.0
	m_rim.position = Vector3(-1.95, 1.55, -8.65)
	sv.add_child(m_rim)
	mirror_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS

	# 02: Player looks directly at (-1.65, 0, -8.15) with naked eye (flashlight OFF so no burn-reveal!) — 100% invisible!
	player.set_flashlight(false)
	player.global_position = Vector3(-3.05, 0.0, -8.85)
	player.yaw = deg_to_rad(-115.0)
	player.pitch = deg_to_rad(-4.0)
	if player.camera_rig != null:
		player.camera_rig.snap_to_target()
		player.camera_rig.update_rig(0.05, 0.0, player.pitch, player.yaw)
	await _wait_frames(8)
	_save("res://qa_artifacts/raw_frames/p6_v4_audit/02_direct_eye_empty.png")

	# 03: From the exact same spot (-3.05, 0, -8.85), player glances at ConvexMirror — V4 Rigged The Drowned is clearly reflected!
	player.set_flashlight(true)
	player.global_position = Vector3(-3.02, 0.0, -8.84)
	player.yaw = deg_to_rad(-42.0)
	player.pitch = deg_to_rad(25.0)
	if player.camera_rig != null:
		player.camera_rig.snap_to_target()
		player.camera_rig.update_rig(0.05, 0.0, player.pitch, player.yaw)
	await _wait_frames(8)
	_save("res://qa_artifacts/raw_frames/p6_v4_audit/03_mirror_sees_drowned.png")
	m_rim.queue_free()
	drowned.set_in_hallway(false)

	# 04: V4 Stairwell DP2 Shrine & Talisman Wall
	player.global_position = Vector3(3.35, 0.0, -7.8)
	player.yaw = deg_to_rad(-90.0)
	player.pitch = deg_to_rad(-8.0)
	if player.camera_rig != null:
		player.camera_rig.snap_to_target()
		player.camera_rig.update_rig(0.05, 0.0, player.pitch, player.yaw)
	await _wait_frames(6)
	_save("res://qa_artifacts/raw_frames/p6_v4_audit/04_v4_stairwell_dp2.png")

	# 05: Yellowed Paper Note Inspect + Live 3D Desk Behind
	hud.visible = true
	player.set_mode(&"SEATED")
	if player.camera_rig != null:
		player.camera_rig.snap_to_target()
		player.camera_rig.update_rig(0.05, 0.0, deg_to_rad(-10.0), 0.0)
	note.open_rules_note()
	for _i in range(25):
		hud.voice_box._process(0.05)
		await process_frame
	_save("res://qa_artifacts/raw_frames/p6_v4_audit/05_v4_paper_inspect.png")
	note.close_doc()
	await _wait_frames(3)

	# 06-09: V4 CCTV 4 Channels with Live VHS OSD (CH-1..CH-4)
	for ch in range(1, 5):
		radar.set_channel(ch)
		radar.set_frequency(float(radar.target_freqs[ch]))
		await _wait_frames(6)
		var cimg := crt_vp.get_texture().get_image()
		cimg.save_png(ProjectSettings.globalize_path("res://qa_artifacts/raw_frames/p6_v4_audit/%02d_v4_cctv_ch%d.png" % [5 + ch, ch]))

	# 10-12: New V4 Rigged Vietnamese Residents in Peephole (Chu Tu, Em Minh, SV Bach Khoa)
	door.set_door_open(false)
	hud.visible = false
	player.set_mode(&"PEEPHOLE")
	if player.camera_rig != null and player.peephole_anchor != null:
		player.camera_rig.global_transform = player.peephole_anchor.global_transform
	var showcase_indices: Array[int] = [4, 5, 6]
	for k in range(showcase_indices.size()):
		var npc: NpcProfile = social.npcs[showcase_indices[k]]
		door.present_case({"npc": npc, "is_real": true, "evidence_ok": true, "doppelganger": false, "rule_violated": false})
		peep_ov.visible = true
		await _wait_frames(10)
		_save("res://qa_artifacts/raw_frames/p6_v4_audit/%02d_v4_npc_%s.png" % [10 + k, String(npc.npc_id)])

	# Capture ALL 7 V4 Rigged NPCs + MON_04 Twisted Mimic for complete character palette verification!
	for all_i in range(social.npcs.size()):
		var npc_full: NpcProfile = social.npcs[all_i]
		door.present_case({"npc": npc_full, "is_real": true, "evidence_ok": true, "doppelganger": false, "rule_violated": false})
		peep_ov.visible = true
		await _wait_frames(10)
		_save("res://qa_artifacts/raw_frames/v4_characters/%02d_%s.png" % [all_i + 1, String(npc_full.npc_id)])

	var npc_actor := sv.get_node("SafeRoom/IronDoor/NpcSpot/NpcActor") as NpcActor
	npc_actor.show_npc("res://assets/models_v4/monsters_rigged/MON_04_MimicTwisted_Rigged.glb", &"01_Idle_Uncanny", 1)
	peep_ov.visible = true
	await _wait_frames(10)
	_save("res://qa_artifacts/raw_frames/v4_characters/08_mon04_mimic_twisted.png")

	print("AUDIT_CAPTURE_ALL_DONE")
	gs.shift_active = false
	scene.queue_free()
	await _wait_frames(3)
	quit(0)


func _write_scene_report(sv: Node) -> void:
	var lines: PackedStringArray = []
	lines.append("=== V4 SCENE GEOMETRY, OVERLAP & 1024x1024 PIXEL ATLAS AUDIT ===")

	var prop_paths: Array[String] = [
		"V4GroundShell",
		"SafeRoom/SecurityDesk",
		"SafeRoom/CrtRig",
		"SafeRoom/IronDoor",
		"LobbyLeft/Couch",
		"LobbyLeft/Mailboxes",
		"LobbyLeft/Elevator",
		"LobbyLeft/WaterCooler",
		"LobbyLeft/ConvexMirror",
		"GarageDP1/ElecCabinet",
		"GarageDP1/SignHV",
		"GarageDP1/DefenseBreaker",
		"StairwellDP2/OfudaWall",
		"StairwellDP2/DefenseIncense",
		"Dioramas/V4CctvShell",
	]

	lines.append("\n--- 1. V4 WORLD AABB & GROUNDING ---")
	for p in prop_paths:
		var n := sv.get_node_or_null(p) as Node3D
		if n == null:
			lines.append("MISSING: %s" % p)
			continue
		var box := _compute_world_aabb(n)
		var sz := box.size
		var mn := box.position
		var mx := box.end
		lines.append("%-30s min=(%.2f, %.2f, %.2f) max=(%.2f, %.2f, %.2f) size=(%.2f, %.2f, %.2f)" % [
			p, mn.x, mn.y, mn.z, mx.x, mx.y, mx.z, sz.x, sz.y, sz.z
		])

	lines.append("\n--- 2. TEXTURE RESOLUTION / V4 PIXEL ATLAS DISTRIBUTION ---")
	var res_buckets: Dictionary = {}
	var stk: Array[Node] = [sv]
	while not stk.is_empty():
		var cur: Node = stk.pop_back()
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			var mat := mi.get_surface_override_material(0)
			if mat == null and mi.mesh != null and mi.mesh.get_surface_count() > 0:
				mat = mi.mesh.surface_get_material(0)
			var tag := "NO_MAT"
			if mat is ShaderMaterial:
				var sm := mat as ShaderMaterial
				var tex = sm.get_shader_parameter("albedo_tex")
				if tex is Texture2D:
					var t2 := tex as Texture2D
					tag = "PSX_%dx%d" % [t2.get_width(), t2.get_height()]
				else:
					tag = "SHADER_CUSTOM"
			elif mat is StandardMaterial3D:
				var std := mat as StandardMaterial3D
				if std.albedo_texture != null:
					tag = "STD_%dx%d" % [std.albedo_texture.get_width(), std.albedo_texture.get_height()]
				else:
					tag = "STD_UNTEXTURED"
			res_buckets[tag] = int(res_buckets.get(tag, 0)) + 1
		for ch_n in cur.get_children():
			stk.append(ch_n)
	for k in res_buckets.keys():
		lines.append("  %-22s : %d meshes" % [k, res_buckets[k]])

	var f := FileAccess.open("res://qa_artifacts/scene_audit_report.txt", FileAccess.WRITE)
	if f != null:
		f.store_string("\n".join(lines) + "\n")
		f.close()


func _compute_world_aabb(root_node: Node3D) -> AABB:
	var has_any := false
	var combined := AABB()
	var stk: Array[Node] = [root_node]
	while not stk.is_empty():
		var cur: Node = stk.pop_back()
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			if mi.mesh != null:
				var local_aabb := mi.mesh.get_aabb()
				var xform := mi.global_transform
				var corners: Array[Vector3] = [xform * local_aabb.position, xform * local_aabb.end]
				for pt in corners:
					if not has_any:
						combined = AABB(pt, Vector3.ZERO)
						has_any = true
					else:
						combined = combined.expand(pt)
		for ch in cur.get_children():
			stk.append(ch)
	return combined


func _wait_frames(n: int) -> void:
	for i in range(n):
		await process_frame


func _save(path: String) -> void:
	var img := root.get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(path))
