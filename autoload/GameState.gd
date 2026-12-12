extends Node

const SAVE_PATH := "user://toadoam_save.cfg"
const PlaytestTelemetryScript = preload("res://scripts/playtest_telemetry.gd")
const INCENSE_STICKS_PER_BUNDLE: int = 3
const MAX_INCENSE_STICKS: int = 2 * INCENSE_STICKS_PER_BUNDLE
const MAX_SPARE_FUSES: int = 2
const HALLWAY_FEAR_PER_SECOND: float = 0.26

const DIFF_ORDER: Array[StringName] = [&"easy", &"normal", &"hard"]
const DIFF_PROFILES := {
	&"easy": {"wake_mult": 0.55, "dp_life_mult": 1.65, "max_events": 1, "complain_strike": 25.0, "radar_sweet_mult": 1.45, "puddle_banish_sec": 0.45, "puddle_submerge_sec": 16.0, "dp2_prewarn_sec": 14.0, "rule_count": 2, "false_relief_chance": 0.30},
	&"normal": {"wake_mult": 1.00, "dp_life_mult": 1.00, "max_events": 2, "complain_strike": 34.0, "radar_sweet_mult": 1.00, "puddle_banish_sec": 0.75, "puddle_submerge_sec": 12.0, "dp2_prewarn_sec": 10.0, "rule_count": 2, "false_relief_chance": 0.45},
	&"hard": {"wake_mult": 1.35, "dp_life_mult": 0.72, "max_events": 2, "complain_strike": 50.0, "radar_sweet_mult": 0.78, "puddle_banish_sec": 1.10, "puddle_submerge_sec": 8.0, "dp2_prewarn_sec": 7.0, "rule_count": 3, "false_relief_chance": 0.65},
}

var config: ShiftConfig = ShiftConfig.new()
var shift_mode: StringName = &"standard"
var difficulty: StringName = &"normal"
var shift_active: bool = false
var shift_ended_flag: bool = false
var seed_val: int = 0
var play_cold_open: bool = false

var elapsed_real_sec: float = 0.0
var in_game_hours: float = 0.0
var current_hour: int = 0

var wakefulness: float = 100.0
var wake_state: StringName = &"NORMAL"
var fear: float = 0.0
var fear_state: StringName = &"CALM"
var in_hallway: bool = false
var missed_residents: int = 0
var booth_intrusions: int = 0
var _door_report: Dictionary = {}
var _last_ending_id: StringName = &""
var complain: float = 0.0
var neg_coord_hits: int = 0
var best_endless_hours: float = 0.0
var incense_sticks: int = INCENSE_STICKS_PER_BUNDLE
var spare_fuses: int = 0
var last_door_sabotage: StringName = &""
var verification_calls_left: int = 0

var unlocked_lore: Array[StringName] = []
var muddy_log_found: bool = false
var real_residents_helped: int = 0
var drowned_strikes: int = 0
var scare_decks: Dictionary = {}
var inspect_time_scale: float = 1.0
var ftue_safety_lock: bool = false
var ftue_clock_hold: bool = false
const FTUE_HOLD_HOURS: float = 0.995
var shown_hints: Dictionary = {}
var collected_evidence: Array[StringName] = []
var run_evidence: Array[StringName] = []
var unlocked_endings: Array[StringName] = []

var user_mouse_sens: float = 0.0022
var user_master_vol: float = 0.85
var user_ambient_vol: float = 0.80
var user_sfx_vol: float = 0.90
var user_scare_vol: float = 0.90
var user_gamma: float = 1.0
var user_fov: float = 72.0
var user_psx_intensity: float = 1.0
var user_reduce_flashing: bool = false
var user_fullscreen: bool = true
var user_frame_cap: int = 0
var user_vsync: bool = true
var user_show_prompts: bool = true
var user_subtitle_size: int = 16
var user_subtitle_bg: float = 0.86
var user_sfx_captions: bool = false
var user_shake_enabled: bool = true
var user_lang: StringName = &"vi"
var shifts_played: int = 0


