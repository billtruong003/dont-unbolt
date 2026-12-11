class_name JumpscareDirector
extends Node3D

const ENTITY_MODELS := {
	&"glitch": "res://assets/models_v4/monsters_rigged/MON_02_CrawlerAnomaly_Rigged.glb",
	&"sleeper": "res://assets/models_v4/monsters_rigged/MON_03_ShrineKeeper_Rigged.glb",
	&"drowned": "res://assets/models_v4/monsters_rigged/MON_01_TheDrowned_Rigged.glb",
	&"mimic": "res://assets/models_v4/monsters_rigged/MON_04_MimicTwisted_Rigged.glb",
	&"shrine_keeper": "res://assets/models_v4/monsters_rigged/MON_03_ShrineKeeper_Rigged.glb",
}

const VARIANT_DECKS := {
	&"mimic": [&"mimic_uncanny_walkin", &"mimic_false_relief", &"mimic_peephole_smash", &"mimic_under_desk"],
	&"glitch": [&"glitch_ceiling_drop", &"glitch_crt_glass_grab", &"glitch_fake_blackout"],
	&"shrine_keeper": [&"keeper_3strobe_drop", &"keeper_iron_door_pry", &"keeper_blindside_whip"],
	&"sleeper": [&"sleeper_ear_whisper", &"sleeper_floor_paralysis"],
	&"drowned": [&"drowned_ankle_drag", &"drowned_whip_slam"],
}

var fast_choreo: bool = false
var last_scare_id: StringName = &""
var last_variant_id: StringName = &""
var last_scare_beats: int = 0
var last_key_light_energy: float = 0.0
var last_uplight_y: float = 0.0
var last_fov_crunch: float = 72.0
var last_anim_played: StringName = &""
var last_knockback_applied: float = 0.0
var last_floor_pin_y: float = -1.0
var last_gaze_triggered: bool = false
var last_clean_eye_contact_sec: float = 0.0
var last_physical_lunge_frames: int = 0
var last_smash_cut_black: bool = false

var _player: PlayerController = null
var _social: SocialDeduction = null
var _dm: DefenseManager = null
var _world_root: Node = null
var _crt_rig: Node3D = null
var _door: DoorController = null
var _desk: Node3D = null
var _radar: RadarController = null
var _busy: bool = false
var _stage_pivot: Node3D = null
var _saved_fov: float = 72.0
var _local_decks: Dictionary = {}
var _rng := RandomNumberGenerator.new()


func bind_refs(player: PlayerController, social: SocialDeduction, dm: DefenseManager) -> void:
	_player = player
	_social = social
	_dm = dm
	if _player != null and _player.get_parent() != null:
		_world_root = _player.get_parent()


func bind_world_refs(crt_rig: Node3D, door: DoorController, desk: Node3D, radar: RadarController) -> void:
	_crt_rig = crt_rig
	_door = door
	_desk = desk
	_radar = radar


func is_busy() -> bool:
	return _busy


func _ready() -> void:
	_rng.randomize()
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.jumpscare_requested.connect(trigger_jumpscare)
		eb.negative_coord_triggered.connect(func(_ch: int) -> void:
			var gs := get_node_or_null("/root/GameState")
			if not _busy and gs != null and gs.shift_active and not gs.shift_ended_flag:
				trigger_jumpscare(&"glitch", false)
		)


func draw_next_variant(entity_id: StringName) -> StringName:
	var pool_key: StringName = entity_id if VARIANT_DECKS.has(entity_id) else &"shrine_keeper"
	var gs := get_node_or_null("/root/GameState")
	var store: Dictionary = gs.scare_decks if (gs != null and ("scare_decks" in gs)) else _local_decks
	var bag: Array = store.get(pool_key, [])
	if bag.is_empty():
		bag = (VARIANT_DECKS[pool_key] as Array).duplicate()
		for i in range(bag.size() - 1, 0, -1):
			var j := _rng.randi_range(0, i)
			var tmp: Variant = bag[i]
			bag[i] = bag[j]
			bag[j] = tmp
		if bag.size() > 1 and bag[bag.size() - 1] == last_variant_id:
			var swap_v: Variant = bag[0]
			bag[0] = bag[bag.size() - 1]
			bag[bag.size() - 1] = swap_v
	var picked: StringName = bag.pop_back() as StringName
	store[pool_key] = bag
	return picked


