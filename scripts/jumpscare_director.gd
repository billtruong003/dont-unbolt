class_name JumpscareDirector
extends Node3D

const ENTITY_MODELS := {
	&"glitch": "res://assets/models_v4/monsters_rigged/MON_02_CrawlerAnomaly_Rigged.glb",
	&"sleeper": "res://assets/models_v4/monsters_rigged/MON_03_ShrineKeeper_Rigged.glb",
	&"drowned": "res://assets/models_v4/monsters_rigged/MON_01_TheDrowned_Rigged.glb",
	&"mimic": "res://assets/models_v4/monsters_rigged/MON_04_MimicTwisted_Rigged.glb",
	&"shrine_keeper": "res://assets/models_v4/monsters_rigged/MON_03_ShrineKeeper_Rigged.glb",
}

var fast_choreo: bool = false
var last_scare_id: StringName = &""
var last_scare_beats: int = 0
var last_key_light_energy: float = 0.0
var last_anim_played: StringName = &""
var last_knockback_applied: float = 0.0
var last_floor_pin_y: float = -1.0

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
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.jumpscare_requested.connect(trigger_jumpscare)
		eb.negative_coord_triggered.connect(func(_ch: int) -> void:
			var gs := get_node_or_null("/root/GameState")
			if not _busy and gs != null and gs.shift_active and not gs.shift_ended_flag:
				trigger_jumpscare(&"glitch", false)
		)


func _wait(sec: float) -> bool:
	if not is_inside_tree():
		return false
	var sd := get_node_or_null("/root/ShaderDirector")
	var scale := 0.04 if (fast_choreo or (sd != null and sd.fast_test_mode)) else 1.0
	await get_tree().create_timer(maxf(0.01, sec * scale)).timeout
	return is_inside_tree()


func trigger_jumpscare(entity_id: StringName, fatal: bool) -> void:
	if _busy:
		return
	_busy = true
	last_scare_id = entity_id
	last_scare_beats = 0
	last_key_light_energy = 0.0
	last_anim_played = &""
	var prev_mode := _player.mode if _player != null else &"SEATED"
	if _player != null:
		_player.set_mode(&"JUMPSCARE")

	var sd := get_node_or_null("/root/ShaderDirector")
	var audio := get_node_or_null("/root/AudioSynth")
	var ok := true
	match entity_id:
		&"glitch":
			ok = await _choreo_glitch(sd, audio)
		&"sleeper":
			ok = await _choreo_sleeper(sd, audio)
		&"drowned":
			ok = await _choreo_drowned(sd, audio)
		&"mimic":
			ok = await _choreo_mimic(sd, audio)
		_:
			ok = await _choreo_shrine_keeper(sd, audio)

	_clear_stage()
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
			gs.end_shift(&"caught", {"entity": entity_id})
	else:
		_finish_nonfatal(entity_id, prev_mode)


func _choreo_glitch(sd: Node, audio: Node) -> bool:
	var base := _crt_rig.global_position if _crt_rig != null else Vector3(-0.02, 0.76, -0.64)
	var ent := _spawn_rigged(&"glitch", &"03_Drop_Lunge", Color(1.0, 0.20, 0.16), 3.4, 2.2)
	if ent != null:
		_stage_pivot.global_position = base + Vector3(0.0, -0.55, 0.08)
		_stage_pivot.rotation.y = 0.0
	if sd != null:
		sd.set_blood_fx(0.32, 0.95)
	if audio != null:
		audio.play_sfx(&"neg_coord_screech", 2.0)
	last_scare_beats += 1
	if not await _wait(0.22):
		return false
	if _stage_pivot != null:
		_stage_pivot.global_position = base + Vector3(0.0, -0.45, 0.54)
	if _player != null and _player.camera_rig != null:
		_player.pitch = deg_to_rad(15.0)
		_player.camera_rig.add_trauma(0.82)
		_player.camera_rig.update_rig(0.016, 0.0, _player.pitch, _player.yaw)
	last_scare_beats += 1
	if not await _wait(0.85):
		return false
	if _radar != null:
		_radar.glitch_timer = 10.0
	last_scare_beats += 1
	return await _wait(0.35)