func _ready() -> void:
	load_best_record()
	load_settings()
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.door_decision_made.connect(_record_door_decision)
		if DisplayServer.get_name() != "headless":
			var telemetry := PlaytestTelemetryScript.new()
			telemetry.name = "PlaytestTelemetry"
			add_child(telemetry)
			telemetry.bind(self, eb)
	apply_video_settings(not OS.has_feature("editor"))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		var k := event as InputEventKey
		if k.physical_keycode == KEY_F11 or (k.physical_keycode == KEY_ENTER and k.alt_pressed):
			var cur := DisplayServer.window_get_mode()
			var nxt := DisplayServer.WINDOW_MODE_WINDOWED if (cur == DisplayServer.WINDOW_MODE_FULLSCREEN or cur == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN) else DisplayServer.WINDOW_MODE_FULLSCREEN
			DisplayServer.window_set_mode(nxt)
			user_fullscreen = nxt == DisplayServer.WINDOW_MODE_FULLSCREEN
			save_settings()
			get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if shift_active and not shift_ended_flag:
		advance_time(delta)


func set_difficulty(new_diff: StringName) -> void:
	var d: StringName = new_diff if DIFF_PROFILES.has(new_diff) else &"normal"
	difficulty = d
	save_settings()
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.difficulty_changed.emit(difficulty)


func cycle_difficulty() -> StringName:
	var idx := DIFF_ORDER.find(difficulty)
	var nxt := DIFF_ORDER[(idx + 1) % DIFF_ORDER.size()]
	set_difficulty(nxt)
	return difficulty


func get_diff_param(key: String, fallback: Variant) -> Variant:
	var prof: Dictionary = DIFF_PROFILES.get(difficulty, DIFF_PROFILES[&"normal"])
	return prof.get(key, fallback)


func get_hourly_tension_mult(h_override: float = -1.0) -> float:
	var h: float = in_game_hours if h_override < 0.0 else h_override
	if h < 1.0:
		return 0.72
	if h < 3.15:
		return lerpf(0.85, 1.16, clampf((h - 1.0) / 2.15, 0.0, 1.0))
	if h <= 3.42:
		return 0.48 # 3:15 - 3:25..3:35 AM eerie silence trough for CH-0 Basement B1 broadcast
	if h < 5.88:
		return lerpf(1.18, 1.42, clampf((h - 3.42) / 2.46, 0.0, 1.0))
	return 0.35


func get_verification_stage() -> ShiftConfig.VerificationStage:
	return ShiftConfig.verification_stage_at(in_game_hours)


func permits_phone_verification() -> bool:
	return not ftue_safety_lock and get_verification_stage() >= ShiftConfig.VerificationStage.PHONE


func spend_verification_call() -> bool:
	if not shift_active or not permits_phone_verification() or verification_calls_left <= 0:
		return false
	verification_calls_left -= 1
	return true


func unlock_lore(lore_id: StringName) -> bool:
	if lore_id.is_empty() or unlocked_lore.has(lore_id):
		return false
	unlocked_lore.append(lore_id)
	if lore_id == &"LORE_MUDDY_LOG":
		muddy_log_found = true
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.lore_unlocked.emit(lore_id, unlocked_lore.size())
	return true


func start_shift(mode: StringName = &"standard", p_seed: int = 0) -> void:
	shift_mode = mode
	seed_val = p_seed if p_seed != 0 else randi()
	shift_active = true
	shift_ended_flag = false
	elapsed_real_sec = 0.0
	in_game_hours = 0.0
	current_hour = 0
	wakefulness = config.wake_max
	wake_state = &"NORMAL"
	fear = 0.0
	fear_state = &"CALM"
	in_hallway = false
	missed_residents = 0
	booth_intrusions = 0
	_door_report = {"correct": 0, "incorrect": 0, "wrongly_rejected": [], "rejected": 0}
	_last_ending_id = &""
	complain = 0.0
	neg_coord_hits = 0
	incense_sticks = INCENSE_STICKS_PER_BUNDLE
	spare_fuses = 0
	last_door_sabotage = &""
	verification_calls_left = 3 if difficulty == &"easy" else 2
	unlocked_lore = [&"LORE_DIARY_0"]
	muddy_log_found = false
	real_residents_helped = 0
	drowned_strikes = 0
	inspect_time_scale = 1.0
	ftue_safety_lock = false
	ftue_clock_hold = false
	shown_hints.clear()
	run_evidence.clear()

	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.shift_started.emit(shift_mode, seed_val)
		eb.hour_changed.emit(0)
		eb.wakefulness_changed.emit(wakefulness, wake_state)
		eb.fear_changed.emit(fear, fear_state)
		eb.complain_changed.emit(complain)


