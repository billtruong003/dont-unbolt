class_name EventDirector
extends Node

const MAX_SIMULTANEOUS_EVENTS: int = 2
const JUMPSCARE_LOCK_SEC: float = 10.0
const MICRO_SCARE_MIN_GAP_SEC: float = 65.0
const FIRST_VISITOR_DELAY_SEC: float = 90.0
const MIMIC_RETURN_CHANCE: float = 0.35
const MIMIC_RETURN_DELAY_SEC: float = 95.0
const BOOTH_INTRUSION_DELAY: float = 18.0
const BOOTH_MIMIC_MODEL := preload("res://assets/models_v4/monsters_rigged/MON_04_MimicTwisted_Rigged.glb")
const IntensityDirectorScript = preload("res://scripts/intensity_director.gd")
const SHADOW_MODEL_PATH := "res://assets/models_v4/monsters_rigged/MON_01_TheDrowned_Rigged.glb"

var knock_cooldown: float = FIRST_VISITOR_DELAY_SEC
var max_observed_events: int = 0
var drift_4am_applied: bool = false
var pending_visitor: bool = false
var dead_phone_armed: bool = false
var dead_phone_kind: StringName = &"anomaly"
var ch0_broadcast_fired: bool = false
var room_light_on: bool = true
var triggered_micro_scares: Dictionary = {}
var triggered_near_misses: Dictionary = {}
var triggered_act_peaks: Dictionary = {}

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
var _unguarded_knock_time: float = 0.0
var _hidden_mimic: Node3D = null
var _micro_scare_cooldown: float = 35.0
var _dead_phone_window: float = 0.0
var _player_in_hallway: bool = false
var _last_endless_drift_hour: int = 4
var _returning_mimic_id: StringName = &""
var _returning_mimic_due_sec: float = 0.0
var _return_rng := RandomNumberGenerator.new()
var _intensity := IntensityDirectorScript.new()
var _decoy_delay: float = 80.0
var _stuck_key: StringName = &""
var _stuck_elapsed: float = 0.0
var _last_stuck_hint: StringName = &""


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
		eb.shift_started.connect(func(_m: StringName, seed_value: int) -> void:
			knock_cooldown = FIRST_VISITOR_DELAY_SEC
			pending_visitor = false
			_return_ambush_timer = -1.0
			_unguarded_knock_time = 0.0
			_player_in_hallway = false
			_clear_hidden_mimic()
			_return_rng.seed = seed_value ^ 13003
			_intensity.reset(seed_value ^ 14005)
			_decoy_delay = 80.0
			_stuck_key = &""
			_stuck_elapsed = 0.0
			_last_stuck_hint = &""
			_returning_mimic_id = &""
			_returning_mimic_due_sec = 0.0
			triggered_micro_scares.clear()
			triggered_near_misses.clear()
			triggered_act_peaks.clear()
			dead_phone_armed = false
			dead_phone_kind = &"anomaly"
			ch0_broadcast_fired = false
			_micro_scare_cooldown = 35.0
		)
		eb.jumpscare_requested.connect(func(_e: StringName, fatal: bool) -> void:
			if not fatal:
				_jumpscare_cooldown = JUMPSCARE_LOCK_SEC
		)
		eb.negative_coord_triggered.connect(func(_ch: int) -> void:
			var gs_nc := get_node_or_null("/root/GameState")
			if gs_nc != null and gs_nc.has_method("modify_fear"):
				gs_nc.modify_fear(14.0, &"negative_coord")
		)
		eb.radar_tuned.connect(func(ch: int, _f: float, cl: float, _n: bool) -> void:
			if _ftue != null:
				_ftue.notify_radar(ch, cl)
		)
		eb.door_decision_made.connect(func(opened: bool, was_real: bool, npc_id: StringName) -> void:
			var gs_b := get_node_or_null("/root/GameState")
			_breathing_timer = 26.0 if (gs_b != null and gs_b.difficulty == &"easy") else 20.0
			if not opened and was_real and gs_b != null and gs_b.shift_active:
				_schedule_mimic_return(npc_id, gs_b.elapsed_real_sec)
			if _ftue != null:
				_ftue.notify_door_opened(opened, was_real)
		)
		eb.dp_state_changed.connect(func(dp_id: StringName, is_on: bool, _d: float) -> void:
			if is_on:
				var gs_r := get_node_or_null("/root/GameState")
				_breathing_timer = maxf(_breathing_timer, 22.0 if (gs_r != null and gs_r.difficulty == &"easy") else 16.0)
				if _ftue != null:
					_ftue.notify_dp_repaired(dp_id)
		)
		eb.player_mode_changed.connect(func(m: StringName) -> void:
			var gs := get_node_or_null("/root/GameState")
			if m == &"PEEPHOLE" and gs != null and gs.in_game_hours >= 1.3 and _door != null and _door.active_case.is_empty():
				if _micro_scare_cooldown <= 0.0 and not triggered_micro_scares.has(&"ms01_peephole_shadow"):
					trigger_micro_scare(&"ms01_peephole_shadow")
		)
		eb.document_inspect_changed.connect(func(is_open: bool, kind: StringName) -> void:
			if not is_open and kind == &"evidence" and not triggered_near_misses.has(&"nm04_post_evidence_whisper"):
				trigger_near_miss(&"nm04_post_evidence_whisper")
		)
		eb.sleeper_reality_shifted.connect(func(_r: String) -> void:
			trigger_micro_scare(&"ms06_cursed_note_rustle")
		)
		eb.hallway_entered.connect(func(in_hall: bool) -> void:
			var was_out := _player_in_hallway
			_player_in_hallway = in_hall
			if was_out and not in_hall:
				_unguarded_knock_time = 0.0
				if pending_visitor:
					_return_ambush_timer = 2.5
				if _drowned != null and _drowned.step_pos <= 2 and not triggered_micro_scares.has(&"ms04_door_slam_behind"):
					trigger_micro_scare(&"ms04_door_slam_behind")
		)
		eb.shift_ended.connect(func(_ending: StringName, _stats: Dictionary) -> void: _clear_hidden_mimic())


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
	var t_scale: float = float(gs.get_effective_time_scale()) if gs.has_method("get_effective_time_scale") else 1.0
	var eff_dt := delta * t_scale
	if eff_dt <= 0.0:
		return

	if _jumpscare_cooldown > 0.0:
		_jumpscare_cooldown = maxf(0.0, _jumpscare_cooldown - eff_dt)
	if _breathing_timer > 0.0:
		_breathing_timer = maxf(0.0, _breathing_timer - eff_dt)
	if _micro_scare_cooldown > 0.0:
		_micro_scare_cooldown = maxf(0.0, _micro_scare_cooldown - eff_dt)
	if dead_phone_armed:
		_dead_phone_window -= eff_dt
		if _dead_phone_window <= 0.0:
			dead_phone_armed = false

	if _dm != null and _door != null:
		_dm.door_knock_active = not _door.active_case.is_empty()

	var cur_events := count_active_events()
	if cur_events > max_observed_events:
		max_observed_events = cur_events

	if gs.shift_mode == &"standard" and gs.in_game_hours < 1.0 and _ftue != null and not _ftue.completed:
		knock_cooldown = maxf(0.0, knock_cooldown - eff_dt)
		return
	if _ftue != null and not _ftue.completed and gs.in_game_hours >= 1.0:
		_ftue.finish_ftue()
	_step_booth_intrusion(eff_dt, gs)
	_step_stuck_hint(eff_dt, gs)

	if gs.in_game_hours >= 4.0 and not drift_4am_applied:
		drift_4am_applied = true
		if _radar != null:
			_radar.apply_4am_drift()

	if gs.shift_mode == &"endless" and gs.current_hour >= _last_endless_drift_hour + 2:
		_last_endless_drift_hour = gs.current_hour
		if _radar != null:
			_radar.apply_4am_drift()

	_step_intensity(eff_dt, gs)

	# Final pre-dawn calm window (5:55 AM -> 6:00 AM)
	if gs.shift_mode != &"endless" and gs.in_game_hours >= 5.91:
		return

	knock_cooldown = maxf(0.0, knock_cooldown - eff_dt)
	if gs.in_game_hours >= 3.15 and gs.in_game_hours <= 3.42:
		return

	if not pending_visitor and _intensity.current.is_empty() and _door != null and _door.active_case.is_empty() and _jumpscare_cooldown <= 0.0 and _breathing_timer <= 0.0:
		if knock_cooldown <= 0.0 and count_active_events() < _get_max_simultaneous():
			_spawn_door_knock(gs)
			var tension: float = clampf(float(gs.get_hourly_tension_mult()), 0.90, 1.18)
			var climax: bool = gs.get_verification_stage() == ShiftConfig.VerificationStage.CLIMAX
			knock_cooldown = (86.0 if climax else 110.0) / tension


