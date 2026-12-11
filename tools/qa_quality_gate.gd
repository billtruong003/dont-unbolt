extends SceneTree

const OVERLAP_LIMIT_M3: float = 0.02
const FLOAT_LIMIT_M: float = 0.05


func _initialize() -> void:
	await process_frame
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
	hud.visible = false
	var hl := sv.get_node_or_null("Hallway/HallwayLighting")
	if hl != null:
		hl.set_process(false)
		var tl1 := hl.get_node_or_null("TubeLight1") as OmniLight3D
		var tl2 := hl.get_node_or_null("TubeLight2") as OmniLight3D
		if tl1 != null:
			tl1.visible = true
			tl1.light_energy = 1.85
		if tl2 != null:
			tl2.visible = true
			tl2.light_energy = 1.55

	var shell_ok := sv.get_node_or_null("V4GroundShell") != null
	if not shell_ok:
		print("FAIL[SHELL]: missing V4GroundShell")

	var saferoom_ok := shell_ok and _check_zone(sv, "SAFEROOM", [
		{"path": "SafeRoom/SecurityDesk", "grounded": true},
		{"path": "SafeRoom/IronDoor", "grounded": true},
	])
	var lobby_ok := _check_zone(sv, "LOBBY", [
		{"path": "LobbyLeft/Couch", "grounded": true},
		{"path": "LobbyLeft/Mailboxes", "grounded": false, "min_y": 0.6, "max_y": 2.6},
		{"path": "LobbyLeft/Elevator", "grounded": true},
		{"path": "LobbyLeft/WaterCooler", "grounded": true},
		{"path": "LobbyLeft/ConvexMirror", "grounded": false, "min_y": 1.6, "max_y": 2.9},
	])
	var garage_ok := _check_zone(sv, "GARAGE", [
		{"path": "GarageDP1/ElecCabinet", "grounded": true},
		{"path": "GarageDP1/DefenseBreaker", "grounded": true},
		{"path": "GarageDP1/SignHV", "grounded": false, "max_y": 2.85, "min_y": 1.2, "skip_overlap": true},
	])
	var stairwell_ok := _check_zone(sv, "STAIRWELL", [
		{"path": "StairwellDP2/DefenseIncense", "grounded": true},
		{"path": "StairwellDP2/OfudaWall", "grounded": false, "max_y": 2.85, "min_y": 0.6},
	])

	if saferoom_ok:
		print("SAFEROOM_OK")
	if lobby_ok:
		print("LOBBY_OK")
	if garage_ok:
		print("GARAGE_OK")
	if stairwell_ok:
		print("STAIRWELL_OK")
	var map_ok := saferoom_ok and lobby_ok and garage_ok and stairwell_ok
	if map_ok:
		print("MAP_GEOMETRY_PASS")

	var cctv_ok := await _check_cctv(radar, crt_vp, door, social)
	if cctv_ok:
		print("CCTV_QUALITY_PASS")

	var npc_ok := await _check_npcs(player, door, social, peep_ov)
	if npc_ok:
		print("NPC_QUALITY_PASS")

	if map_ok and cctv_ok and npc_ok:
		print("ALL_QUALITY_GATES_PASS")
	print("QA_GATE_REPORT_DONE")

	gs.shift_active = false
	scene.queue_free()
	await _wait_frames(2)
	quit(0)


