extends SceneTree

func _initialize() -> void:
	await process_frame
	var dir := DirAccess.open("res://")
	if dir != null:
		dir.make_dir_recursive("qa_artifacts/raw_frames/audit_rooms")
		dir.make_dir_recursive("qa_artifacts/raw_frames/audit_crt_npcs")

	var gs := root.get_node("GameState")
	gs.start_shift(&"standard", 777)
	var scene := (load("res://scenes/apartment_shift.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	await _wait_frames(8)

	var sv := scene.get_node("SubViewportContainer/SubViewport")
	var player := sv.get_node("Player") as PlayerController
	var radar := sv.get_node("SafeRoom/CrtRig/RadarController") as RadarController
	var door := sv.get_node("SafeRoom/IronDoor") as DoorController
	var social := scene.get_node("Systems/SocialDeduction") as SocialDeduction
	var crt_vp := sv.get_node("SafeRoom/CrtRig/DioramaStage/SubViewport") as SubViewport
	var hud := scene.get_node("FxOverlay/HUD") as Control
	var peep_ov := scene.get_node("FxOverlay/PeepholeOverlay") as Control

	# --- 1. Programmatic AABB, Overlap & Texture Resolution Audit ---
	_write_scene_report(sv)

	# --- 2. Room-by-Room Visual Audit (HUD hidden for clean geometry inspection) ---
	hud.visible = false
	player.set_mode(&"WALKING")
	player.set_flashlight(true)

	# 01: SafeRoom overview from back corner
	player.global_position = Vector3(1.3, 0.0, 1.35)
	player.yaw = deg_to_rad(32.0)
	player.pitch = deg_to_rad(-16.0)
	await _wait_frames(5)
	_save("res://qa_artifacts/raw_frames/audit_rooms/01_saferoom_overview.png")

	# 02: Hallway looking toward T-junction
	door.set_door_open(true)
	player.global_position = Vector3(0.0, 0.0, -2.6)
	player.yaw = 0.0
	player.pitch = deg_to_rad(-4.0)
	await _wait_frames(6)
	_save("res://qa_artifacts/raw_frames/audit_rooms/02_hallway_view.png")

	# 03: LobbyLeft full view
	player.global_position = Vector3(-1.4, 0.0, -7.8)
	player.yaw = deg_to_rad(88.0)
	player.pitch = deg_to_rad(-8.0)
	await _wait_frames(5)
	_save("res://qa_artifacts/raw_frames/audit_rooms/03_lobby_left.png")

	# 04: GarageDP1 full view
	player.global_position = Vector3(-3.8, 0.0, -10.2)
	player.yaw = 0.0
	player.pitch = deg_to_rad(-6.0)
	await _wait_frames(5)
	_save("res://qa_artifacts/raw_frames/audit_rooms/04_garage_dp1.png")

	# 05: StairwellDP2 overview from T-junction looking right (+X)
	player.global_position = Vector3(1.6, 0.0, -8.0)
	player.yaw = deg_to_rad(-90.0)
	player.pitch = deg_to_rad(-4.0)
	await _wait_frames(5)
	_save("res://qa_artifacts/raw_frames/audit_rooms/05_stairwell_dp2.png")

	# 06: StairwellDP2 close-up facing DefenseIncense unobstructed
	player.global_position = Vector3(3.4, 0.0, -7.75)
	player.yaw = deg_to_rad(-90.0)
	player.pitch = deg_to_rad(-10.0)
	await _wait_frames(5)
	_save("res://qa_artifacts/raw_frames/audit_rooms/06_stairwell_closeup.png")

	# --- 3. CRT 4 Channels (direct SubViewport capture at 100% clarity) ---
	for ch in range(1, 5):
		radar.set_channel(ch)
		radar.set_frequency(float(radar.target_freqs[ch]))
		await _wait_frames(5)
		var cimg := crt_vp.get_texture().get_image()
		cimg.save_png(ProjectSettings.globalize_path("res://qa_artifacts/raw_frames/audit_crt_npcs/0%d_cam_ch%d.png" % [ch, ch]))

	# --- 4. All 4 NPCs through Peephole ---
	door.set_door_open(false)
	player.global_position = Vector3(0.0, 0.0, -1.2)
	player.set_mode(&"PEEPHOLE")
	if player.camera_rig != null and player.peephole_anchor != null:
		player.camera_rig.global_transform = player.peephole_anchor.global_transform
	hud.visible = false
	for idx in range(4):
		var npc: NpcProfile = social.npcs[idx]
		door.present_case({"npc": npc, "is_real": true, "evidence_ok": true, "doppelganger": false, "rule_violated": false})
		peep_ov.visible = true
		await _wait_frames(12)
		_save("res://qa_artifacts/raw_frames/audit_crt_npcs/0%d_npc_%s.png" % [idx + 5, String(npc.npc_id)])

	print("AUDIT_CAPTURE_ALL_DONE")
	gs.shift_active = false
	scene.queue_free()
	await _wait_frames(2)
	quit(0)


func _write_scene_report(sv: Node) -> void:
	var lines: PackedStringArray = []
	lines.append("=== SCENE GEOMETRY, OVERLAP & TEXEL AUDIT ===")

	var prop_paths: Array[String] = [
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
		"StairwellDP2/StairModule",
		"StairwellDP2/OfudaWall",
		"StairwellDP2/DefenseIncense",
		"Dioramas/DioramaCH1/Moto",
		"Dioramas/DioramaCH3/Rack",
		"Dioramas/DioramaCH3/Bottles",
		"Dioramas/DioramaCH4/Altar",
	]

	var aabbs: Dictionary = {}
	lines.append("\n--- 1. WORLD AABB & GROUNDING ---")
	for p in prop_paths:
		var n := sv.get_node_or_null(p) as Node3D
		if n == null:
			lines.append("MISSING: %s" % p)
			continue
		var box := _compute_world_aabb(n)
		aabbs[p] = box
		var sz := box.size
		var mn := box.position
		var mx := box.end
		var ground_flag := ""
		if mn.y < -0.05:
			ground_flag = " [SUNKEN %.2fm!]" % mn.y
		elif mn.y > 0.15 and not p.contains("Mirror") and not p.contains("Sign") and not p.contains("CrtRig"):
			ground_flag = " [FLOATING +%.2fm!]" % mn.y
		lines.append("%-30s min=(%.2f, %.2f, %.2f) max=(%.2f, %.2f, %.2f) size=(%.2f, %.2f, %.2f)%s" % [
			p, mn.x, mn.y, mn.z, mx.x, mx.y, mx.z, sz.x, sz.y, sz.z, ground_flag
		])

	lines.append("\n--- 2. PAIRWISE PROP OVERLAPS ---")
	var keys := aabbs.keys()
	for i in range(keys.size()):
		for j in range(i + 1, keys.size()):
			var a: AABB = aabbs[keys[i]]
			var b: AABB = aabbs[keys[j]]
			if a.size.length() > 0.01 and b.size.length() > 0.01 and a.intersects(b):
				var inter := a.intersection(b)
				var vol := inter.size.x * inter.size.y * inter.size.z
				if vol > 0.005:
					lines.append("OVERLAP: %s  <-->  %s  (vol=%.3f m3, box=%.2fx%.2fx%.2f)" % [
						keys[i], keys[j], vol, inter.size.x, inter.size.y, inter.size.z
					])

	lines.append("\n--- 3. TEXTURE RESOLUTION / TEXEL DENSITY SPREAD ---")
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
		for c in cur.get_children():
			stk.append(c)
	for k in res_buckets.keys():
		lines.append("  %-20s : %d meshes" % [k, res_buckets[k]])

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
				var corners: Array[Vector3] = [
					xform * local_aabb.position,
					xform * (local_aabb.position + Vector3(local_aabb.size.x, 0, 0)),
					xform * (local_aabb.position + Vector3(0, local_aabb.size.y, 0)),
					xform * (local_aabb.position + Vector3(0, 0, local_aabb.size.z)),
					xform * (local_aabb.position + Vector3(local_aabb.size.x, local_aabb.size.y, 0)),
					xform * (local_aabb.position + Vector3(local_aabb.size.x, 0, local_aabb.size.z)),
					xform * (local_aabb.position + Vector3(0, local_aabb.size.y, local_aabb.size.z)),
					xform * local_aabb.end,
				]
				for c in corners:
					if not has_any:
						combined = AABB(c, Vector3.ZERO)
						has_any = true
					else:
						combined = combined.expand(c)
		for ch in cur.get_children():
			stk.append(ch)
	return combined


func _wait_frames(n: int) -> void:
	for i in range(n):
		await process_frame


func _save(path: String) -> void:
	var img := root.get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(path))
