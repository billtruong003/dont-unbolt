class_name HallwayLighting
extends Node3D

@export var normal_interval_min: float = 4.5
@export var normal_interval_max: float = 7.0
@export var fast_interval_min: float = 2.2
@export var fast_interval_max: float = 3.5
@export var blink_off_duration: float = 0.32

var _lights: Array[Light3D] = []
var _rng := RandomNumberGenerator.new()
var _timer: float = 5.0
var _is_off: bool = false
var _dp1_off: bool = false
var _late_hour: bool = false


func _ready() -> void:
	_rng.randomize()
	for child in get_children():
		if child is Light3D:
			_lights.append(child as Light3D)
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
			_timer = blink_off_duration


func _set_lights_off(off: bool) -> void:
	_is_off = off
	for l in _lights:
		l.visible = not off
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.tube_light_blinked.emit(off)


func _next_interval() -> float:
	if _dp1_off or _late_hour:
		return _rng.randf_range(fast_interval_min, fast_interval_max)
	return _rng.randf_range(normal_interval_min, normal_interval_max)


func _on_dp_state_changed(dp_id: StringName, is_on: bool, _durability: float) -> void:
	if dp_id == &"dp1":
		_dp1_off = not is_on


func _on_hour_changed(hour: int) -> void:
	_late_hour = hour >= 4