func _wait(sec: float) -> bool:
	if not is_inside_tree():
		return false
	var sd := get_node_or_null("/root/ShaderDirector")
	var scale := 0.04 if (fast_choreo or (sd != null and sd.fast_test_mode)) else 1.0
	await get_tree().create_timer(maxf(0.01, sec * scale)).timeout
	return is_inside_tree()


func _crunch_fov(target_fov: float) -> void:
	last_fov_crunch = target_fov
	if _player != null and _player.camera_rig != null and _player.camera_rig.camera != null:
		_player.camera_rig.camera.fov = target_fov


func trigger_jumpscare(entity_id: StringName, fatal: bool) -> void:
	var vid := draw_next_variant(entity_id)
	await trigger_jumpscare_variant(entity_id, vid, fatal)


func trigger_jumpscare_variant(entity_id: StringName, variant_id: StringName, fatal: bool) -> void:
	if _busy:
		return
	_busy = true
	last_scare_id = entity_id
	last_variant_id = variant_id
	last_scare_beats = 0
	last_key_light_energy = 0.0
	last_anim_played = &""
	last_gaze_triggered = false
	last_clean_eye_contact_sec = 0.0
	last_physical_lunge_frames = 0
	last_smash_cut_black = false
	if _player != null and _player.camera_rig != null and _player.camera_rig.camera != null:
		_saved_fov = _player.camera_rig.camera.fov
	last_fov_crunch = _saved_fov
	var prev_mode := _player.mode if _player != null else &"SEATED"
	# For agency-driven Mimic scares, let player keep control during Beat 1 Gaze-Trigger!
	if _player != null and entity_id != &"mimic":
		_player.set_mode(&"JUMPSCARE")

	var sd := get_node_or_null("/root/ShaderDirector")
	var audio := get_node_or_null("/root/AudioSynth")
	if audio != null and audio.has_method("set_ambient_duck"):
		audio.set_ambient_duck(true)

	var ok := true
	match entity_id:
		&"glitch":
			ok = await _choreo_glitch(variant_id, sd, audio)
		&"sleeper":
			ok = await _choreo_sleeper(variant_id, sd, audio)
		&"drowned":
			ok = await _choreo_drowned(variant_id, sd, audio)
		&"mimic":
			ok = await _choreo_mimic(variant_id, sd, audio)
		_:
			ok = await _choreo_shrine_keeper(variant_id, sd, audio)

	_clear_stage()
	if _player != null and _player.camera_rig != null and _player.camera_rig.camera != null:
		_player.camera_rig.camera.fov = _saved_fov
	if audio != null and audio.has_method("set_ambient_duck"):
		audio.set_ambient_duck(false)
	if sd != null:
		sd.set_blood_fx(0.0, 0.0)
		sd.set_drowsy_fx(0.0, 0.0, 0.0)
	_busy = false
	if not ok:
		return
	if fatal:
		var gs := get_node_or_null("/root/GameState")
		if gs != null:
			gs.end_shift(&"caught", {"entity": entity_id, "variant": variant_id})
	else:
		var gs_nf := get_node_or_null("/root/GameState")
		if gs_nf != null and gs_nf.has_method("modify_fear"):
			var fear_hit: float = 32.0 if entity_id == &"drowned" else (28.0 if entity_id == &"glitch" else 26.0)
			gs_nf.modify_fear(fear_hit, entity_id)
		_finish_nonfatal(entity_id, prev_mode)


func _fire_scare_boom(style: StringName, audio: Node) -> void:
	if audio == null:
		return
	if audio.has_method("play_layered_jumpscare"):
		audio.play_layered_jumpscare(style)
	else:
		audio.play_sfx(&"jumpscare_burst", 2.0)