func receive_incense_bundle() -> void:
	incense_sticks = mini(incense_sticks + INCENSE_STICKS_PER_BUNDLE, MAX_INCENSE_STICKS)


func take_incense_stick() -> bool:
	if incense_sticks == 0:
		return false
	incense_sticks -= 1
	return true


func receive_spare_fuse() -> void:
	spare_fuses = mini(spare_fuses + 1, MAX_SPARE_FUSES)


func take_spare_fuse() -> bool:
	if spare_fuses == 0:
		return false
	spare_fuses -= 1
	return true


func get_seconds_per_hour() -> float:
	var sd := get_node_or_null("/root/ShaderDirector")
	var fast: bool = sd != null and sd.fast_test_mode
	return config.seconds_for_hour(int(floorf(in_game_hours)), fast)


func collect_evidence(ev_id: StringName) -> bool:
	if ev_id.is_empty():
		return false
	var is_new_run := not run_evidence.has(ev_id)
	if is_new_run:
		run_evidence.append(ev_id)
	var is_new_perm := not collected_evidence.has(ev_id)
	if is_new_perm:
		collected_evidence.append(ev_id)
		save_settings()
	if ev_id == &"EV_12" or (run_evidence.size() >= 2 and real_residents_helped >= 2):
		unlock_lore(&"LORE_MUDDY_LOG")
	var eb := get_node_or_null("/root/EventBus")
	if eb != null and eb.has_signal("evidence_collected"):
		eb.evidence_collected.emit(ev_id, collected_evidence.size(), run_evidence.size())
	return is_new_run or is_new_perm


func set_document_inspect_dilation(is_open: bool, doc_kind: StringName = &"rules") -> void:
	if not is_open:
		inspect_time_scale = 1.0
	elif doc_kind == &"manual":
		inspect_time_scale = 0.0
	else:
		inspect_time_scale = float(ShiftConfig.NOTE_READING_TIME_SCALE.get(difficulty, 0.20))


func get_effective_time_scale() -> float:
	return clampf(inspect_time_scale, 0.0, 1.0)


func try_show_first_hint(hint_id: StringName, vi_msg: String, en_msg: String) -> bool:
	if difficulty == &"hard" or shown_hints.has(hint_id):
		return false
	shown_hints[hint_id] = true
	var eb := get_node_or_null("/root/EventBus")
	var loc := get_node_or_null("/root/Loc")
	if eb != null:
		var txt: String = str(loc.tr_pair(vi_msg, en_msg)) if loc != null else vi_msg
		var spk: String = str(loc.t(&"SPEAKER_GUARD")) if loc != null else "Guard"
		eb.voice_requested.emit(spk, txt, 1, &"blip_guard", 5.5)
	return true