func _choreo_sleeper(sd: Node, audio: Node) -> bool:
	# Beat 1: 1.8s False-Calm Blackout
	if sd != null:
		sd.set_drowsy_fx(0.92, 1.0, 0.0)
	if audio != null and audio.has_method("set_ambient_duck"):
		audio.set_ambient_duck(true)
	last_scare_beats += 1
	if not await _wait(1.35):
		return false
	# Beat 2: Whisper beside right ear
	if audio != null:
		audio.play_sfx(&"wet_footstep", -4.0)
	last_scare_beats += 1
	if not await _wait(0.45):
		return false
	# Beat 3: Eyes snap open + head jerks right 56 deg onto Sleeper 0.48m away
	var p_pos := _player.global_position if _player != null else Vector3(-0.1, 0.0, 0.34)
	var new_yaw := (_player.yaw if _player != null else 0.0) - deg_to_rad(56.0)
	var fwd := -Basis(Vector3.UP, new_yaw).z
	_spawn_rigged(&"sleeper", &"01_Hover_Idle", Color(0.95, 0.32, 0.14), 2.6, 2.0)
	if _stage_pivot != null:
		_stage_pivot.global_position = Vector3(p_pos.x, 0.0, p_pos.z) + fwd * 0.52
		_stage_pivot.rotation.y = atan2(-fwd.x, -fwd.z)
	if _player != null:
		_player.yaw = new_yaw
		if _player.camera_rig != null:
			_player.camera_rig.add_trauma(0.75)
			_player.camera_rig.update_rig(0.016, 0.0, 0.0, _player.yaw)
	if sd != null:
		sd.set_drowsy_fx(0.25, 0.0, 0.0)
		sd.set_blood_fx(0.28, 0.65)
	if audio != null:
		audio.play_sfx(&"jumpscare_burst", -2.0)
		audio.play_sfx(&"heartbeat", 2.0)
	last_scare_beats += 1
	if not await _wait(0.75):
		return false
	# Beat 4: Blackout flash vanish
	if sd != null:
		sd.set_drowsy_fx(0.95, 1.0, 0.0)
	_clear_stage()
	last_scare_beats += 1
	return await _wait(0.18)


func _choreo_drowned(sd: Node, audio: Node) -> bool:
	# Hallway ambush: 180-deg whip spin + flashlight strobe + 1.7m physical knockback (NO chair teleport!)
	var start_pos := _player.global_position if _player != null else Vector3(0.0, 0.0, -5.0)
	if _player != null:
		_player.yaw = wrapf(_player.yaw + PI, -PI, PI)
		_player.pitch = deg_to_rad(8.0)
	var fwd := -Basis(Vector3.UP, _player.yaw if _player != null else 0.0).z
	_spawn_rigged(&"drowned", &"04_Jumpscare_Grab", Color(0.56, 0.86, 0.96), 2.9, 2.4)
	if _stage_pivot != null:
		_stage_pivot.global_position = Vector3(start_pos.x, 0.0, start_pos.z) + fwd * 0.58
		_stage_pivot.rotation.y = atan2(-fwd.x, -fwd.z)
	if sd != null:
		sd.set_blood_fx(0.55, 0.85)
	if audio != null:
		audio.play_sfx(&"wet_footstep", 3.0)
	last_scare_beats += 1
	var back_dir := Vector3(-fwd.x, 0.0, -fwd.z).normalized()
	if back_dir.length_squared() < 0.01:
		back_dir = Vector3(0.0, 0.0, -1.0)
	var slide_dir := back_dir
	if _player != null:
		var test_target := PlayerController.clamp_to_valid_map_bounds(start_pos + back_dir * 1.4, true)
		if test_target.distance_to(start_pos) < 0.45:
			# Back was against a wall — slide along the open corridor axis instead of clipping through walls!
			for cand_dir: Vector3 in [Vector3(0.0, 0.0, 1.0), Vector3(0.0, 0.0, -1.0), Vector3(1.0, 0.0, 0.0), Vector3(-1.0, 0.0, 0.0)]:
				var alt := PlayerController.clamp_to_valid_map_bounds(start_pos + cand_dir * 1.5, true)
				if alt.distance_to(start_pos) > test_target.distance_to(start_pos):
					test_target = alt
					slide_dir = (alt - start_pos).normalized()
		_player.apply_knockback(slide_dir * 5.2)
		if _player.camera_rig != null:
			_player.camera_rig.add_trauma(0.92)
	for step_i in range(6):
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
	return await _wait(0.28)


func _choreo_mimic(sd: Node, audio: Node) -> bool:
	# Beat 1: 0.45s Regret dead-silence at cracked door
	if audio != null and audio.has_method("set_ambient_duck"):
		audio.set_ambient_duck(true)
	_spawn_rigged(&"mimic", &"01_Idle_Uncanny", Color(1.0, 0.16, 0.12), 3.2, 2.6)
	if _stage_pivot != null:
		_stage_pivot.global_position = Vector3(0.0, 0.0, -2.12)
		_stage_pivot.rotation.y = 0.0
	last_scare_beats += 1
	if not await _wait(0.45):
		return false
	# Beat 2: Door smashes open + Mimic rushes in + Camera pinned on floor y = 0.26m looking up +52 deg
	if _door != null:
		_door.set_door_open(true)
	_play_stage_anim(&"04_Jumpscare_Unjaw")
	if _stage_pivot != null:
		_stage_pivot.global_position = Vector3(0.0, 0.0, -1.08)
	if _player != null and _player.camera_rig != null:
		_player.camera_rig.global_position = Vector3(0.0, 0.26, -0.58)
		_player.camera_rig.rotation = Vector3(deg_to_rad(52.0), 0.0, deg_to_rad(-9.0))
		_player.camera_rig.add_trauma(1.0)
		last_floor_pin_y = _player.camera_rig.global_position.y
	if sd != null:
		sd.set_blood_fx(0.92, 1.0)
	if audio != null:
		audio.play_sfx(&"door_latch_heavy", 4.0)
		audio.play_sfx(&"jumpscare_burst", 2.0)
	last_scare_beats += 1
	if not await _wait(1.05):
		return false
	# Beat 3: VHS tape cut
	if audio != null:
		audio.play_sfx(&"radio_static", 6.0)
	last_scare_beats += 1
	return await _wait(0.22)