func _choreo_glitch(vid: StringName, sd: Node, audio: Node) -> bool:
	var base := _crt_rig.global_position if _crt_rig != null else Vector3(-0.02, 0.76, -0.64)
	if vid == &"glitch_fake_blackout":
		if sd != null:
			sd.set_drowsy_fx(0.98, 1.0, 0.0)
		last_scare_beats += 1
		if not await _wait(0.95):
			return false
		if audio != null:
			audio.play_sfx_varied(&"ghost_whisper", 1.0, 0.85, 1.15)
	_spawn_rigged(&"glitch", &"03_Drop_Lunge", Color(1.0, 0.18, 0.14), 3.5, 2.4)
	if _stage_pivot != null:
		_stage_pivot.global_position = base + (Vector3(0.0, 1.15, 0.35) if vid == &"glitch_ceiling_drop" else Vector3(0.0, -0.52, 0.10))
	if sd != null:
		sd.set_drowsy_fx(0.0, 0.0, 0.0)
		sd.set_blood_fx(0.45, 0.98)
	_fire_scare_boom(&"glitch", audio)
	last_scare_beats += 1
	if not await _wait(0.20):
		return false
	if _stage_pivot != null:
		_stage_pivot.global_position = base + Vector3(0.0, -0.44, 0.56)
	_crunch_fov(45.0)
	if _player != null and _player.camera_rig != null:
		_player.pitch = deg_to_rad(28.0 if vid == &"glitch_ceiling_drop" else 14.0)
		_player.camera_rig.add_trauma(0.88)
		_player.camera_rig.update_rig(0.016, 0.0, _player.pitch, _player.yaw)
	last_scare_beats += 1
	if not await _wait(0.82):
		return false
	if _radar != null:
		_radar.glitch_timer = 10.0
	last_scare_beats += 1
	return await _wait(0.32)


func _choreo_sleeper(vid: StringName, sd: Node, audio: Node) -> bool:
	if sd != null:
		sd.set_drowsy_fx(0.94, 1.0, 0.0)
	last_scare_beats += 1
	if not await _wait(1.25):
		return false
	if audio != null:
		var cue: StringName = &"ghost_whisper" if vid == &"sleeper_floor_paralysis" else &"wet_footstep"
		audio.play_sfx_varied(cue, -2.0, 0.84, 1.12)
	last_scare_beats += 1
	if not await _wait(0.42):
		return false
	var p_pos := _player.global_position if _player != null else Vector3(-0.1, 0.0, 0.34)
	var yaw_off := -28.0 if vid == &"sleeper_floor_paralysis" else -56.0
	var new_yaw := (_player.yaw if _player != null else 0.0) + deg_to_rad(yaw_off)
	var fwd := -Basis(Vector3.UP, new_yaw).z
	_spawn_rigged(&"sleeper", &"01_Hover_Idle", Color(0.96, 0.28, 0.12), 2.8, 2.2)
	if _stage_pivot != null:
		_stage_pivot.global_position = Vector3(p_pos.x, 0.0, p_pos.z) + fwd * 0.48
		_stage_pivot.rotation.y = atan2(-fwd.x, -fwd.z)
	_crunch_fov(47.0)
	if _player != null:
		_player.yaw = new_yaw
		if _player.camera_rig != null:
			if vid == &"sleeper_floor_paralysis":
				_player.camera_rig.global_position = Vector3(p_pos.x, 0.42, p_pos.z)
				_player.camera_rig.rotation.z = deg_to_rad(22.0)
			_player.camera_rig.add_trauma(0.80)
			_player.camera_rig.update_rig(0.016, 0.0, 0.0, _player.yaw)
	if sd != null:
		sd.set_drowsy_fx(0.22, 0.0, 0.0)
		sd.set_blood_fx(0.32, 0.72)
	_fire_scare_boom(&"sleeper", audio)
	last_scare_beats += 1
	if not await _wait(0.75):
		return false
	if sd != null:
		sd.set_drowsy_fx(0.95, 1.0, 0.0)
	_clear_stage()
	last_scare_beats += 1
	return await _wait(0.18)


