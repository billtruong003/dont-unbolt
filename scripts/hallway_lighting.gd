class_name HallwayLighting
extends Node3D

@export var normal_interval_min: float = 4.5
@export var normal_interval_max: float = 7.0
@export var fast_interval_min: float = 1.1
@export var fast_interval_max: float = 2.0
@export var blink_off_duration: float = 0.32
@export var dp1_off_blink_duration: float = 0.58

var _lights: Array[Light3D] = []
var _base_energies: Array[float] = []
var _base_colors: Array[Color] = []
var _rng := RandomNumberGenerator.new()
var _timer: float = 5.0
var _is_off: bool = false
var _dp1_off: bool = false
var _late_hour: bool = false


func _ready() -> void:
	_rng.randomize()
	for child in get_children():
		if child is Light3D:
			var l := child as Light3D
			_lights.append(l)
			_base_energies.append(l.light_energy)
			_base_colors.append(l.light_color)
	_timer = _next_interval()
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.dp_state_changed.connect(_on_dp_state_changed)
		eb.hour_changed.connect(_on_hour_changed)


func _process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		if _is_off:
			_set_lights_off(false)
			_timer = _next_interval()
		else:
			_set_lights_off(true)
			_timer = dp1_off_blink_duration if _dp1_off else blink_off_duration


func _set_lights_off(off: bool) -> void:
	_is_off = off
	var gs := get_node_or_null("/root/GameState")
	var reduced: bool = gs != null and gs.user_reduce_flashing
	for i in range(_lights.size()):
		var l := _lights[i]
		l.visible = not off or reduced
		if l.visible:
			var dim: float = 0.64 if off else 1.0
			if _dp1_off:
				l.light_energy = _base_energies[i] * 0.22 * dim
				l.light_color = Color(0.55, 0.68, 0.85)
			else:
				l.light_energy = _base_energies[i] * dim
				l.light_color = _base_colors[i]
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.tube_light_blinked.emit(off)


func _next_interval() -> float:
	if _dp1_off or _late_hour:
		return _rng.randf_range(fast_interval_min, fast_interval_max)
	return _rng.randf_range(normal_interval_min, normal_interval_max)


func _on_dp_state_changed(dp_id: StringName, is_on: bool, _durability: float) -> void:
	if dp_id != &"dp1":
		return
	var was_off := _dp1_off
	_dp1_off = not is_on
	if _dp1_off and not was_off:
		_set_lights_off(true)
		_timer = 0.75
	elif not _dp1_off:
		_set_lights_off(false)
		_timer = _next_interval()


func _on_hour_changed(hour: int) -> void:
	_late_hour = hour >= 4