func _step_intensity(delta: float, gs: Node) -> void:
	if _world_root == null:
		_step_scripted_peaks(gs.in_game_hours)
		return
	var occupied: bool = pending_visitor or _jumpscare_cooldown > 0.0 or dead_phone_armed
	occupied = occupied or (_door != null and not _door.active_case.is_empty())
	occupied = occupied or (_dm != null and (not _dm.dp1_on or not _dm.dp2_on))
	_intensity.step(delta, occupied)
	if occupied or not _intensity.current.is_empty():
		return
	var hour: float = gs.in_game_hours
	_step_scripted_peaks(hour)
	if _intensity.current.is_empty():
		_check_ambient_micro_scares(gs)
		_decoy_delay -= delta
		if hour >= 1.0 and _decoy_delay <= 0.0:
			_play_decoy()
			_decoy_delay = 92.0


func _step_scripted_peaks(hour: float) -> void:
	if hour >= 2.2 and hour <= 2.85 and not triggered_micro_scares.has(&"ms07_tuan_bait_call"):
		_reserve_primary(&"phone_bait", trigger_micro_scare.bind(&"ms07_tuan_bait_call"))
	if hour >= 2.50 and not triggered_act_peaks.has(&"act1_230_surge"):
		_reserve_primary(&"breaker", trigger_act_peak.bind(&"act1_230_surge"))
	if hour >= 3.52 and not ch0_broadcast_fired:
		_reserve_primary(&"broadcast", trigger_ch0_basement_broadcast)
	if hour >= 4.75 and not triggered_act_peaks.has(&"act3_445_tremor"):
		_reserve_primary(&"incense", trigger_act_peak.bind(&"act3_445_tremor"))