func _choreo_drowned(vid: StringName, sd: Node, audio: Node) -> bool:
	var start_pos := _player.global_position if _player != null else Vector3(0.0, 0.0, -5.0)
	if _player != null:
		if vid == &"drowned_whip_slam":
			_player.yaw = wrapf(_player.yaw + PI, -PI, PI)
			_player.pitch = deg_to_rad(8.0)
		else:
			_player.pitch = deg_to_rad(-24.0)
	var fwd := -Basis(Vector3.UP, _player.yaw if _player != null else 0.0).z
	_spawn_rigged(&"drowned", &"04_Jumpscare_Grab", Color(0.46, 0.86, 0.98), 3.1, 2.5)
	if _stage_pivot != null:
		var y0 := -0.68 if vid == &"drowned_ankle_drag" else 0.0
		_stage_pivot.global_position = Vector3(start_pos.x, y0, start_pos.z) + fwd * 0.56
		_stage_pivot.rotation.y = atan2(-fwd.x, -fwd.z)
	_crunch_fov(46.0)
	if sd != null:
		sd.set_blood_fx(0.58, 0.88)
	_fire_scare_boom(&"drowned", audio)
	last_scare_beats += 1
	var back_dir := Vector3(-fwd.x, 0.0, -fwd.z).normalized()
	if back_dir.length_squared() < 0.01:
		back_dir = Vector3(0.0, 0.0, -1.0)
	var slide_dir := back_dir
	if _player != null:
		var test_target := PlayerController.clamp_to_valid_map_bounds(start_pos + back_dir * 1.4, true)
		if test_target.distance_to(start_pos) < 0.45:
			for cand_dir: Vector3 in [Vector3(0.0, 0.0, 1.0), Vector3(0.0, 0.0, -1.0), Vector3(1.0, 0.0, 0.0), Vector3(-1.0, 0.0, 0.0)]:
				var alt := PlayerController.clamp_to_valid_map_bounds(start_pos + cand_dir * 1.5, true)
				if alt.distance_to(start_pos) > test_target.distance_to(start_pos):
					test_target = alt
					slide_dir = (alt - start_pos).normalized()
		_player.apply_knockback(slide_dir * 5.2)
		if _player.camera_rig != null:
			_player.camera_rig.add_trauma(0.92)
	for step_i in range(6):
		if _stage_pivot != null and vid == &"drowned_ankle_drag":
			_stage_pivot.global_position.y = move_toward(_stage_pivot.global_position.y, 0.0, 0.14)
		if _player != null:
			if _player.flashlight_spot != null:
				_player.flashlight_spot.visible = (step_i % 2 == 0)
			_player.velocity = slide_dir * 5.1
			_player.move_and_slide()
			_player.global_position = PlayerController.clamp_to_valid_map_bounds(_player.global_position, true)
			if _player.camera_rig != null:
				_player.camera_rig.update_rig(0.03, 0.5, _player.pitch, _player.yaw)
		if not await _wait(0.11):
			return false
	last_scare_beats += 1
	if _player != null:
		if _player.global_position.distance_to(start_pos) < 0.45:
			_player.global_position = PlayerController.clamp_to_valid_map_bounds(start_pos + slide_dir * 1.35, true)
		last_knockback_applied = _player.global_position.distance_to(start_pos)
		_player.set_flashlight(_player.flashlight_on)
	last_scare_beats += 1
	return await _wait(0.26)


