class_name EventDirector
extends Node

const MAX_SIMULTANEOUS_EVENTS: int = 2
const JUMPSCARE_LOCK_SEC: float = 10.0

var knock_cooldown: float = 16.0
var max_observed_events: int = 0
var drift_4am_applied: bool = false
var pending_visitor: bool = false

var _ftue: FtuePhone = null
var _radar: RadarController = null
var _door: DoorController = null
var _social: SocialDeduction = null
var _dm: DefenseManager = null
var _jumpscare_cooldown: float = 0.0
var _breathing_timer: float = 0.0
var _return_ambush_timer: float = -1.0
var _player_in_hallway: bool = false
var _last_endless_drift_hour: int = 4


func bind_refs(ftue: FtuePhone, radar: RadarController, door: DoorController, social: SocialDeduction, dm: DefenseManager) -> void:
	_ftue = ftue
	_radar = radar
	_door = door
	_social = social
	_dm = dm


func _ready() -> void:
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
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
		eb.hallway_entered.connect(func(in_hall: bool) -> void:
			var was_out := _player_in_hallway
			_player_in_hallway = in_hall
			if was_out and not in_hall and pending_visitor:
				_return_ambush_timer = 2.5
		)


func _process(delta: float) -> void:
	step(delta)


func count_active_events() -> int:
	var n: int = 0
	if _door != null and not _door.active_case.is_empty():
		n += 1
	if _dm != null and not _dm.dp1_on:
		n += 1
	if _dm != null and not _dm.dp2_on:
		n += 1
	return mini(n, MAX_SIMULTANEOUS_EVENTS)


func step(delta: float) -> void:
	var gs := get_node_or_null("/root/GameState")
	if gs == null or not gs.shift_active or gs.shift_ended_flag:
		return

	if _jumpscare_cooldown > 0.0:
		_jumpscare_cooldown = maxf(0.0, _jumpscare_cooldown - delta)
	if _breathing_timer > 0.0:
		_breathing_timer = maxf(0.0, _breathing_timer - delta)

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

	# Final 8-second pre-dawn calm window (5:55 AM -> 6:00 AM)
	if gs.shift_mode != &"endless" and gs.in_game_hours >= 5.91:
		return

	if pending_visitor and not _player_in_hallway and _return_ambush_timer >= 0.0:
		_return_ambush_timer -= delta
		if _return_ambush_timer <= 0.0:
			_return_ambush_timer = -1.0
			pending_visitor = false
			if _door != null and _door.active_case.is_empty() and count_active_events() < MAX_SIMULTANEOUS_EVENTS:
				_spawn_door_knock(gs)
				knock_cooldown = 38.0 if gs.in_game_hours < 4.0 else 28.0
		return

	if _door != null and _door.active_case.is_empty() and _jumpscare_cooldown <= 0.0 and _breathing_timer <= 0.0:
		knock_cooldown -= delta
		if knock_cooldown <= 0.0 and count_active_events() < MAX_SIMULTANEOUS_EVENTS:
			if _player_in_hallway:
				pending_visitor = true
				knock_cooldown = 4.0
			else:
				_spawn_door_knock(gs)
				knock_cooldown = 40.0 if gs.in_game_hours < 4.0 else 29.0


func _spawn_door_knock(gs: Node) -> void:
	if _social == null or _door == null or _dm == null:
		return
	var c := _social.generate_case(gs.in_game_hours, _dm.dp1_on, _dm.dp2_on, not _dm.dp2_on)
	_door.present_case(c)
