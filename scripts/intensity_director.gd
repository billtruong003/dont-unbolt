class_name IntensityDirector
extends RefCounted

const WARNING_MIN_SEC: float = 5.0
const WARNING_MAX_SEC: float = 10.0
const DECOYS: Array[StringName] = [&"pipe_echo", &"relay_click", &"distant_steps"]

var current: StringName = &""
var warning_remaining: float = 0.0
var active_remaining: float = 0.0
var _active_duration: float = 0.0
var _activate: Callable
var _decoys: Array[StringName] = []
var _rng := RandomNumberGenerator.new()


func reset(seed_value: int) -> void:
	current = &""
	warning_remaining = 0.0
	active_remaining = 0.0
	_active_duration = 0.0
	_activate = Callable()
	_decoys.clear()
	_rng.seed = seed_value


func reserve(kind: StringName, warning: float, duration: float, activate: Callable) -> bool:
	if not current.is_empty() or kind.is_empty() or not activate.is_valid():
		return false
	current = kind
	warning_remaining = clampf(warning, WARNING_MIN_SEC, WARNING_MAX_SEC)
	_active_duration = maxf(duration, 0.5)
	_activate = activate
	return true


func step(delta: float, occupied: bool) -> void:
	if current.is_empty() or delta <= 0.0:
		return
	if warning_remaining > 0.0:
		if occupied:
			return
		warning_remaining = maxf(0.0, warning_remaining - delta)
		if warning_remaining == 0.0:
			active_remaining = _active_duration
			var action: Callable = _activate
			_activate = Callable()
			if action.is_valid():
				action.call()
	else:
		active_remaining = maxf(0.0, active_remaining - delta)
		if active_remaining == 0.0:
			current = &""


func next_decoy() -> StringName:
	if _decoys.is_empty():
		_decoys.assign(DECOYS)
	var index: int = _rng.randi_range(0, _decoys.size() - 1)
	var kind: StringName = _decoys[index]
	_decoys.remove_at(index)
	return kind