func _wait_for_player_gaze_or_grab(ambush_pos: Vector3, max_wait_sec: float, audio: Node) -> bool:
	var sd := get_node_or_null("/root/ShaderDirector")
	var fast: bool = fast_choreo or (sd != null and bool(sd.fast_test_mode)) or DisplayServer.get_name() == "headless"
	if audio != null:
		audio.play_sfx_3d(&"ghost_whisper", ambush_pos + Vector3(0, 1.5, 0), 3.0, 0.08)
	var elapsed := 0.0
	var limit := 0.06 if fast else max_wait_sec
	while elapsed < limit and is_inside_tree():
		var dt := 0.02 if fast else maxf(0.012, get_process_delta_time())
		elapsed += dt
		if _player != null and _player.camera_rig != null and _player.camera_rig.camera != null:
			var cam := _player.camera_rig.camera
			var cam_fwd := -cam.global_transform.basis.z
			var to_mon := (ambush_pos + Vector3(0.0, 1.56, 0.0) - cam.global_position).normalized()
			if _stage_pivot != null:
				var look_dir := Vector3(cam.global_position.x - ambush_pos.x, 0.0, cam.global_position.z - ambush_pos.z)
				if look_dir.length_squared() > 0.01:
					_stage_pivot.rotation.y = atan2(look_dir.x, look_dir.z)
			if cam_fwd.dot(to_mon) >= 0.76:
				last_gaze_triggered = true
				break
		await get_tree().process_frame
	if not is_inside_tree():
		return false
	# Lock mode & smoothly turn camera eye-to-eye if player didn't turn in time (NEVER 1-frame snap!)
	if _player != null:
		_player.set_mode(&"JUMPSCARE")
		if _player.hands != null:
			_player.hands.visible = false
		if not last_gaze_triggered and audio != null:
			audio.play_sfx_varied(&"scare_crunch_01", 2.0, 0.85, 1.05)
		if _player.camera_rig != null:
			var start_xf := _player.camera_rig.global_transform
			var target_eye := ambush_pos + Vector3(0.0, 1.62, 0.0)
			var end_xf := start_xf.looking_at(target_eye, Vector3.UP) if start_xf.origin.distance_squared_to(target_eye) > 0.05 else start_xf
			var turn_steps := 3 if fast else 10
			for s in range(1, turn_steps + 1):
				var r := float(s) / float(turn_steps)
				_player.camera_rig.global_transform = start_xf.interpolate_with(end_xf, r * r * (3.0 - 2.0 * r))
				await get_tree().process_frame
	return is_inside_tree()


func _run_eye_contact_and_60fps_lunge(start_pos: Vector3, sd: Node, audio: Node, style: StringName, pin_floor: bool = false) -> bool:
	var fast: bool = fast_choreo or (sd != null and bool(sd.fast_test_mode)) or DisplayServer.get_name() == "headless"
	# BEAT 2: 0.26s Clean Uncanny Eye-Contact Freeze (0% blood blur so monster silhouette burns into retina!)
	if sd != null:
		sd.set_blood_fx(0.0, 0.0)
		sd.set_drowsy_fx(0.0, 0.0, 0.0)
	last_clean_eye_contact_sec = 0.26
	last_scare_beats += 1
	if not await _wait(0.26):
		return false

	# BEAT 3: 60-FPS Smooth Physical Lunge straight into Camera Eye-Line -> Hard Black VHS Smash-Cut!
	_fire_scare_boom(style, audio)
	var cam_pos := _player.camera_rig.global_position if (_player != null and _player.camera_rig != null) else Vector3(0.0, 1.45, -0.5)
	var cam_fwd := -_player.camera_rig.global_transform.basis.z if (_player != null and _player.camera_rig != null) else Vector3(0.0, 0.0, -1.0)
	var end_pos := cam_pos + cam_fwd * 0.36 - Vector3(0.0, 1.56, 0.0)
	var steps := 4 if fast else 16
	last_physical_lunge_frames = 0
	for i in range(1, steps + 1):
		var r := float(i) / float(steps)
		var ease_r := r * r
		if _stage_pivot != null:
			_stage_pivot.global_position = start_pos.lerp(end_pos, ease_r)
		_crunch_fov(lerpf(_saved_fov, 44.0, ease_r))
		if _player != null and _player.camera_rig != null:
			_player.camera_rig.add_trauma(0.85)
			if pin_floor:
				_player.camera_rig.global_position.y = lerpf(cam_pos.y, 0.26, ease_r)
				last_floor_pin_y = _player.camera_rig.global_position.y
		if sd != null and r > 0.55:
			sd.set_blood_fx(lerpf(0.0, 0.52, (r - 0.55) / 0.45), 0.92)
		last_physical_lunge_frames += 1
		await get_tree().process_frame
		if not is_inside_tree():
			return false

	# Hard Black VHS Tape-Snap Smash-Cut (NEVER leave 3D model frozen awkwardly in front of lens!)
	_clear_stage()
	last_smash_cut_black = true
	if sd != null:
		sd.set_drowsy_fx(1.0, 1.0, 0.0)
	if audio != null:
		audio.play_sfx_varied(&"radio_static", 4.0, 0.88, 1.12)
	last_scare_beats += 1
	return await _wait(0.24)