func _choreo_shrine_keeper(sd: Node, audio: Node) -> bool:
	# Beat 1: 1.2s Fuse-blowout total darkness + heartbeat
	if _player != null:
		_player.set_flashlight(false)
	if sd != null:
		sd.set_drowsy_fx(0.96, 0.78, 0.0)
	if audio != null:
		if audio.has_method("set_ambient_duck"):
			audio.set_ambient_duck(true)
		audio.play_sfx(&"breaker_clunk", 3.0)
		audio.play_sfx(&"heartbeat", 3.0)
	last_scare_beats += 1
	if not await _wait(1.15):
		return false
	# Beat 2: 3 Crimson floating incense embers + ShrineKeeper 3-step PS1 stop-motion rush
	var p_pos := _player.global_position if _player != null else Vector3(0.0, 0.0, 0.0)
	var fwd := -Basis(Vector3.UP, _player.yaw if _player != null else 0.0).z
	if sd != null:
		sd.set_drowsy_fx(0.35, 0.0, 0.0)
		sd.set_blood_fx(0.78, 0.95)
	_spawn_rigged(&"shrine_keeper", &"03_Jumpscare_Curse", Color(1.0, 0.14, 0.10), 3.4, 3.2, true)
	for dist: float in [2.75, 1.40, 0.44]:
		if _stage_pivot != null:
			_stage_pivot.global_position = Vector3(p_pos.x, 0.0, p_pos.z) + fwd * dist
			_stage_pivot.rotation.y = atan2(-fwd.x, -fwd.z)
		if audio != null:
			audio.play_sfx(&"wooden_moktak", 3.0)
		if _player != null and _player.camera_rig != null:
			_player.camera_rig.add_trauma(0.65)
		last_scare_beats += 1
		if not await _wait(0.28):
			return false
	return await _wait(0.20)


func _finish_nonfatal(entity_id: StringName, prev_mode: StringName) -> void:
	var eb := get_node_or_null("/root/EventBus")
	if entity_id == &"glitch":
		if _player != null:
			_player.set_mode(&"SEATED")
		if eb != null:
			eb.voice_requested.emit("Bảo Vệ", "Á!! Màn hình phóng cái thứ quái quỷ gì ra vậy?! Nhức đầu muốn nổ tung...", VisualVoiceBox.P0_CRITICAL, &"blip_guard", 3.5)
	elif entity_id == &"sleeper":
		if _social != null:
			_social.add_sleeper_curse()
		if _dm != null:
			_dm.trip_dp(&"dp1" if randf() < 0.5 else &"dp2")
		_spawn_desk_bloodstain()
		if eb != null:
			eb.sleeper_reality_shifted.emit("Nó đã vào trong lúc mày ngủ. Lượt gõ cửa tiếp theo CHẮC CHẮN LÀ GIẢ.")
			eb.voice_requested.emit("Bảo Vệ", "Hộc... Mình vừa ngủ gật mất nửa tiếng! Tờ giấy quy tắc trên bàn mới rướm máu thêm chữ kìa!", VisualVoiceBox.P0_CRITICAL, &"blip_guard", 4.0)
		if _player != null:
			_player.set_mode(&"WALKING" if prev_mode == &"WALKING" else &"SEATED")
	elif entity_id == &"drowned":
		if _player != null:
			# Stay in WALKING right in the hallway where knocked back!
			_player.mode = &"WALKING"
			if _player.camera_rig != null:
				_player.camera_rig.set_anchor_mode(&"WALKING")
		if eb != null:
			eb.player_mode_changed.emit(&"WALKING")
			eb.voice_requested.emit("Bảo Vệ", "Á! Xém chết... Nó vồ ngay sau gáy làm sánh nước rồi, chạy mau về phòng trực!", VisualVoiceBox.P0_CRITICAL, &"blip_guard", 3.5)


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
	_clear_stage()
	var parent_3d: Node = _world_root if (_world_root != null and is_instance_valid(_world_root)) else self
	_stage_pivot = Node3D.new()
	_stage_pivot.name = "ActiveScareStage"
	parent_3d.add_child(_stage_pivot)

	var kl := OmniLight3D.new()
	kl.name = "ScareKeyLight"
	kl.light_color = light_col
	kl.light_energy = energy
	kl.omni_range = rng
	kl.position = Vector3(0.0, 1.38, 0.42)
	_stage_pivot.add_child(kl)
	last_key_light_energy = energy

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

	var path: String = str(ENTITY_MODELS.get(entity_id, ENTITY_MODELS[&"mimic"]))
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