func _reserve_primary(kind: StringName, activate: Callable) -> void:
	if _world_root == null:
		activate.call()
		return
	if not _intensity.reserve(kind, 6.5, 7.0, activate):
		return
	var audio := get_node_or_null("/root/AudioSynth")
	if audio == null:
		return
	if kind == &"breaker" or kind == &"incense":
		audio.play_threat_cue(kind)
		return
	var cues := {&"phone_bait": &"radio_static", &"broadcast": &"ghost_whisper"}
	audio.play_sfx(cues[kind], -5.0)


func _play_decoy() -> void:
	var audio := get_node_or_null("/root/AudioSynth")
	if audio != null:
		var cues := {&"pipe_echo": &"puddle_bubble", &"relay_click": &"switch_click", &"distant_steps": &"footstep"}
		audio.play_sfx(cues[_intensity.next_decoy()], -12.0)


func _step_stuck_hint(delta: float, gs: Node) -> void:
	var key: StringName = &""
	if gs.difficulty != &"hard" and not gs.ftue_safety_lock and _jumpscare_cooldown <= 0.0:
		if gs.fear >= 78.0 and not gs.in_hallway:
			key = &"HINT_STUCK_PANIC"
		elif _dm != null and not _dm.dp2_on:
			key = &"HINT_STUCK_INCENSE"
		elif _dm != null and not _dm.dp1_on:
			key = &"HINT_STUCK_BREAKER"
		elif _door != null and not _door.active_case.is_empty() and not bool(_door.active_case.get("tv_checked", false)):
			key = &"HINT_STUCK_VISITOR"
	if key != _stuck_key:
		_stuck_key = key
		_stuck_elapsed = 0.0
		if key.is_empty():
			_last_stuck_hint = &""
	if key.is_empty() or key == _last_stuck_hint:
		return
	_stuck_elapsed += delta
	if _stuck_elapsed >= 18.0:
		var eb := get_node_or_null("/root/EventBus")
		if eb != null:
			eb.voice_requested.emit(_t(&"GUARD_SPEAKER"), _t(key), VisualVoiceBox.P2_THOUGHT, &"blip_guard", 3.4)
		_last_stuck_hint = key