func _choreo_mimic(vid: StringName, sd: Node, audio: Node) -> bool:
	var ambush_pos := Vector3(0.18, 0.0, 0.32) if vid == &"mimic_false_relief" else Vector3(0.0, 0.0, -1.68)
	if vid == &"mimic_false_relief":
		if _door != null:
			_door.set_door_open(true)
		if _desk != null and _desk.has_method("toggle_lamp") and bool(_desk.get("lamp_on")):
			_desk.call("toggle_lamp")
		var eb := get_node_or_null("/root/EventBus")
		var loc := get_node_or_null("/root/Loc")
		if eb != null:
			var fmsg := "Ủa... Nãy rõ ràng có người đứng gõ ngoài lỗ cửa mà sao trống không vậy?! ... Khoan, tiếng thở sau lưng?!"
			if loc != null:
				fmsg = loc.tr_pair(fmsg, "Wait... Someone was right outside the peephole—why is it empty?! ...Wait, breathing behind me?!")
			eb.voice_requested.emit("Bảo Vệ", fmsg, VisualVoiceBox.P0_CRITICAL, &"blip_guard", 2.4)
		_spawn_rigged(&"mimic", &"04_Jumpscare_Unjaw", Color(1.0, 0.16, 0.12), 3.8, 2.8)
		if _stage_pivot != null:
			_stage_pivot.global_position = ambush_pos
		last_scare_beats += 1
		if not await _wait_for_player_gaze_or_grab(ambush_pos, 3.0, audio):
			return false
	elif vid == &"mimic_uncanny_walkin":
		if _door != null:
			_door.set_door_open(true)
		var disguise_path := _door.last_visitor_model_path if _door != null else "res://assets/models_v4/npcs_rigged/NPC_03_ChiLan_Rigged.glb"
		_spawn_custom_model(disguise_path, &"02_Walk", Color(0.95, 0.80, 0.62), 2.2, 2.4)
		if _stage_pivot != null:
			_stage_pivot.global_position = Vector3(0.0, 0.0, -1.72)
		last_scare_beats += 1
		if not await _wait(0.65):
			return false
		if audio != null:
			audio.play_sfx_varied(&"scare_crunch_01", 3.0, 0.85, 1.15)
		_spawn_rigged(&"mimic", &"04_Jumpscare_Unjaw", Color(1.0, 0.16, 0.12), 3.8, 2.8)
		if _stage_pivot != null:
			_stage_pivot.global_position = ambush_pos
		if not await _wait_for_player_gaze_or_grab(ambush_pos, 1.6, audio):
			return false
	else:
		if _door != null:
			_door.set_door_open(true)
		ambush_pos = Vector3(0.0, -0.35, -0.68) if vid == &"mimic_under_desk" else Vector3(0.0, 0.0, -1.68)
		_spawn_rigged(&"mimic", &"04_Jumpscare_Unjaw", Color(1.0, 0.16, 0.12), 3.8, 2.8)
		if _stage_pivot != null:
			_stage_pivot.global_position = ambush_pos
		last_scare_beats += 1
		if not await _wait_for_player_gaze_or_grab(ambush_pos, 2.2, audio):
			return false

	return await _run_eye_contact_and_60fps_lunge(ambush_pos, sd, audio, &"mimic", true)