func advance_time(delta: float) -> void:
	if not shift_active or shift_ended_flag or delta <= 0.0:
		return
	var eff_delta := delta * get_effective_time_scale()
	if eff_delta <= 0.0:
		return
	var remaining: float = eff_delta
	var wake_loss: float = 0.0
	while remaining > 0.0:
		var hour: int = int(floorf(in_game_hours))
		if shift_mode != &"endless" and hour >= config.total_hours:
			end_shift(&"dawn_6am")
			return
		var seconds_per_hour: float = get_seconds_per_hour()
		var hold_active: bool = ftue_clock_hold and shift_mode == &"standard" and hour < 1
		var target_hours: float = FTUE_HOLD_HOURS if hold_active else float(hour + 1)
		var seconds_to_boundary: float = maxf(0.0, (target_hours - in_game_hours) * seconds_per_hour)
		var consumed: float = minf(remaining, seconds_to_boundary)
		var reached_hour: bool = remaining + 0.000001 >= seconds_to_boundary
		in_game_hours = target_hours if reached_hour else in_game_hours + consumed / seconds_per_hour
		elapsed_real_sec += consumed
		remaining -= consumed
		if hold_active and reached_hour:
			remaining = 0.0
			break
		var decay_rate: float = config.wake_decay_4am_per_min if hour >= 4 else config.wake_decay_per_min
		wake_loss += decay_rate * consumed / 60.0
		if int(in_game_hours) != current_hour:
			_publish_hour()
		if shift_mode != &"endless" and in_game_hours >= float(config.total_hours):
			end_shift(&"dawn_6am")
			return

	if ftue_safety_lock:
		return
	if shift_mode == &"full_moon":
		wake_loss *= config.full_moon_decay_mult
	modify_wakefulness(-wake_loss * float(get_diff_param("wake_mult", 1.0)), &"decay")
	if in_hallway and shift_active:
		modify_fear(HALLWAY_FEAR_PER_SECOND * eff_delta, &"hallway")


func _publish_hour() -> void:
	current_hour = int(floorf(in_game_hours))
	var eb: Node = get_node_or_null("/root/EventBus")
	if eb != null:
		eb.hour_changed.emit(current_hour)
	if shift_mode == &"endless":
		save_best_record()


func modify_wakefulness(delta: float, _reason: StringName = &"") -> void:
	if shift_ended_flag:
		return
	wakefulness = clampf(wakefulness + delta, 0.0, config.wake_max)
	wake_state = _compute_wake_state(wakefulness)
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.wakefulness_changed.emit(wakefulness, wake_state)
	if wakefulness <= 0.0 and shift_active:
		trigger_sleeper_penalty()


func modify_fear(delta: float, _reason: StringName = &"") -> void:
	if shift_ended_flag:
		return
	fear = clampf(fear + delta, 0.0, 100.0)
	fear_state = _compute_fear_state(fear)
	var eb := get_node_or_null("/root/EventBus")
	if eb != null and eb.has_signal("fear_changed"):
		eb.fear_changed.emit(fear, fear_state)
	if fear >= 100.0 and shift_active:
		end_shift(&"insane", {"reason": "fear_100"})


func get_madness_haze() -> float:
	return clampf((fear - 45.0) / 50.0, 0.0, 1.0)


func get_panic_intensity() -> float:
	return clampf((fear - 65.0) / 35.0, 0.0, 1.0) if shift_active else 0.0


func modify_complain(delta: float) -> void:
	if shift_ended_flag:
		return
	complain = clampf(complain + delta, 0.0, config.complain_max)
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.complain_changed.emit(complain)
	if complain >= config.complain_max and shift_active:
		end_shift(&"madman")


func trigger_sleeper_penalty() -> void:
	in_game_hours += 0.5
	current_hour = int(floorf(in_game_hours))
	wakefulness = 35.0
	wake_state = _compute_wake_state(wakefulness)
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.hour_changed.emit(current_hour)
		eb.wakefulness_changed.emit(wakefulness, wake_state)
		eb.jumpscare_requested.emit(&"sleeper", false)


func record_ending_unlocked(ending_code: StringName) -> void:
	if ending_code.is_empty() or unlocked_endings.has(ending_code):
		return
	unlocked_endings.append(ending_code)
	save_settings()


func resolve_ending_code(ending_id: StringName, p_neg_hits: int, p_muddy_log: bool) -> StringName:
	match ending_id:
		&"dawn_6am":
			if p_neg_hits >= 2:
				return &"1B"
			if p_muddy_log:
				return &"1C"
			return &"1A"
		&"madman":
			return &"2"
		&"insane":
			return &"4"
		_:
			return &"3"