func _step_booth_intrusion(delta: float, gs: Node) -> void:
	if pending_visitor:
		if _player_in_hallway or _return_ambush_timer < 0.0:
			return
		_return_ambush_timer = maxf(0.0, _return_ambush_timer - delta)
		if _return_ambush_timer == 0.0 and _jumpscare_cooldown <= 0.0:
			var js := get_node_or_null("../JumpscareDirector") as JumpscareDirector
			if js != null and js.is_busy():
				return
			_clear_hidden_mimic()
			if js != null:
				_jumpscare_cooldown = JUMPSCARE_LOCK_SEC
				js.trigger_jumpscare_variant(&"mimic", &"mimic_under_desk", false)
			else:
				gs.modify_fear(26.0, &"booth_intrusion")
		return
	if not _player_in_hallway or _door == null or _door.active_case.is_empty() or bool(_door.active_case.get("is_real", true)):
		_unguarded_knock_time = 0.0
		return
	var has_access: bool = _door.is_open or (_dm != null and (not _dm.dp1_on or not _dm.dp2_on))
	_unguarded_knock_time = _unguarded_knock_time + delta if has_access else 0.0
	if _unguarded_knock_time < BOOTH_INTRUSION_DELAY:
		return
	_unguarded_knock_time = 0.0
	_door.clear_unattended_case(false)
	pending_visitor = true
	gs.booth_intrusions += 1
	var audio := get_node_or_null("/root/AudioSynth")
	if audio != null:
		audio.play_threat_cue(&"intrusion")
	if _world_root != null:
		_hidden_mimic = BOOTH_MIMIC_MODEL.instantiate() as Node3D
		_world_root.add_child(_hidden_mimic)
		_hidden_mimic.global_position = Vector3(0.0, -0.33, -0.63)
		_hidden_mimic.rotation.z = 0.42
		_hidden_mimic.scale = Vector3.ONE * 0.52


func _clear_hidden_mimic() -> void:
	pending_visitor = false
	_return_ambush_timer = -1.0
	if is_instance_valid(_hidden_mimic):
		_hidden_mimic.queue_free()
		_hidden_mimic = null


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
			dead_phone_kind = &"anomaly"
			_dead_phone_window = 14.0
			if audio != null:
				audio.play_sfx(&"phone_ring", -2.0)
			if eb != null:
				var pmsg: String = _t(&"SCARE_PHONE_RING")
				eb.voice_requested.emit(_t(&"GUARD_SPEAKER"), pmsg, VisualVoiceBox.P1_STORY, &"blip_guard", 3.6)
		&"ms07_tuan_bait_call":
			dead_phone_armed = true
			dead_phone_kind = &"tuan_bait"
			_dead_phone_window = 18.0
			if audio != null:
				audio.play_sfx(&"phone_ring", -1.0)
			if eb != null:
				var bmsg: String = _t(&"SCARE_PHONE_BAIT")
				eb.voice_requested.emit(_t(&"GUARD_SPEAKER"), bmsg, VisualVoiceBox.P0_CRITICAL, &"blip_guard", 4.0)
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
		return _ftue != null and _ftue.has_method("try_verify_current_visitor") and bool(_ftue.call("try_verify_current_visitor"))
	dead_phone_armed = false
	var audio := get_node_or_null("/root/AudioSynth")
	var eb := get_node_or_null("/root/EventBus")
	if dead_phone_kind == &"tuan_bait":
		if audio != null:
			audio.play_sfx(&"puddle_bubble", 0.0)
			audio.play_sfx(&"ghost_whisper", -2.0)
		if _social != null:
			_social.force_next_fake = true
		if eb != null:
			var spk: String = _t(&"SCARE_PHONE_TUAN")
			var lne: String = _t(&"SCARE_PHONE_REQUEST")
			eb.voice_requested.emit(spk, lne, VisualVoiceBox.P0_CRITICAL, &"blip_anomaly", 5.8)
		return true
	if audio != null:
		audio.play_sfx(&"wet_footstep", -1.0)
		audio.play_sfx(&"wooden_moktak", -3.0)
	if eb != null:
		var spk2: String = _t(&"SCARE_DEAD_LINE")
		eb.voice_requested.emit(spk2, _t(&"SCARE_DEAD_LINE_SOUND"), VisualVoiceBox.P0_CRITICAL, &"blip_anomaly", 2.8)
	return true