func _check_zone(sv: Node, zone_name: String, specs: Array[Dictionary]) -> bool:
	var ok := true
	var boxes: Array[Dictionary] = []
	for sp in specs:
		var path: String = str(sp["path"])
		var n := sv.get_node_or_null(path) as Node3D
		if n == null:
			print("FAIL[%s]: missing %s" % [zone_name, path])
			ok = false
			continue
		var box := _world_aabb(n)
		if not bool(sp.get("skip_overlap", false)):
			boxes.append({"path": path, "box": box})
		if bool(sp.get("grounded", false)):
			if absf(box.position.y) > FLOAT_LIMIT_M:
				print("FAIL[%s]: %s ground min.y=%.2f" % [zone_name, path, box.position.y])
				ok = false
		if sp.has("min_y") and box.position.y < float(sp["min_y"]):
			print("FAIL[%s]: %s too low min.y=%.2f" % [zone_name, path, box.position.y])
			ok = false
		if sp.has("max_y") and box.end.y > float(sp["max_y"]):
			print("FAIL[%s]: %s above ceiling max.y=%.2f" % [zone_name, path, box.end.y])
			ok = false

	for i in range(boxes.size()):
		for j in range(i + 1, boxes.size()):
			var a: AABB = boxes[i]["box"]
			var b: AABB = boxes[j]["box"]
			if a.size.length() > 0.01 and b.size.length() > 0.01 and a.intersects(b):
				var inter := a.intersection(b)
				var vol := inter.size.x * inter.size.y * inter.size.z
				if vol > OVERLAP_LIMIT_M3:
					print("FAIL[%s]: overlap %s <-> %s vol=%.3f" % [zone_name, boxes[i]["path"], boxes[j]["path"], vol])
					ok = false
	return ok


func _check_cctv(radar: RadarController, crt_vp: SubViewport, door: DoorController, social: SocialDeduction) -> bool:
	var ok := true
	for ch in range(1, 5):
		radar.set_channel(ch)
		radar.set_frequency(float(radar.target_freqs[ch]))
		await _wait_frames(5)
		var img := crt_vp.get_texture().get_image()
		var stats := _image_brightness_stats(img)
		var void_ratio: float = float(stats["void_ratio"])
		var mean_luma: float = float(stats["mean_luma"])
		print("CCTV[CH-%d]: void_ratio=%.2f mean_luma=%.3f" % [ch, void_ratio, mean_luma])
		if void_ratio > 0.48 or mean_luma < 0.06:
			print("FAIL[CCTV]: CH-%d too dark/void (void=%.2f luma=%.3f)" % [ch, void_ratio, mean_luma])
			ok = false

	radar.set_channel(1)
	radar.set_frequency(float(radar.target_freqs[1]))
	door.present_case({"npc": social.npcs[3], "is_real": true, "evidence_ok": true, "doppelganger": false, "rule_violated": false})
	await _wait_frames(4)
	var img_real := crt_vp.get_texture().get_image()
	door.present_case({"npc": social.npcs[3], "is_real": false, "evidence_ok": false, "doppelganger": false, "rule_violated": false})
	await _wait_frames(4)
	var img_fake := crt_vp.get_texture().get_image()
	var delta := _image_diff(img_real, img_fake)
	print("CCTV[CH-1_EVIDENCE_DELTA]: %.4f" % delta)
	if delta < 0.012:
		print("FAIL[CCTV]: CH-1 real vs fake indistinguishable (delta=%.4f)" % delta)
		ok = false
	door.reject_active_case()
	return ok


func _check_npcs(player: PlayerController, door: DoorController, social: SocialDeduction, peep_ov: Control) -> bool:
	var ok := true
	var npc_actor := door.get_node_or_null("NpcSpot/NpcActor") as NpcActor
	if npc_actor != null:
		npc_actor.hide_npc()
	door.set_door_open(false)
	player.set_mode(&"PEEPHOLE")
	if player.camera_rig != null and player.peephole_anchor != null:
		player.camera_rig.global_transform = player.peephole_anchor.global_transform
	peep_ov.visible = false
	await _wait_frames(8)
	var empty_img := root.get_texture().get_image()

	for idx in range(social.npcs.size()):
		var npc: NpcProfile = social.npcs[idx]
		door.present_case({"npc": npc, "is_real": true, "evidence_ok": true, "doppelganger": false, "rule_violated": false})
		await _wait_frames(6)
		var box := _world_aabb(npc_actor) if npc_actor != null else AABB()
		var shot := root.get_texture().get_image()
		var vis_diff := _image_diff(empty_img, shot)
		var white_ratio := _center_white_blowout_ratio(shot)
		var facing_ok := npc_actor != null and npc_actor.has_method("is_facing_door") and bool(npc_actor.call("is_facing_door"))
		print("NPC[%s]: height=%.2f min_y=%.2f vis_diff=%.4f white_blowout=%.4f facing_door=%s" % [
			String(npc.npc_id), box.size.y, box.position.y, vis_diff, white_ratio, str(facing_ok)
		])
		if box.size.y < 1.35 or box.size.y > 2.15 or absf(box.position.y) > 0.12:
			print("FAIL[NPC]: %s bad scale/grounding h=%.2f y=%.2f" % [String(npc.npc_id), box.size.y, box.position.y])
			ok = false
		if vis_diff < 0.025:
			print("FAIL[NPC]: %s barely visible in peephole (diff=%.4f)" % [String(npc.npc_id), vis_diff])
			ok = false
		if white_ratio > 0.08:
			print("FAIL[NPC]: %s white blowout / untinted bw_c detected (white_ratio=%.4f > 0.08)" % [String(npc.npc_id), white_ratio])
			ok = false
		if not facing_ok:
			print("FAIL[NPC]: %s not confirmed facing door" % String(npc.npc_id))
			ok = false
		door.reject_active_case()
		if npc_actor != null:
			npc_actor.hide_npc()
	return ok


