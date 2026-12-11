class_name EventDirector
extends Node

const MAX_SIMULTANEOUS_EVENTS: int = 2
const JUMPSCARE_LOCK_SEC: float = 10.0
const MICRO_SCARE_MIN_GAP_SEC: float = 65.0
const SHADOW_MODEL_PATH := "res://assets/models_v4/monsters_rigged/MON_01_TheDrowned_Rigged.glb"

var knock_cooldown: float = 16.0
var max_observed_events: int = 0
var drift_4am_applied: bool = false
var pending_visitor: bool = false
var dead_phone_armed: bool = false
var room_light_on: bool = true
var triggered_micro_scares: Dictionary = {}

var _ftue: FtuePhone = null
var _radar: RadarController = null
var _door: DoorController = null
var _social: SocialDeduction = null
var _dm: DefenseManager = null
var _world_root: Node = null
var _player: PlayerController = null
var _drowned: DrownedStalker = null
var _desk: Node3D = null
var _crt_rig: Node3D = null
var _lobby_light: OmniLight3D = null

var _jumpscare_cooldown: float = 0.0
var _breathing_timer: float = 0.0
var _return_ambush_timer: float = -1.0
var _micro_scare_cooldown: float = 35.0
var _dead_phone_window: float = 0.0
var _player_in_hallway: bool = false
var _last_endless_drift_hour: int = 4


func bind_refs(ftue: FtuePhone, radar: RadarController, door: DoorController, social: SocialDeduction, dm: DefenseManager) -> void:
	_ftue = ftue
	_radar = radar
	_door = door
	_social = social
	_dm = dm


func bind_scare_refs(world_root: Node, player: PlayerController, drowned: DrownedStalker, desk: Node3D, crt_rig: Node3D, lobby_light: OmniLight3D) -> void:
	_world_root = world_root
	_player = player
	_drowned = drowned
	_desk = desk
	_crt_rig = crt_rig
	_lobby_light = lobby_light


func _ready() -> void:
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.shift_started.connect(func(_m: StringName, _s: int) -> void:
			triggered_micro_scares.clear()
			dead_phone_armed = false
			_micro_scare_cooldown = 35.0
		)
		eb.jumpscare_requested.connect(func(_e: StringName, fatal: bool) -> void:
			if not fatal:
				_jumpscare_cooldown = JUMPSCARE_LOCK_SEC
		)
		eb.radar_tuned.connect(func(ch: int, _f: float, cl: float, _n: bool) -> void:
			if _ftue != null:
				_ftue.notify_radar(ch, cl)
		)
		eb.door_decision_made.connect(func(opened: bool, was_real: bool, _id: StringName) -> void:
			_breathing_timer = 9.0
			if _ftue != null:
				_ftue.notify_door_opened(opened, was_real)
		)
		eb.dp_state_changed.connect(func(dp_id: StringName, is_on: bool, _d: float) -> void:
			if is_on:
				_breathing_timer = maxf(_breathing_timer, 7.5)
				if _ftue != null:
					_ftue.notify_dp_repaired(dp_id)
		)
		eb.player_mode_changed.connect(func(m: StringName) -> void:
			var gs := get_node_or_null("/root/GameState")
			if m == &"PEEPHOLE" and gs != null and gs.in_game_hours >= 1.3 and _door != null and _door.active_case.is_empty():
				if _micro_scare_cooldown <= 0.0 and not triggered_micro_scares.has(&"ms01_peephole_shadow"):
					trigger_micro_scare(&"ms01_peephole_shadow")
		)
		eb.sleeper_reality_shifted.connect(func(_r: String) -> void:
			trigger_micro_scare(&"ms06_cursed_note_rustle")
		)
		eb.hallway_entered.connect(func(in_hall: bool) -> void:
			var was_out := _player_in_hallway
			_player_in_hallway = in_hall
			if was_out and not in_hall:
				if pending_visitor:
					_return_ambush_timer = 2.5
				if _drowned != null and _drowned.step_pos <= 2 and not triggered_micro_scares.has(&"ms04_door_slam_behind"):
					trigger_micro_scare(&"ms04_door_slam_behind")
		)


func _process(delta: float) -> void:
	step(delta)


func _get_max_simultaneous() -> int:
	var gs := get_node_or_null("/root/GameState")
	if gs != null and gs.has_method("get_diff_param"):
		return int(gs.get_diff_param("max_events", MAX_SIMULTANEOUS_EVENTS))
	return MAX_SIMULTANEOUS_EVENTS


func count_active_events() -> int:
	var n: int = 0
	if _door != null and not _door.active_case.is_empty():
		n += 1
	if _dm != null and not _dm.dp1_on:
		n += 1
	if _dm != null and not _dm.dp2_on:
		n += 1
	return mini(n, _get_max_simultaneous())