func end_shift(ending_id: StringName, extra: Dictionary = {}) -> void:
	if shift_ended_flag:
		return
	shift_ended_flag = true
	shift_active = false
	_last_ending_id = ending_id
	shifts_played += 1
	var e_code := resolve_ending_code(ending_id, neg_coord_hits, muddy_log_found)
	var new_ending: bool = not unlocked_endings.has(e_code)
	record_ending_unlocked(e_code)
	save_settings()
	if shift_mode == &"endless":
		save_best_record()
	var stats := {
		"mode": shift_mode,
		"difficulty": difficulty,
		"hours": in_game_hours,
		"elapsed_sec": elapsed_real_sec,
		"complain": complain,
		"fear": fear,
		"neg_coord_hits": neg_coord_hits,
		"muddy_log_found": muddy_log_found,
		"has_basement_report": run_evidence.has(&"EV_12"),
		"lore_count": unlocked_lore.size(),
		"door_report": _door_report,
		"missed_residents": missed_residents,
		"booth_intrusions": booth_intrusions,
		"new_ending": new_ending,
		"ending_count": unlocked_endings.size(),
	}
	stats.merge(extra, true)
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.shift_ended.emit(ending_id, stats)


func _record_door_decision(opened: bool, is_real: bool, npc_id: StringName) -> void:
	if _door_report.is_empty() or (not shift_active and not (_last_ending_id == &"madman" and is_real and not opened)):
		return
	var bucket: String = "correct" if opened == is_real else "incorrect"
	_door_report[bucket] = int(_door_report[bucket]) + 1
	if not opened:
		_door_report["rejected"] = int(_door_report["rejected"]) + 1
	if not opened and is_real:
		var rejected: Array = _door_report["wrongly_rejected"]
		if not rejected.has(npc_id):
			rejected.append(npc_id)


func set_mouse_sensitivity(mult: float) -> void:
	user_mouse_sens = clampf(0.0022 * mult, 0.0006, 0.0055)
	save_settings()


func set_gamma(val: float) -> void:
	user_gamma = clampf(val, 0.75, 1.40)
	var sd := get_node_or_null("/root/ShaderDirector")
	if sd != null and sd.has_method("set_gamma"):
		sd.set_gamma(user_gamma)
	save_settings()


func apply_video_settings(change_window: bool = true) -> void:
	user_fov = clampf(user_fov, 60.0, 100.0)
	user_psx_intensity = clampf(user_psx_intensity, 0.0, 1.0)
	user_frame_cap = clampi(user_frame_cap, 0, 240)
	Engine.max_fps = user_frame_cap
	RenderingServer.global_shader_parameter_set(&"psx_presentation", user_psx_intensity)
	RenderingServer.global_shader_parameter_set(&"reduce_flashing", user_reduce_flashing)
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if user_vsync else DisplayServer.VSYNC_DISABLED)
		if change_window:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if user_fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)