func trigger_near_miss(nm_id: StringName) -> bool:
	if triggered_near_misses.has(nm_id):
		return false
	triggered_near_misses[nm_id] = true
	var gs_nm := get_node_or_null("/root/GameState")
	if gs_nm != null and gs_nm.has_method("modify_fear"):
		gs_nm.modify_fear(12.0, nm_id)
	var audio := get_node_or_null("/root/AudioSynth")
	var eb := get_node_or_null("/root/EventBus")
	match nm_id:
		&"nm01_peephole_eye":
			if audio != null:
				audio.play_sfx_3d(&"wet_footstep", Vector3(0.0, 1.4, -2.35), 2.5)
			if eb != null:
				var m1: String = _t(&"SCARE_PEEPHOLE_EYE")
				eb.voice_requested.emit(_t(&"GUARD_SPEAKER"), m1, VisualVoiceBox.P0_CRITICAL, &"blip_guard", 4.2)
		&"nm02_tjunction_silhouette":
			if audio != null:
				audio.play_sfx_3d(&"tube_flicker", Vector3(0.0, 2.5, -8.0), 3.0)
				audio.play_sfx_3d(&"drowned_hiss", Vector3(0.0, 1.3, -8.0), 1.5)
			if eb != null:
				var m2: String = _t(&"SCARE_TJUNCTION")
				eb.voice_requested.emit(_t(&"GUARD_SPEAKER"), m2, VisualVoiceBox.P1_STORY, &"blip_guard", 4.2)
		&"nm03_mirror_phantom":
			if audio != null:
				audio.play_sfx_3d(&"ghost_whisper", Vector3(-2.4, 1.5, -8.8), 2.5)
			if eb != null:
				var m3: String = _t(&"SCARE_MIRROR_PHANTOM")
				eb.voice_requested.emit(_t(&"GUARD_SPEAKER"), m3, VisualVoiceBox.P1_STORY, &"blip_guard", 4.2)
		&"nm04_post_evidence_whisper":
			if audio != null:
				var wpos := _player.global_position + Vector3(0.0, 1.4, 0.9) if _player != null else Vector3(0.0, 1.4, -2.0)
				audio.play_sfx_3d(&"ghost_whisper", wpos, 2.5)
				audio.play_sfx_3d(&"iron_door_creak", Vector3(0.0, 1.2, -2.0), 1.0)
			if eb != null:
				var m4: String = _t(&"SCARE_EVIDENCE_WHISPER")
				eb.voice_requested.emit(_t(&"GUARD_SPEAKER"), m4, VisualVoiceBox.P1_STORY, &"blip_guard", 4.0)
		_:
			return false
	return true


func trigger_act_peak(peak_id: StringName) -> bool:
	if triggered_act_peaks.has(peak_id):
		return false
	triggered_act_peaks[peak_id] = true
	var audio := get_node_or_null("/root/AudioSynth")
	var eb := get_node_or_null("/root/EventBus")
	var gs := get_node_or_null("/root/GameState")
	match peak_id:
		&"act1_230_surge":
			if audio != null:
				audio.play_sfx(&"tube_flicker", 2.0)
				audio.play_sfx_3d(&"door_latch_heavy", Vector3(3.2, 0.2, -7.8), 3.0)
			if _player != null and _player.camera_rig != null:
				_player.camera_rig.add_trauma(0.22)
			if gs != null and gs.has_method("modify_fear"):
				gs.modify_fear(6.0, &"act1_230_surge")
			if eb != null:
				eb.crt_glitch_requested.emit(0.55)
				eb.tube_light_blinked.emit(true)
				var m1: String = _t(&"SCARE_SURGE")
				eb.voice_requested.emit(_t(&"GUARD_SPEAKER"), m1, VisualVoiceBox.P0_CRITICAL, &"blip_guard", 4.8)
		&"act2_333_ch0":
			if gs != null and gs.has_method("modify_fear"):
				gs.modify_fear(8.0, &"act2_333_ch0")
		&"act3_445_tremor":
			if audio != null:
				audio.play_sfx(&"wooden_moktak", 2.0)
				audio.play_sfx_3d(&"puddle_bubble", Vector3(4.2, 0.2, -7.2), 2.5)
			if _player != null and _player.camera_rig != null:
				_player.camera_rig.add_trauma(0.36)
			if gs != null and gs.has_method("modify_fear"):
				gs.modify_fear(8.0, &"act3_445_tremor")
			if eb != null:
				eb.crt_glitch_requested.emit(0.75)
				var m3: String = _t(&"SCARE_TREMOR")
				eb.voice_requested.emit(_t(&"GUARD_SPEAKER"), m3, VisualVoiceBox.P0_CRITICAL, &"blip_guard", 5.0)
		_:
			return false
	return true