func step(delta: float) -> void:
	var gs := get_node_or_null("/root/GameState")
	if gs == null or not gs.shift_active or gs.shift_ended_flag:
		return

	if _jumpscare_cooldown > 0.0:
		_jumpscare_cooldown = maxf(0.0, _jumpscare_cooldown - delta)
	if _breathing_timer > 0.0:
		_breathing_timer = maxf(0.0, _breathing_timer - delta)
	if _micro_scare_cooldown > 0.0:
		_micro_scare_cooldown = maxf(0.0, _micro_scare_cooldown - delta)
	if dead_phone_armed:
		_dead_phone_window -= delta
		if _dead_phone_window <= 0.0:
			dead_phone_armed = false

	if _dm != null and _door != null:
		_dm.door_knock_active = not _door.active_case.is_empty()

	var cur_events := count_active_events()
	if cur_events > max_observed_events:
		max_observed_events = cur_events

	if gs.shift_mode == &"standard" and gs.in_game_hours < 1.0 and _ftue != null and not _ftue.completed:
		return
	if _ftue != null and not _ftue.completed and gs.in_game_hours >= 1.0:
		_ftue.finish_ftue()

	if gs.in_game_hours >= 4.0 and not drift_4am_applied:
		drift_4am_applied = true
		if _radar != null:
			_radar.apply_4am_drift()

	if gs.shift_mode == &"endless" and gs.current_hour >= _last_endless_drift_hour + 2:
		_last_endless_drift_hour = gs.current_hour
		if _radar != null:
			_radar.apply_4am_drift()

	_check_ambient_micro_scares(gs)

	# Final pre-dawn calm window (5:55 AM -> 6:00 AM)
	if gs.shift_mode != &"endless" and gs.in_game_hours >= 5.91:
		return

	if pending_visitor and not _player_in_hallway and _return_ambush_timer >= 0.0:
		_return_ambush_timer -= delta
		if _return_ambush_timer <= 0.0:
			_return_ambush_timer = -1.0
			pending_visitor = false
			if _door != null and _door.active_case.is_empty() and count_active_events() < _get_max_simultaneous():
				_spawn_door_knock(gs)
				var t_mult: float = float(gs.get_hourly_tension_mult()) if gs.has_method("get_hourly_tension_mult") else 1.0
				knock_cooldown = (38.0 if gs.in_game_hours < 4.0 else 28.0) / maxf(t_mult, 0.45)
		return

	if _door != null and _door.active_case.is_empty() and _jumpscare_cooldown <= 0.0 and _breathing_timer <= 0.0:
		knock_cooldown -= delta
		if knock_cooldown <= 0.0 and count_active_events() < _get_max_simultaneous():
			if _player_in_hallway:
				pending_visitor = true
				knock_cooldown = 4.0
			else:
				_spawn_door_knock(gs)
				var t_mult2: float = float(gs.get_hourly_tension_mult()) if gs.has_method("get_hourly_tension_mult") else 1.0
				knock_cooldown = (40.0 if gs.in_game_hours < 4.0 else 29.0) / maxf(t_mult2, 0.45)


func _check_ambient_micro_scares(gs: Node) -> void:
	if _micro_scare_cooldown > 0.0:
		return
	if _player_in_hallway and _player != null and gs.in_game_hours >= 1.15 and not triggered_micro_scares.has(&"ms05_mirror_first_tease"):
		if _player.global_position.x < -1.8 and _player.global_position.z < -6.5:
			trigger_micro_scare(&"ms05_mirror_first_tease")
			return
	if not _player_in_hallway and gs.in_game_hours >= 3.22 and gs.in_game_hours <= 3.70 and not triggered_micro_scares.has(&"ms02_dead_phone_bell"):
		trigger_micro_scare(&"ms02_dead_phone_bell")
		return
	if not _player_in_hallway and not room_light_on and gs.in_game_hours >= 2.05 and not triggered_micro_scares.has(&"ms03_crt_reflection"):
		if _player != null and _player.mode in [&"SEATED", &"CRT_FOCUS"]:
			trigger_micro_scare(&"ms03_crt_reflection")


func trigger_micro_scare(ms_id: StringName) -> bool:
	if triggered_micro_scares.has(ms_id):
		return false
	triggered_micro_scares[ms_id] = true
	_micro_scare_cooldown = MICRO_SCARE_MIN_GAP_SEC
	var eb := get_node_or_null("/root/EventBus")
	var audio := get_node_or_null("/root/AudioSynth")
	match ms_id:
		&"ms01_peephole_shadow":
			_run_ms01_shadow(eb)
		&"ms02_dead_phone_bell":
			dead_phone_armed = true
			_dead_phone_window = 14.0
			if audio != null:
				audio.play_sfx(&"phone_ring", -2.0)
			if eb != null:
				eb.voice_requested.emit("Bảo Vệ", "Chuông điện thoại bàn vừa gõ một tiếng... Khoan, dây điện thoại đứt từ 1 giờ sáng rồi mà?!", VisualVoiceBox.P1_STORY, &"blip_guard", 3.6)
		&"ms03_crt_reflection":
			_run_ms03_crt_reflection(audio, eb)
		&"ms04_door_slam_behind":
			_run_ms04_door_slam(audio, eb)
		&"ms05_mirror_first_tease":
			_run_ms05_mirror_tease(eb)
		&"ms06_cursed_note_rustle":
			_run_ms06_note_rustle(audio)
		_:
			return false
	return true