func get_gameplay_fov(base: float) -> float:
	return clampf(base + user_fov - 72.0, 42.0, 108.0)


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)
	cfg.set_value("settings", "mouse_sens", user_mouse_sens)
	cfg.set_value("settings", "master_vol", user_master_vol)
	cfg.set_value("settings", "ambient_vol", user_ambient_vol)
	cfg.set_value("settings", "sfx_vol", user_sfx_vol)
	cfg.set_value("settings", "scare_vol", user_scare_vol)
	cfg.set_value("settings", "gamma", user_gamma)
	cfg.set_value("video", "fov", user_fov)
	cfg.set_value("video", "psx_intensity", user_psx_intensity)
	cfg.set_value("video", "reduce_flashing", user_reduce_flashing)
	cfg.set_value("video", "fullscreen", user_fullscreen)
	cfg.set_value("video", "frame_cap", user_frame_cap)
	cfg.set_value("video", "vsync", user_vsync)
	cfg.set_value("accessibility", "prompts", user_show_prompts)
	cfg.set_value("accessibility", "subtitle_size", user_subtitle_size)
	cfg.set_value("accessibility", "subtitle_background", user_subtitle_bg)
	cfg.set_value("accessibility", "sfx_captions", user_sfx_captions)
	cfg.set_value("settings", "shake", user_shake_enabled)
	cfg.set_value("settings", "lang", String(user_lang))
	cfg.set_value("settings", "difficulty", String(difficulty))
	cfg.set_value("progress", "shifts_played", shifts_played)
	var ev_strs: PackedStringArray = []
	for eid in collected_evidence:
		ev_strs.append(String(eid))
	cfg.set_value("collection", "evidence_ids", Array(ev_strs))
	var end_strs: PackedStringArray = []
	for ecode in unlocked_endings:
		end_strs.append(String(ecode))
	cfg.set_value("collection", "endings", Array(end_strs))
	cfg.save(SAVE_PATH)


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		user_mouse_sens = float(cfg.get_value("settings", "mouse_sens", 0.0022))
		user_master_vol = float(cfg.get_value("settings", "master_vol", 0.85))
		user_ambient_vol = float(cfg.get_value("settings", "ambient_vol", 0.80))
		user_sfx_vol = float(cfg.get_value("settings", "sfx_vol", 0.90))
		user_scare_vol = float(cfg.get_value("settings", "scare_vol", 0.90))
		user_gamma = float(cfg.get_value("settings", "gamma", 1.0))
		user_fov = float(cfg.get_value("video", "fov", 72.0))
		user_psx_intensity = float(cfg.get_value("video", "psx_intensity", 1.0))
		user_reduce_flashing = bool(cfg.get_value("video", "reduce_flashing", false))
		user_fullscreen = bool(cfg.get_value("video", "fullscreen", true))
		user_frame_cap = int(cfg.get_value("video", "frame_cap", 0))
		user_vsync = bool(cfg.get_value("video", "vsync", true))
		user_show_prompts = bool(cfg.get_value("accessibility", "prompts", true))
		user_subtitle_size = clampi(int(cfg.get_value("accessibility", "subtitle_size", 16)), 14, 26)
		user_subtitle_bg = clampf(float(cfg.get_value("accessibility", "subtitle_background", 0.86)), 0.0, 1.0)
		user_sfx_captions = bool(cfg.get_value("accessibility", "sfx_captions", false))
		user_shake_enabled = bool(cfg.get_value("settings", "shake", true))
		var saved_lang := StringName(str(cfg.get_value("settings", "lang", "vi")))
		user_lang = &"en" if saved_lang == &"en" else &"vi"
		var saved_diff := StringName(str(cfg.get_value("settings", "difficulty", "normal")))
		difficulty = saved_diff if DIFF_PROFILES.has(saved_diff) else &"normal"
		shifts_played = int(cfg.get_value("progress", "shifts_played", 0))
		collected_evidence.clear()
		var saved_evs: Variant = cfg.get_value("collection", "evidence_ids", [])
		if saved_evs is Array:
			for item in saved_evs:
				var sn := StringName(str(item))
				if not sn.is_empty() and not collected_evidence.has(sn):
					collected_evidence.append(sn)
		unlocked_endings.clear()
		var saved_ends: Variant = cfg.get_value("collection", "endings", [])
		if saved_ends is Array:
			for item2 in saved_ends:
				var sn2 := StringName(str(item2))
				if not sn2.is_empty() and not unlocked_endings.has(sn2):
					unlocked_endings.append(sn2)


func save_best_record() -> void:
	if in_game_hours > best_endless_hours:
		best_endless_hours = in_game_hours
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)
	cfg.set_value("endless", "best_hours", best_endless_hours)
	cfg.save(SAVE_PATH)


func load_best_record() -> float:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		best_endless_hours = float(cfg.get_value("endless", "best_hours", 0.0))
	return best_endless_hours


func get_formatted_clock() -> String:
	var total_mins: int = int(floorf(in_game_hours * 60.0))
	var h: int = (total_mins / 60) % 24
	var m: int = total_mins % 60
	var disp_h: int = 12 if h == 0 else (h if h <= 12 else h - 12)
	var ampm: String = "AM" if h < 12 else "PM"
	return "%02d:%02d %s" % [disp_h, m, ampm]


func _compute_wake_state(val: float) -> StringName:
	if val <= 0.0:
		return &"ASLEEP"
	if val < 25.0:
		return &"CRITICAL"
	if val <= 50.0:
		return &"DROWSY"
	return &"NORMAL"


func _compute_fear_state(val: float) -> StringName:
	if val >= 88.0:
		return &"MADNESS"
	if val >= 65.0:
		return &"PANIC"
	if val >= 35.0:
		return &"NERVOUS"
	return &"CALM"