func _choreo_shrine_keeper(vid: StringName, sd: Node, audio: Node) -> bool:
	if _player != null:
		_player.set_flashlight(false)
	if sd != null:
		sd.set_drowsy_fx(0.96, 0.82, 0.0)
	if audio != null:
		audio.play_sfx_varied(&"breaker_clunk", 3.0, 0.88, 1.12)
		audio.play_sfx(&"heartbeat", 3.0)
	last_scare_beats += 1
	if not await _wait(0.95):
		return false

	if vid == &"keeper_iron_door_pry" and _door != null:
		_door.set_door_open(true)
	var p_pos := _player.global_position if _player != null else Vector3.ZERO
	var fwd := -Basis(Vector3.UP, _player.yaw if _player != null else 0.0).z
	var start_pos := Vector3(p_pos.x, 0.0, p_pos.z) + fwd * 2.35
	_spawn_rigged(&"shrine_keeper", &"03_Jumpscare_Curse", Color(1.0, 0.14, 0.08), 3.8, 3.2, true)
	if _stage_pivot != null:
		_stage_pivot.global_position = start_pos
		_stage_pivot.rotation.y = atan2(-fwd.x, -fwd.z)
	if audio != null:
		audio.play_sfx_3d(&"wooden_moktak", start_pos + Vector3(0, 1.4, 0), 3.5)
	last_scare_beats += 1
	return await _run_eye_contact_and_60fps_lunge(start_pos, sd, audio, &"shrine_keeper", false)


func _finish_nonfatal(entity_id: StringName, prev_mode: StringName) -> void:
	var eb := get_node_or_null("/root/EventBus")
	var loc := get_node_or_null("/root/Loc")
	if entity_id == &"glitch":
		if _player != null:
			_player.set_mode(&"SEATED")
		if eb != null:
			var gmsg := "Á!! Tín hiệu Tọa Độ Âm phóng thứ gì ra khỏi màn hình vậy?! Đầu óc quay cuồng..."
			if loc != null:
				gmsg = loc.tr_pair(gmsg, "GAH!! Something just lunged straight out of the Negative Coordinate static! My head is splitting...")
			eb.voice_requested.emit("Bảo Vệ", gmsg, VisualVoiceBox.P0_CRITICAL, &"blip_guard", 3.5)
	elif entity_id == &"sleeper":
		if _social != null:
			_social.add_sleeper_curse()
		if _dm != null:
			_dm.trip_dp(&"dp1" if _rng.randf() < 0.5 else &"dp2")
		_spawn_desk_bloodstain()
		if eb != null:
			var rtxt: String = str(loc.t(&"RULE_SLEEPER_CURSE")) if loc != null else "Nó đã vào trong lúc mày ngủ. Lượt gõ cửa tiếp theo CHẮC CHẮN LÀ GIẢ."
			eb.sleeper_reality_shifted.emit(rtxt)
			var smsg := "Hộc... Vừa gục ngủ mất nửa tiếng! Tờ giấy quy tắc trên bàn mới rướm máu thêm dòng chữ đỏ kìa!"
			if loc != null:
				smsg = loc.tr_pair(smsg, "Gasp... I blacked out for half an hour! Fresh blood just wrote a new rule onto the desk note!")
			eb.voice_requested.emit("Bảo Vệ", smsg, VisualVoiceBox.P0_CRITICAL, &"blip_guard", 4.0)
		if _player != null:
			_player.set_mode(&"WALKING" if prev_mode == &"WALKING" else &"SEATED")
	elif entity_id == &"drowned":
		if _player != null:
			_player.mode = &"WALKING"
			if _player.camera_rig != null:
				_player.camera_rig.set_anchor_mode(&"WALKING")
		if eb != null:
			eb.player_mode_changed.emit(&"WALKING")
			var dmsg := "Khụ... Sặc nước bùn lạnh buốt! Rọi đèn pin ép vũng nước lặn xuống rồi thắp lại bát hương cầu thang ngay!"
			if loc != null:
				dmsg = loc.tr_pair(dmsg, "Cough... Freezing silt water in my lungs! Shine the flashlight on the puddle and relight the stairwell incense now!")
			eb.voice_requested.emit("Bảo Vệ", dmsg, VisualVoiceBox.P0_CRITICAL, &"blip_guard", 3.5)