func answer_dead_phone() -> bool:
	if not dead_phone_armed:
		return false
	dead_phone_armed = false
	var audio := get_node_or_null("/root/AudioSynth")
	if audio != null:
		audio.play_sfx(&"wet_footstep", -1.0)
		audio.play_sfx(&"wooden_moktak", -3.0)
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.voice_requested.emit("Đường Dây Chết", "... khò... cốc... cốc...", VisualVoiceBox.P0_CRITICAL, &"blip_anomaly", 2.8)
	return true


func _run_ms01_shadow(eb: Node) -> void:
	if eb != null:
		eb.voice_requested.emit("Bảo Vệ", "Khoan... Vừa có bóng đen ai lướt ngang ngoài ngã ba hành lang hả?!", VisualVoiceBox.P1_STORY, &"blip_guard", 3.2)
	if _world_root == null or not is_inside_tree():
		return
	var packed := load(SHADOW_MODEL_PATH) as PackedScene
	if packed == null:
		return
	var fig := packed.instantiate() as Node3D
	_world_root.add_child(fig)
	fig.global_position = Vector3(-1.55, 0.0, -6.2)
	fig.rotation.y = deg_to_rad(90.0)
	var tw := create_tween()
	tw.tween_property(fig, "global_position", Vector3(1.55, 0.0, -6.2), 0.65)
	tw.tween_callback(fig.queue_free)


func _run_ms03_crt_reflection(audio: Node, eb: Node) -> void:
	if audio != null:
		audio.play_sfx(&"footstep", -4.0)
	if eb != null:
		eb.voice_requested.emit("Bảo Vệ", "Trên mặt kính màn hình... Như vừa in bóng ai đứng ngay sau lưng ghế vậy?!", VisualVoiceBox.P1_STORY, &"blip_guard", 3.2)
	if _crt_rig == null or not is_inside_tree():
		return
	var ghost := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.26, 0.34)
	ghost.mesh = q
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.82, 0.88, 0.92, 0.14)
	ghost.material_override = mat
	ghost.position = Vector3(0.0, 0.24, 0.20)
	_crt_rig.add_child(ghost)
	await get_tree().create_timer(0.42).timeout
	if is_instance_valid(ghost):
		ghost.queue_free()


func _run_ms04_door_slam(audio: Node, eb: Node) -> void:
	if not is_inside_tree():
		return
	await get_tree().create_timer(0.42).timeout
	if not is_inside_tree():
		return
	if audio != null:
		audio.play_sfx_3d(&"door_latch_heavy", Vector3(0.0, 1.4, -2.05), 4.0)
	if _player != null and _player.camera_rig != null:
		_player.camera_rig.add_trauma(0.28)
	if eb != null:
		eb.voice_requested.emit("Bảo Vệ", "Hộc... Chậm đúng nửa bước chân nữa là thứ ngoài đó tóm được mình rồi!", VisualVoiceBox.P0_CRITICAL, &"blip_guard", 3.4)


func _run_ms05_mirror_tease(eb: Node) -> void:
	if eb != null:
		eb.voice_requested.emit("Bảo Vệ", "Trong gương cầu lồi... Có bóng người ướt sũng đang đứng nhìn mình từ đầu hành lang!", VisualVoiceBox.P1_STORY, &"blip_guard", 3.5)
	if _lobby_light == null or not is_inside_tree():
		return
	var prev_e := _lobby_light.light_energy
	_lobby_light.light_energy = 0.08
	await get_tree().create_timer(0.18).timeout
	if is_inside_valid_light(_lobby_light):
		_lobby_light.light_energy = prev_e


func _run_ms06_note_rustle(audio: Node) -> void:
	if audio != null:
		audio.play_sfx(&"paper_rustle", 2.0)
	if _desk == null or not is_inside_tree():
		return
	var note_mesh := _desk.find_child("V4NotePaper", true, false) as Node3D
	if note_mesh != null:
		var base_y := note_mesh.position.y
		var tw := create_tween()
		tw.tween_property(note_mesh, "position:y", base_y + 0.025, 0.12)
		tw.tween_property(note_mesh, "position:y", base_y, 0.16)


func is_inside_valid_light(l: OmniLight3D) -> bool:
	return l != null and is_instance_valid(l) and l.is_inside_tree()


func _spawn_door_knock(gs: Node) -> void:
	if _social == null or _door == null or _dm == null:
		return
	var c := _social.generate_case(gs.in_game_hours, _dm.dp1_on, _dm.dp2_on, not _dm.dp2_on)
	_door.present_case(c)