func trigger_ch0_basement_broadcast() -> void:
	if ch0_broadcast_fired:
		return
	ch0_broadcast_fired = true
	trigger_act_peak(&"act2_333_ch0")
	var audio := get_node_or_null("/root/AudioSynth")
	if audio != null:
		audio.play_sfx_varied(&"neg_coord_screech", -2.0, 0.86, 0.96)
		audio.play_sfx(&"ghost_whisper", -1.0)
	if _radar != null:
		_radar.glitch_timer = maxf(_radar.glitch_timer, 4.5)
	var gs := get_node_or_null("/root/GameState")
	if gs != null and gs.has_method("unlock_lore"):
		gs.unlock_lore(&"LORE_SV_BK")
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		if eb.has_signal("ch0_broadcast_started"):
			eb.ch0_broadcast_started.emit(true)
		var spk: String = _t(&"SCARE_CH0_SPEAKER")
		var msg: String = _t(&"SCARE_CH0_BROADCAST")
		eb.voice_requested.emit(spk, msg, VisualVoiceBox.P0_CRITICAL, &"blip_anomaly", 6.2)


func _run_ms01_shadow(eb: Node) -> void:
	if eb != null:
		eb.voice_requested.emit(_t(&"GUARD_SPEAKER"), _t(&"SCARE_HALL_SHADOW"), VisualVoiceBox.P1_STORY, &"blip_guard", 3.2)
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
		eb.voice_requested.emit(_t(&"GUARD_SPEAKER"), _t(&"SCARE_CRT_REFLECTION"), VisualVoiceBox.P1_STORY, &"blip_guard", 3.2)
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
		eb.voice_requested.emit(_t(&"GUARD_SPEAKER"), _t(&"SCARE_DOOR_SLAM"), VisualVoiceBox.P0_CRITICAL, &"blip_guard", 3.4)


func _run_ms05_mirror_tease(eb: Node) -> void:
	if eb != null:
		eb.voice_requested.emit(_t(&"GUARD_SPEAKER"), _t(&"SCARE_MIRROR_TEASE"), VisualVoiceBox.P1_STORY, &"blip_guard", 3.5)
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
	var c := _take_returning_mimic(gs.elapsed_real_sec)
	var is_returning_mimic: bool = not c.is_empty()
	if c.is_empty():
		c = _social.generate_case(gs.in_game_hours, _dm.dp1_on, _dm.dp2_on, not _dm.dp2_on)
	var stage: ShiftConfig.VerificationStage = gs.get_verification_stage()
	if stage == ShiftConfig.VerificationStage.HANDOVER and not is_returning_mimic:
		_make_safe_handover_case(c)
	elif stage >= ShiftConfig.VerificationStage.SUBTLE and not bool(c.get("is_real", false)):
		c["fast_knock"] = false
	c["verification_stage"] = stage
	_door.present_case(c)


func _make_safe_handover_case(data: Dictionary) -> void:
	var profile := data.get("npc") as NpcProfile
	if not bool(data.get("rule_violated", false)) and profile != null:
		data["is_real"] = true
	else:
		for resident: NpcProfile in _social.npcs:
			if not _social.is_npc_forbidden(resident.npc_id, 0.0, true, true):
				data["npc"] = resident
				data.erase("dialogue_override")
				data["is_real"] = true
				break
	data.merge({"mimic_type": &"", "fast_knock": false, "evidence_ok": true,
		"doppelganger": false, "rule_violated": false}, true)


func _schedule_mimic_return(npc_id: StringName, elapsed_sec: float) -> void:
	if npc_id.is_empty() or not _returning_mimic_id.is_empty() or _return_rng.randf() >= MIMIC_RETURN_CHANCE:
		return
	_returning_mimic_id = npc_id
	_returning_mimic_due_sec = elapsed_sec + MIMIC_RETURN_DELAY_SEC


func _take_returning_mimic(elapsed_sec: float) -> Dictionary:
	if _returning_mimic_id.is_empty() or elapsed_sec < _returning_mimic_due_sec:
		return {}
	var npc_id: StringName = _returning_mimic_id
	_returning_mimic_id = &""
	for profile: NpcProfile in _social.npcs:
		if profile.npc_id != npc_id:
			continue
		var loc: Node = get_node_or_null("/root/Loc")
		var lines: PackedStringArray = profile.get_dialogues_localized(loc != null and bool(loc.is_en()))
		return {
			"npc": profile,
			"dialogue_override": lines[0] if not lines.is_empty() else profile.dialogue,
			"is_real": false,
			"mimic_type": &"doppelganger",
			"fast_knock": false,
			"evidence_ok": true,
			"doppelganger": true,
			"rule_violated": false,
		}
	return {}


func _t(key: StringName) -> String:
	var loc := get_node_or_null("/root/Loc")
	return str(loc.t(key)) if loc != null else String(key)