func _spawn_desk_bloodstain() -> void:
	if _desk == null or _desk.get_node_or_null("SleeperBloodStain") != null:
		return
	var stain := MeshInstance3D.new()
	stain.name = "SleeperBloodStain"
	var quad := QuadMesh.new()
	quad.size = Vector2(0.24, 0.18)
	stain.mesh = quad
	stain.rotation_degrees.x = -90.0
	stain.position = Vector3(-0.34, 0.763, 0.14)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.36, 0.03, 0.03, 0.92)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.35
	stain.material_override = mat
	_desk.add_child(stain)


func _spawn_rigged(entity_id: StringName, anim_name: StringName, light_col: Color, energy: float, rng: float, with_embers: bool = false) -> Node3D:
	var path: String = str(ENTITY_MODELS.get(entity_id, ENTITY_MODELS[&"mimic"]))
	return _spawn_custom_model(path, anim_name, light_col, energy, rng, with_embers)


func _spawn_custom_model(path: String, anim_name: StringName, light_col: Color, energy: float, rng: float, with_embers: bool = false) -> Node3D:
	_clear_stage()
	var parent_3d: Node = _world_root if (_world_root != null and is_instance_valid(_world_root)) else self
	_stage_pivot = Node3D.new()
	_stage_pivot.name = "ActiveScareStage"
	parent_3d.add_child(_stage_pivot)

	# Under-Chin Horror Uplight (y = 0.68m casting upward shadows across eye sockets & jaw!)
	var kl := OmniLight3D.new()
	kl.name = "ScareKeyLight"
	kl.light_color = light_col
	kl.light_energy = energy
	kl.omni_range = rng
	kl.position = Vector3(0.0, 0.68, 0.44)
	_stage_pivot.add_child(kl)
	last_key_light_energy = energy
	last_uplight_y = kl.position.y

	if with_embers:
		var em_mat := StandardMaterial3D.new()
		em_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		em_mat.albedo_color = Color(1.0, 0.18, 0.08)
		for ex: float in [-0.14, 0.0, 0.14]:
			var sp := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.028
			sm.height = 0.056
			sm.material = em_mat
			sp.mesh = sm
			sp.position = Vector3(ex, 1.34, 0.32)
			_stage_pivot.add_child(sp)

	var packed := load(path) as PackedScene
	if packed == null:
		return null
	var inst := packed.instantiate() as Node3D
	_stage_pivot.add_child(inst)
	var sd := get_node_or_null("/root/ShaderDirector")
	if sd != null:
		sd.apply_psx_to_tree(inst)
	_force_layer_one(inst)
	_play_stage_anim(anim_name)
	return inst


func _play_stage_anim(anim_name: StringName) -> void:
	if _stage_pivot == null:
		return
	var ap := _stage_pivot.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap != null and ap.has_animation(String(anim_name)):
		ap.play(String(anim_name))
		last_anim_played = anim_name


func _force_layer_one(root_n: Node) -> void:
	var stk: Array[Node] = [root_n]
	while not stk.is_empty():
		var cur: Node = stk.pop_back()
		if cur is MeshInstance3D:
			(cur as MeshInstance3D).layers = 1
		for ch in cur.get_children():
			stk.append(ch)


func _clear_stage() -> void:
	if _stage_pivot != null and is_instance_valid(_stage_pivot):
		_stage_pivot.queue_free()
	_stage_pivot = null
