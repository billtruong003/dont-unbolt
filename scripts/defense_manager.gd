class_name DefenseManager
extends Node

const BOTH_DOWN_FATAL_SEC: float = 25.0

var dp1_on: bool = true
var dp2_on: bool = true
var dp1_durability: float = 1.0
var dp2_durability: float = 1.0
var dp1_cycle_sec: float = 85.0
var dp2_cycle_sec: float = 95.0

var door_knock_active: bool = false
var both_down_elapsed: float = 0.0
var fatal_triggered: bool = false

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	init_seed(12345)


func _process(delta: float) -> void:
	step(delta)


func init_seed(seed_val: int) -> void:
	_rng.seed = seed_val
	dp1_on = true
	dp2_on = true
	dp1_durability = 1.0
	dp2_durability = 1.0
	dp1_cycle_sec = _rng.randf_range(75.0, 95.0)
	dp2_cycle_sec = _rng.randf_range(85.0, 110.0)
	both_down_elapsed = 0.0
	fatal_triggered = false
	_emit_state(&"dp1", dp1_on, dp1_durability)
	_emit_state(&"dp2", dp2_on, dp2_durability)


func step(delta: float) -> void:
	if fatal_triggered or delta <= 0.0:
		return
	var mult: float = 0.5 if door_knock_active else 1.0

	if dp1_on:
		dp1_durability = maxf(0.0, dp1_durability - (delta * mult) / dp1_cycle_sec)
		if dp1_durability <= 0.0:
			dp1_on = false
			_emit_state(&"dp1", false, 0.0)

	if dp2_on:
		dp2_durability = maxf(0.0, dp2_durability - (delta * mult) / dp2_cycle_sec)
		if dp2_durability <= 0.0:
			dp2_on = false
			_emit_state(&"dp2", false, 0.0)

	if not dp1_on and not dp2_on:
		both_down_elapsed += delta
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
	if dp_id == &"dp1":
		dp1_durability = 1.0
		dp1_on = true
		dp1_cycle_sec = _rng.randf_range(75.0, 95.0)
		_emit_state(&"dp1", true, 1.0)
	elif dp_id == &"dp2":
		dp2_durability = 1.0
		dp2_on = true
		dp2_cycle_sec = _rng.randf_range(85.0, 110.0)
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
		_emit_state(&"dp2", false, 0.0)


func _emit_state(dp_id: StringName, is_on: bool, durability: float) -> void:
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.dp_state_changed.emit(dp_id, is_on, durability)
