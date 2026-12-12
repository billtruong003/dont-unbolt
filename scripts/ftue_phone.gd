class_name FtuePhone
extends Node

enum Step { INACTIVE, RINGING, STEP_TUNE_CH1, STEP_FIRST_KNOCK, STEP_FIX_BREAKER, DEAD_LINE }

var step: Step = Step.INACTIVE
var completed: bool = false

var _radar: RadarController = null
var _door: DoorController = null
var _social: SocialDeduction = null
var _dm: DefenseManager = null
var _ring_elapsed: float = 0.0
var _verify: VerifyPhone = null
var _last_binding_hint: String = ""
var _hint_has_skip: bool = false


func _ready() -> void:
	var devices := get_node_or_null("/root/InputDeviceManager")
	if devices != null:
		devices.device_changed.connect(func(_using_pad: bool) -> void: _refresh_binding_hint())
	var bus := get_node_or_null("/root/EventBus")
	if bus != null:
		bus.locale_changed.connect(func(_language: StringName) -> void: _refresh_binding_hint())


func bind_refs(radar: RadarController, door: DoorController, social: SocialDeduction, dm: DefenseManager) -> void:
	_radar = radar
	_door = door
	_social = social
	_dm = dm
	if _verify == null:
		_verify = VerifyPhone.new()
		_verify.name = "VerifyPhone"
		add_child(_verify)
	_verify.bind_door(door)


func try_verify_current_visitor() -> bool:
	if not completed or _verify == null:
		return false
	return _verify.call_current_apartment()


func _process(delta: float) -> void:
	if step == Step.RINGING:
		_ring_elapsed += delta
		if _ring_elapsed >= 20.0:
			answer_phone()



func start_ftue() -> void:
	completed = false
	_ring_elapsed = 0.0
	step = Step.RINGING
	var gs_s := get_node_or_null("/root/GameState")
	if gs_s != null and "ftue_safety_lock" in gs_s:
		gs_s.ftue_safety_lock = true
		gs_s.ftue_clock_hold = true
	if _door != null:
		_door.ftue_protect_visitor = true
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.phone_ring_changed.emit(true)
		_last_binding_hint = _t(&"FTUE_RING")
		eb.subtitle_requested.emit(
			_t(&"PHONE_DESK"),
			_last_binding_hint,
			5.5
		)


func answer_phone() -> void:
	if step != Step.RINGING:
		return
	step = Step.STEP_TUNE_CH1
	var gs := get_node_or_null("/root/GameState")
	_hint_has_skip = gs != null and int(gs.shifts_played) >= 1
	_last_binding_hint = _handover_hint()
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.phone_ring_changed.emit(false)
		eb.subtitle_requested.emit(
			_t(&"FTUE_TUAN"),
			_last_binding_hint,
			7.5
		)
	if _radar != null and _radar.active_channel == 1 and _radar.clarity >= 0.85:
		notify_radar(1, _radar.clarity)


func skip_ftue(tc: TeaCigaretteController = null, desk: DiegeticDesk = null) -> bool:
	if completed or step == Step.INACTIVE or step == Step.DEAD_LINE:
		return false
	if _door != null:
		_door.ftue_protect_visitor = false
		if not _door.active_case.is_empty():
			_door.active_case = {}
			_door.set_knocking(false)
	if tc != null:
		tc.grant_bonus_coffee()
	if desk != null:
		desk.set_bonus_coffee_visible(true)
		desk.set_phone_off_hook(false)
	var gs := get_node_or_null("/root/GameState")
	if gs != null:
		if "ftue_safety_lock" in gs:
			gs.ftue_safety_lock = false
			gs.ftue_clock_hold = false
		if float(gs.in_game_hours) < 0.92:
			gs.in_game_hours = 0.92
	step = Step.DEAD_LINE
	completed = true
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.phone_ring_changed.emit(false)
		eb.subtitle_requested.emit(
			_t(&"FTUE_TUAN"),
			_t(&"FTUE_SKIP_GOODBYE"),
			4.2
		)
	return true


func notify_radar(ch: int, clarity: float) -> void:
	if step == Step.STEP_TUNE_CH1 and ch == 1 and clarity >= 0.85:
		step = Step.STEP_FIRST_KNOCK
		if _door != null and _social != null and _social.npcs.size() > 3:
			var hau := _social.npcs[3]
			_door.present_case({"npc": hau, "is_real": true, "mimic_type": &"", "fast_knock": false, "evidence_ok": true, "doppelganger": false, "rule_violated": false})
		var eb := get_node_or_null("/root/EventBus")
		if eb != null:
			eb.subtitle_requested.emit(
				_t(&"FTUE_TUAN"),
				_t(&"FTUE_VISITOR"),
				6.8
			)


func notify_door_opened(opened: bool, was_real: bool) -> void:
	if step == Step.STEP_FIRST_KNOCK and opened and was_real:
		step = Step.STEP_FIX_BREAKER
		if _door != null:
			_door.ftue_protect_visitor = false
		if _dm != null:
			_dm.trip_dp(&"dp1")
		var eb := get_node_or_null("/root/EventBus")
		if eb != null:
			eb.subtitle_requested.emit(
				_t(&"FTUE_TUAN"),
				_t(&"FTUE_BREAKER"),
				7.5
			)


func notify_dp_repaired(dp_id: StringName) -> void:
	if step == Step.STEP_FIX_BREAKER and dp_id == &"dp1":
		finish_ftue()


func finish_ftue() -> void:
	if completed:
		return
	if _door != null:
		_door.ftue_protect_visitor = false
	var gs_f := get_node_or_null("/root/GameState")
	if gs_f != null and "ftue_safety_lock" in gs_f:
		gs_f.ftue_safety_lock = false
		gs_f.ftue_clock_hold = false
	step = Step.DEAD_LINE
	completed = true
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.phone_ring_changed.emit(false)
		eb.subtitle_requested.emit(
			_t(&"FTUE_TUAN"),
			_t(&"FTUE_WARNING"),
			6.8
		)


func _handover_hint() -> String:
	return _t(&"FTUE_HANDOVER") + (_t(&"FTUE_SKIP") if _hint_has_skip else "")


func _refresh_binding_hint() -> void:
	if step not in [Step.RINGING, Step.STEP_TUNE_CH1]:
		return
	if _last_binding_hint.is_empty():
		return
	var old_text := _last_binding_hint
	_last_binding_hint = _t(&"FTUE_RING") if step == Step.RINGING else _handover_hint()
	var hud := get_node_or_null("../../FxOverlay/HUD") as HudController
	if hud == null or hud.voice_box == null:
		return
	var box := hud.voice_box
	if box.current_full_text == old_text:
		box.current_full_text = _last_binding_hint
		box._text_label.text = "[center]%s[/center]" % box._format_bbcode(box.current_speaker, _last_binding_hint)
		box._text_label.visible_characters = box._visible_chars if box.is_typing else -1
	for entry: Dictionary in box._queue:
		if entry["text"] == old_text:
			entry["text"] = _last_binding_hint


func _t(key: StringName) -> String:
	var loc := get_node_or_null("/root/Loc")
	var text: String = str(loc.t(key)) if loc != null else String(key)
	return KeycapPromptUi.resolve_bindings(text, self)