func _center_white_blowout_ratio(img: Image) -> float:
	var w := img.get_width()
	var h := img.get_height()
	var x0 := int(float(w) * 0.36)
	var x1 := int(float(w) * 0.64)
	var y0 := int(float(h) * 0.20)
	var y1 := int(float(h) * 0.88)
	var total := 0
	var blown := 0
	for y in range(y0, y1, 3):
		for x in range(x0, x1, 3):
			var c := img.get_pixel(x, y)
			if c.r > 0.86 and c.g > 0.86 and c.b > 0.86:
				blown += 1
			total += 1
	return float(blown) / maxf(1.0, float(total))


func _image_brightness_stats(img: Image) -> Dictionary:
	var w := img.get_width()
	var h := img.get_height()
	var total := 0
	var void_px := 0
	var sum_luma := 0.0
	for y in range(0, h, 4):
		for x in range(0, w, 4):
			var c := img.get_pixel(x, y)
			var luma := c.r * 0.299 + c.g * 0.587 + c.b * 0.114
			sum_luma += luma
			if luma < 0.03:
				void_px += 1
			total += 1
	return {
		"void_ratio": float(void_px) / maxf(1.0, float(total)),
		"mean_luma": sum_luma / maxf(1.0, float(total)),
	}


func _image_diff(a: Image, b: Image) -> float:
	var w := mini(a.get_width(), b.get_width())
	var h := mini(a.get_height(), b.get_height())
	var sum := 0.0
	var cnt := 0
	for y in range(0, h, 8):
		for x in range(0, w, 8):
			var ca := a.get_pixel(x, y)
			var cb := b.get_pixel(x, y)
			sum += (absf(ca.r - cb.r) + absf(ca.g - cb.g) + absf(ca.b - cb.b)) / 3.0
			cnt += 1
	return sum / maxf(1.0, float(cnt))


func _world_aabb(node: Node3D) -> AABB:
	var has_any := false
	var combined := AABB()
	var stk: Array[Node] = [node]
	while not stk.is_empty():
		var cur: Node = stk.pop_back()
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			if mi.mesh != null and mi.visible:
				var la := mi.mesh.get_aabb()
				var xf := mi.global_transform
				if mi.get_parent() is Skeleton3D:
					var sk := mi.get_parent() as Skeleton3D
					if sk.get_bone_count() > 0:
						xf = xf * sk.get_bone_rest(0)
				for corner in [
					xf * la.position,
					xf * (la.position + Vector3(la.size.x, 0, 0)),
					xf * (la.position + Vector3(0, la.size.y, 0)),
					xf * (la.position + Vector3(0, 0, la.size.z)),
					xf * (la.position + Vector3(la.size.x, la.size.y, 0)),
					xf * (la.position + Vector3(la.size.x, 0, la.size.z)),
					xf * (la.position + Vector3(0, la.size.y, la.size.z)),
					xf * la.end,
				]:
					if not has_any:
						combined = AABB(corner, Vector3.ZERO)
						has_any = true
					else:
						combined = combined.expand(corner)
		for ch in cur.get_children():
			stk.append(ch)
	return combined


func _wait_frames(n: int) -> void:
	for i in range(n):
		await process_frame
