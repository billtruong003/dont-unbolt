class_name DefenseManager
extends Node

const BOTH_DOWN_FATAL_SEC: float = 25.0
const INCENSE_BURN_MIN_SEC: float = 195.0
const INCENSE_BURN_MAX_SEC: float = 225.0
const FRESH_FUSE_LIFE_MULT: float = 1.45
const GameStateScript = preload("res://autoload/GameState.gd")

var dp1_on: bool = true
var dp2_on: bool = true
var dp1_durability: float = 1.0
var dp2_durability: float = 1.0
var dp1_cycle_sec: float = 85.0
var dp2_cycle_sec: float = 210.0
var dp2_prewarn_emitted: bool = false

var door_knock_active: bool = false
var both_down_elapsed: float = 0.0
var fatal_triggered: bool = false

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	init_seed(12345)


func _process(delta: float) -> void:
	step(delta)


func _get_life_mult() -> float:
	var gs := get_node_or_null("/root/GameState")
	if gs != null and gs.has_method("get_diff_param"):
		return float(gs.get_diff_param("dp_life_mult", 1.0))
	return 1.0


func _get_max_events() -> int:
	var gs := get_node_or_null("/root/GameState")
	if gs != null and gs.has_method("get_diff_param"):
		return int(gs.get_diff_param("max_events", 2))
	return 2


func _get_prewarn_sec() -> float:
	var gs := get_node_or_null("/root/GameState")
	if gs != null and gs.has_method("get_diff_param"):
		return float(gs.get_diff_param("dp2_prewarn_sec", 10.0))
	return 10.0


func init_seed(seed_val: int) -> void:
	_rng.seed = seed_val
	dp1_on = true
	dp2_on = true
	dp1_durability = 1.0
	dp2_durability = 1.0
	dp2_prewarn_emitted = false
	var lm := _get_life_mult()
	dp1_cycle_sec = _rng.randf_range(105.0, 135.0) * lm
	dp2_cycle_sec = _rng.randf_range(INCENSE_BURN_MIN_SEC, INCENSE_BURN_MAX_SEC) * lm
	both_down_elapsed = 0.0
	fatal_triggered = false
	_emit_state(&"dp1", dp1_on, dp1_durability)
	_emit_state(&"dp2", dp2_on, dp2_durability)


func step(delta: float) -> void:
	if fatal_triggered or delta <= 0.0:
		return
	var gs := get_node_or_null("/root/GameState")
	var t_scale: float = float(gs.get_effective_time_scale()) if (gs != null and gs.has_method("get_effective_time_scale")) else 1.0
	var eff_dt := delta * t_scale
	if eff_dt <= 0.0:
		return
	var mult: float = 0.45 if door_knock_active else 1.0
	if gs != null and gs.shift_active and gs.has_method("get_hourly_tension_mult"):
		mult *= clampf(float(gs.get_hourly_tension_mult()), 0.55, 1.35)
	var no_double_fault := (_get_max_events() <= 1)
	var ftue_locked := gs != null and ("ftue_safety_lock" in gs) and bool(gs.ftue_safety_lock)

	if dp1_on and not ftue_locked:
		var floor_d1 := 0.10 if (no_double_fault and (not dp2_on or door_knock_active)) else 0.0
		dp1_durability = maxf(floor_d1, dp1_durability - (eff_dt * mult) / maxf(dp1_cycle_sec, 1.0))
		if dp1_durability <= 0.0:
			dp1_on = false
			_emit_state(&"dp1", false, 0.0)

	if dp2_on and not ftue_locked:
		var floor_d2 := 0.10 if (no_double_fault and (not dp1_on or door_knock_active)) else 0.0
		dp2_durability = maxf(floor_d2, dp2_durability - (eff_dt * mult) / maxf(dp2_cycle_sec, 1.0))
		var sec_left := dp2_durability * dp2_cycle_sec
		if not dp2_prewarn_emitted and dp2_durability > 0.0 and sec_left <= _get_prewarn_sec():
			dp2_prewarn_emitted = true
			var eb_pw := get_node_or_null("/root/EventBus")
			if eb_pw != null:
				eb_pw.dp2_prewarning.emit(sec_left)
		if dp2_durability <= 0.0:
			dp2_on = false
			_emit_state(&"dp2", false, 0.0)

	if not dp1_on and not dp2_on:
		both_down_elapsed += eff_dt
		var left: float = maxf(0.0, BOTH_DOWN_FATAL_SEC - both_down_elapsed)
		var eb := get_node_or_null("/root/EventBus")
		if eb != null:
			eb.both_dp_down_countdown.emit(left)
		if both_down_elapsed >= BOTH_DOWN_FATAL_SEC:
			fatal_triggered = true
			if eb != null:
				eb.jumpscare_requested.emit(&"shrine_keeper", true)
	else:
		both_down_elapsed = 0.0


func repair_dp(dp_id: StringName) -> void:
	var lm := _get_life_mult()
	var gs := get_node_or_null("/root/GameState") as GameStateScript
	if dp_id == &"dp1":
		if not dp1_on and gs != null and gs.shift_active and gs.take_spare_fuse():
			lm *= FRESH_FUSE_LIFE_MULT
		dp1_durability = 1.0
		dp1_on = true
		dp1_cycle_sec = _rng.randf_range(105.0, 135.0) * lm
		_emit_state(&"dp1", true, 1.0)
	elif dp_id == &"dp2":
		if dp2_on or (gs != null and gs.shift_active and not gs.take_incense_stick()):
			return
		dp2_durability = 1.0
		dp2_on = true
		dp2_prewarn_emitted = false
		dp2_cycle_sec = _rng.randf_range(INCENSE_BURN_MIN_SEC, INCENSE_BURN_MAX_SEC) * lm
		_emit_state(&"dp2", true, 1.0)
	both_down_elapsed = 0.0


func trip_dp(dp_id: StringName) -> void:
	if dp_id == &"dp1":
		dp1_durability = 0.0
		dp1_on = false
		_emit_state(&"dp1", false, 0.0)
	elif dp_id == &"dp2":
		dp2_durability = 0.0
		dp2_on = false
		dp2_prewarn_emitted = true
		_emit_state(&"dp2", false, 0.0)


func sabotage_from_mimic(mimic_type: StringName) -> StringName:
	var tea := get_node_or_null("../TeaCigaretteController") as TeaCigaretteController
	if mimic_type == &"wrong_evidence" and tea != null and tea.tea_cups > 0:
		tea.spill_half_tea()
		return &"tea"
	if dp2_on and (mimic_type != &"ch2_phantom" or not dp1_on):
		trip_dp(&"dp2")
		return &"dp2"
	if dp1_on:
		trip_dp(&"dp1")
		return &"dp1"
	if tea != null and tea.tea_cups > 0:
		tea.spill_half_tea()
		return &"tea"
	var gs := get_node_or_null("/root/GameState") as GameStateScript
	if gs != null and gs.take_incense_stick():
		_emit_state(&"dp2", false, 0.0)
		return &"incense_stock"
	return &""


func _emit_state(dp_id: StringName, is_on: bool, durability: float) -> void:
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.dp_state_changed.emit(dp_id, is_on, durability)
