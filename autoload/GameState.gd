extends Node

const SAVE_PATH := "user://toadoam_save.cfg"

var config: ShiftConfig = ShiftConfig.new()
var shift_mode: StringName = &"standard"
var shift_active: bool = false
var shift_ended_flag: bool = false
var seed_val: int = 0
var play_cold_open: bool = false

var elapsed_real_sec: float = 0.0
var in_game_hours: float = 0.0
var current_hour: int = 0

var wakefulness: float = 100.0
var wake_state: StringName = &"NORMAL"
var complain: float = 0.0
var neg_coord_hits: int = 0
var best_endless_hours: float = 0.0

var user_mouse_sens: float = 0.0022
var user_master_vol: float = 0.85
var user_gamma: float = 1.0
var user_shake_enabled: bool = true
var shifts_played: int = 0


func _ready() -> void:
	load_best_record()
	load_settings()


func _process(delta: float) -> void:
	if shift_active and not shift_ended_flag:
		advance_time(delta)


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
	complain = 0.0
	neg_coord_hits = 0

	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.shift_started.emit(shift_mode, seed_val)
		eb.hour_changed.emit(0)
		eb.wakefulness_changed.emit(wakefulness, wake_state)
		eb.complain_changed.emit(complain)


func get_seconds_per_hour() -> float:
	var sd := get_node_or_null("/root/ShaderDirector")
	var fast: bool = sd != null and sd.fast_test_mode
	var total_sec: float = config.fast_test_duration_sec if fast else config.shift_duration_sec
	return total_sec / float(config.total_hours)


func advance_time(delta: float) -> void:
	if not shift_active or shift_ended_flag or delta <= 0.0:
		return
	elapsed_real_sec += delta
	var sec_per_hour: float = get_seconds_per_hour()
	in_game_hours += delta / sec_per_hour

	var new_hour: int = int(floorf(in_game_hours))
	if new_hour != current_hour:
		current_hour = new_hour
		var eb := get_node_or_null("/root/EventBus")
		if eb != null:
			eb.hour_changed.emit(current_hour)
		if shift_mode == &"endless":
			save_best_record()

	if shift_mode != &"endless" and in_game_hours >= float(config.total_hours):
		end_shift(&"dawn_6am")
		return

	var base_rate_per_min: float = config.wake_decay_4am_per_min if in_game_hours >= 4.0 else config.wake_decay_per_min
	if shift_mode == &"full_moon":
		base_rate_per_min *= config.full_moon_decay_mult
	modify_wakefulness(-(base_rate_per_min / 60.0) * delta, &"decay")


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


func end_shift(ending_id: StringName, extra: Dictionary = {}) -> void:
	if shift_ended_flag:
		return
	shift_ended_flag = true
	shift_active = false
	shifts_played += 1
	save_settings()
	if shift_mode == &"endless":
		save_best_record()
	var stats := {
		"mode": shift_mode,
		"hours": in_game_hours,
		"elapsed_sec": elapsed_real_sec,
		"complain": complain,
		"neg_coord_hits": neg_coord_hits,
	}
	stats.merge(extra, true)
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.shift_ended.emit(ending_id, stats)


func set_mouse_sensitivity(mult: float) -> void:
	user_mouse_sens = clampf(0.0022 * mult, 0.0006, 0.0055)
	save_settings()


func set_gamma(val: float) -> void:
	user_gamma = clampf(val, 0.75, 1.40)
	var sd := get_node_or_null("/root/ShaderDirector")
	if sd != null and sd.has_method("set_gamma"):
		sd.set_gamma(user_gamma)
	save_settings()


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)
	cfg.set_value("settings", "mouse_sens", user_mouse_sens)
	cfg.set_value("settings", "master_vol", user_master_vol)
	cfg.set_value("settings", "gamma", user_gamma)
	cfg.set_value("settings", "shake", user_shake_enabled)
	cfg.set_value("progress", "shifts_played", shifts_played)
	cfg.save(SAVE_PATH)


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		user_mouse_sens = float(cfg.get_value("settings", "mouse_sens", 0.0022))
		user_master_vol = float(cfg.get_value("settings", "master_vol", 0.85))
		user_gamma = float(cfg.get_value("settings", "gamma", 1.0))
		user_shake_enabled = bool(cfg.get_value("settings", "shake", true))
		shifts_played = int(cfg.get_value("progress", "shifts_played", 0))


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
