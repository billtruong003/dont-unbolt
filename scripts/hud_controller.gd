class_name HudController
extends Control

@onready var _vhs_objective: Label = %VhsObjectiveLabel
@onready var _reticle_canvas: Control = %ReticleCanvas
@onready var _prompt_label: Label = %PromptLabel
@onready var _micro_hint: Label = %MicroHintLabel

var voice_box: VisualVoiceBox = null
var wristwatch: WristwatchOverlay = null
var visitor_slip: VisitorSlipUi = null
var _keycap_prompt: KeycapPromptUi = null
var _sound_captions: SfxCaptionsUi = null
var _door_lines: PackedStringArray = []
var cold_open_active: bool = false

var _dm: DefenseManager = null
var _ftue: FtuePhone = null
var _door: DoorController = null
var _radar: RadarController = null
var _drowned: DrownedStalker = null
var _tc: TeaCigaretteController = null

var _tea_cups: int = 1
var _has_target: bool = false
var _hold_progress: float = 0.0
var _inspect_open: bool = false
var _player_mode: StringName = &"SEATED"
var _ui_tick: float = 0.0
var _boil_tick: float = 0.0
var _boil_frame: int = 0
var _last_obj_text: String = ""
var _warned_drowsy: bool = false
var _warned_critical: bool = false
var _warned_fear: bool = false
var _has_stood_once: bool = false
var _stand_hint_lbl: Label = null
var _player_ref: PlayerController = null


func bind_systems(dm: DefenseManager, ftue: FtuePhone, door: DoorController, radar: RadarController, drowned: DrownedStalker, tc: TeaCigaretteController) -> void:
	_dm = dm
	_ftue = ftue
	_door = door
	_radar = radar
	_drowned = drowned
	_tc = tc
	if visitor_slip != null:
		visitor_slip.bind_door(door)
	_refresh_vhs_objective()


func _ready() -> void:
	SketchUi.style_retro_label(_vhs_objective, 15, Color(0.93, 0.90, 0.80, 0.95), 4)
	SketchUi.style_retro_label(_prompt_label, 15, Color(0.97, 0.91, 0.76, 0.98), 5)
	SketchUi.style_retro_label(_micro_hint, 12, Color(0.80, 0.77, 0.69, 0.65), 3)
	_keycap_prompt = KeycapPromptUi.new()
	add_child(_keycap_prompt)
	_keycap_prompt.set_anchors_preset(Control.PRESET_CENTER)
	_keycap_prompt.offset_left = -290.0
	_keycap_prompt.offset_right = 290.0
	_keycap_prompt.offset_top = 20.0
	_keycap_prompt.offset_bottom = 50.0
	_keycap_prompt.visible = false
	_sound_captions = SfxCaptionsUi.new()
	add_child(_sound_captions)

	voice_box = VisualVoiceBox.new()
	voice_box.name = "VisualVoiceBox"
	voice_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	voice_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	voice_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	voice_box.offset_left = -390.0
	voice_box.offset_right = 390.0
	voice_box.offset_bottom = -28.0
	voice_box.offset_top = -172.0
	add_child(voice_box)

	wristwatch = WristwatchOverlay.new()
	wristwatch.name = "WristwatchOverlay"
	add_child(wristwatch)
	visitor_slip = VisitorSlipUi.new()
	visitor_slip.name = "VisitorSlip"
	add_child(visitor_slip)
	visitor_slip.bind_door(_door)

	_stand_hint_lbl = Label.new()
	_stand_hint_lbl.name = "StandUpHintLabel"
	_stand_hint_lbl.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_stand_hint_lbl.offset_left = -240.0
	_stand_hint_lbl.offset_right = 240.0
	_stand_hint_lbl.offset_top = -205.0
	_stand_hint_lbl.offset_bottom = -175.0
	_stand_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	SketchUi.style_retro_label(_stand_hint_lbl, 15, Color(0.98, 0.86, 0.44, 0.96), 4)
	add_child(_stand_hint_lbl)

	if _reticle_canvas != null:
		_reticle_canvas.draw.connect(_draw_reticle)

	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.wakefulness_changed.connect(_on_wake_changed)
		if eb.has_signal("fear_changed"):
			eb.fear_changed.connect(_on_fear_changed)
		eb.tea_changed.connect(func(c: int, _m: int) -> void: _tea_cups = c)
		eb.dp_state_changed.connect(func(_id: StringName, _on: bool, _d: float) -> void: _refresh_vhs_objective())
		eb.subtitle_requested.connect(func(sp: String, tx: String, dur: float) -> void:
			var prio := VisualVoiceBox.P1_STORY if not sp.is_empty() and sp != _t(&"GUARD_SPEAKER") else VisualVoiceBox.P2_THOUGHT
			voice_box.enqueue_voice(sp, tx, prio, &"", dur)
		)
		eb.voice_requested.connect(func(sp: String, tx: String, prio: int, blip: StringName, dur: float) -> void:
			voice_box.enqueue_voice(sp, tx, prio, blip, dur)
		)
		eb.door_choices_changed.connect(func(vis: bool, acc: String, rej: String) -> void:
			_door_lines = PackedStringArray([acc, rej]) if vis else PackedStringArray()
			_refresh_door_lines()
		)
		eb.document_inspect_changed.connect(func(is_open: bool, _k: StringName) -> void:
			_inspect_open = is_open
			if _reticle_canvas != null:
				_reticle_canvas.visible = not is_open
			if _prompt_label != null and is_open:
				_prompt_label.visible = false
		)
		eb.player_mode_changed.connect(_on_mode_changed)
		eb.door_decision_made.connect(_on_door_consequence)
		eb.smoke_started.connect(func(_d: float) -> void:
			voice_box.enqueue_voice(_t(&"GUARD_SPEAKER"), _t(&"HUD_SMOKE"), VisualVoiceBox.P2_THOUGHT, &"blip_guard", 3.5)
		)
		if eb.has_signal("locale_changed"):
			eb.locale_changed.connect(func(_l: StringName) -> void:
				_last_obj_text = ""
				_refresh_vhs_objective()
				_on_mode_changed(_player_mode)
				_refresh_door_lines()
			)
	var hint_devices := get_node_or_null("/root/InputDeviceManager")
	if hint_devices != null:
		hint_devices.device_changed.connect(_on_hint_device_changed)
	_on_mode_changed(&"SEATED")
	_refresh_vhs_objective()
	var devices := get_node_or_null("/root/InputDeviceManager")
	if devices != null:
		devices.device_changed.connect(func(_pad: bool) -> void: _refresh_door_lines())


func _refresh_door_lines() -> void:
	voice_box.set_door_choices(not _door_lines.is_empty())
	if _door_lines.is_empty():
		return
	var confirm: String = _localized_door_choice(&"DOOR_ACCEPT", _door_lines[0])
	var reject: String = _localized_door_choice(&"DOOR_REJECT", _door_lines[1])
	confirm = confirm.replace("[E]", "[%s]" % _keycap_prompt.label_for(&"interact", "E"))
	reject = reject.replace("[R]", "[%s]" % _keycap_prompt.label_for(&"reject_visitor", "R"))
	voice_box._choice_label.text = "%s\n%s" % [confirm, reject]
	voice_box._choice_bar.custom_minimum_size.y = 58.0


func _localized_door_choice(key: StringName, text: String) -> String:
	var pair: Dictionary = LocData.STRINGS[key]
	return _t(key) if text.is_empty() or text in pair.values() else text


func _t(k: StringName) -> String:
	var loc := get_node_or_null("/root/Loc")
	return str(loc.t(k)) if loc != null else String(k)


func _on_door_consequence(opened: bool, was_real: bool, _npc: StringName) -> void:
	if opened == was_real or voice_box == null:
		return
	var key: StringName = &"CONSEQUENCE_REJECTION"
	if opened:
		var gs := get_node_or_null("/root/GameState")
		var sabotage: StringName = gs.last_door_sabotage if gs != null else &""
		key = {&"dp1": &"CONSEQUENCE_DP1", &"dp2": &"CONSEQUENCE_DP2", &"tea": &"CONSEQUENCE_TEA", &"incense_stock": &"CONSEQUENCE_STOCK"}.get(sabotage, &"CONSEQUENCE_MIMIC")
	voice_box.enqueue_voice(_t(&"GUARD_SPEAKER"), _t(key), VisualVoiceBox.P1_STORY, &"blip_guard", 4.2)



func _find_player_watch() -> Watch3DController:
	if _player_ref == null or not is_instance_valid(_player_ref):
		var root := get_tree().current_scene
		if root != null:
			_player_ref = root.find_child("Player", true, false) as PlayerController
	if _player_ref != null and _player_ref.hands != null:
		return _player_ref.hands.watch_3d
	return null


func _input(event: InputEvent) -> void:
	if is_inside_tree() and get_tree().paused:
		return
	if event.is_action_pressed(&"watch_view") or event.is_action_released(&"watch_view"):
		if event.device == -77:
			return
		var pressed: bool = event.is_pressed()
		var devices := get_node_or_null("/root/InputDeviceManager")
		if devices != null and devices.has_method("request_watch"):
			pressed = devices.request_watch(pressed)
		var w3d := _find_player_watch()
		if w3d != null and not cold_open_active:
			w3d.set_peek_held(pressed)
			if wristwatch != null:
				wristwatch.set_peek_held(pressed)
				wristwatch.visible = false
		elif wristwatch != null and not cold_open_active:
			wristwatch.set_peek_held(pressed)
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_ui_tick += delta
	_boil_tick += delta
	if _boil_tick >= 0.166:
		_boil_tick = 0.0
		_boil_frame = (_boil_frame + 1) % 24
		if _reticle_canvas != null and (_has_target or _hold_progress > 0.01):
			_reticle_canvas.queue_redraw()
	if _ui_tick >= 0.2:
		_ui_tick = 0.0
		_apply_subtitle_style()
		_refresh_vhs_objective()
		_refresh_stand_hint()
		if wristwatch != null and _drowned != null:
			var anom: bool = (_drowned.active and _drowned.step_pos <= 2) or _drowned.puddle_trap_active
			wristwatch.anomaly_nearby = anom
			var w3d := _find_player_watch()
			if w3d != null:
				w3d.anomaly_nearby = anom


func show_toast(msg: String, dur: float = 2.8) -> void:
	if voice_box != null:
		voice_box.enqueue_voice(_t(&"GUARD_SPEAKER"), msg, VisualVoiceBox.P2_THOUGHT, &"blip_guard", dur)


func set_interact_prompt(text: String, progress: float) -> void:
	if cold_open_active or _inspect_open or _player_mode in [&"JUMPSCARE", &"DOOR_BLINK", &"COLD_OPEN"]:
		_has_target = false
		_hold_progress = 0.0
		_prompt_label.visible = false
		_keycap_prompt.visible = false
		if _reticle_canvas != null:
			_reticle_canvas.queue_redraw()
		return
	_has_target = not text.is_empty()
	_hold_progress = clampf(progress, 0.0, 1.0)
	_prompt_label.text = _localized_prompt(text)
	_prompt_label.visible = false
	_keycap_prompt.set_prompt(_prompt_label.text)
	var gs := get_node_or_null("/root/GameState")
	_keycap_prompt.visible = _has_target and (gs == null or gs.user_show_prompts)
	if _reticle_canvas != null:
		_reticle_canvas.queue_redraw()


func _localized_prompt(text: String) -> String:
	if text == "PROMPT_PHONE" and _ftue != null and _ftue.completed and _door != null and not _door.active_case.is_empty():
		var gs := get_node_or_null("/root/GameState")
		if gs != null and gs.permits_phone_verification():
			return _t(&"VERIFY_PHONE_PROMPT") % int(gs.verification_calls_left)
	if text.begins_with("PROMPT_"):
		return _t(StringName(text))
	if LocData.LEGACY_PROMPT_KEYS.has(text):
		return _t(LocData.LEGACY_PROMPT_KEYS[text])
	var suffix: int = text.rfind(" (")
	if suffix >= 0:
		var key: StringName = LocData.LEGACY_PROMPT_KEYS.get(text.left(suffix), &"")
		if not key.is_empty():
			return _t(key) + text.substr(suffix)
	return text


func _apply_subtitle_style() -> void:
	var gs := get_node_or_null("/root/GameState")
	if gs != null and voice_box != null:
		if voice_box._text_label.get_theme_font_size("normal_font_size") != gs.user_subtitle_size:
			voice_box._text_label.add_theme_font_size_override("normal_font_size", gs.user_subtitle_size)
		voice_box._voice_panel.self_modulate.a = gs.user_subtitle_bg


func _draw_reticle() -> void:
	if _reticle_canvas == null or cold_open_active or _player_mode in [&"JUMPSCARE", &"DOOR_BLINK", &"CRT_FOCUS", &"PEEPHOLE", &"COLD_OPEN"]:
		return
	var c := _reticle_canvas.size * 0.5
	var rng := RandomNumberGenerator.new()
	rng.seed = 3301 + _boil_frame * 23
	if _has_target:
		# Hand-sketched 6-FPS chalk diamond/oval reticle
		var pts := PackedVector2Array()
		for s in range(13):
			var ang := (TAU * float(s)) / 12.0
			pts.append(c + Vector2(cos(ang) * 5.2 + rng.randf_range(-0.6, 0.6), sin(ang) * 5.2 + rng.randf_range(-0.6, 0.6)))
		for i in range(12):
			_reticle_canvas.draw_line(pts[i], pts[i + 1], Color(0.97, 0.92, 0.78, 0.94), 1.8)
	else:
		_reticle_canvas.draw_rect(Rect2(c.x - 1.5, c.y - 1.5, 3.0, 3.0), Color(0.95, 0.92, 0.84, 0.38), true)

	if _hold_progress > 0.01:
		var segs := 20
		var active_segs := maxi(1, int(roundf(_hold_progress * float(segs))))
		var prev := c + Vector2(0.0, -14.5)
		for s in range(1, active_segs + 1):
			var ang := -PI * 0.5 + (TAU * float(s)) / float(segs)
			var pt := c + Vector2(cos(ang) * 14.5 + rng.randf_range(-0.9, 0.9), sin(ang) * 14.5 + rng.randf_range(-0.9, 0.9))
			_reticle_canvas.draw_line(prev, pt, Color(0.96, 0.28, 0.20, 0.96), 2.5)
			prev = pt


func _on_fear_changed(val: float, _st: StringName) -> void:
	if val < 50.0:
		_warned_fear = false
	elif val >= 72.0 and not _warned_fear:
		_warned_fear = true
		if voice_box != null:
			voice_box.enqueue_voice(_t(&"GUARD_SPEAKER"), _t(&"FEAR_CRITICAL"), VisualVoiceBox.P0_CRITICAL, &"blip_guard", 4.4)


func _on_wake_changed(val: float, _st: StringName) -> void:
	if val > 54.0:
		_warned_drowsy = false
		_warned_critical = false
	elif val < 24.0 and not _warned_critical:
		_warned_critical = true
		if voice_box != null:
			voice_box.enqueue_voice(_t(&"GUARD_SPEAKER"), _t(&"HUD_DROWSY_CRITICAL"), VisualVoiceBox.P1_STORY, &"blip_guard", 3.6)
	elif val < 48.0 and not _warned_drowsy:
		_warned_drowsy = true
		if voice_box != null:
			var hint := _t(&"HUD_DROWSY_TEA") if _tea_cups > 0 else _t(&"HUD_DROWSY_EMPTY")
			voice_box.enqueue_voice(_t(&"GUARD_SPEAKER"), hint, VisualVoiceBox.P2_THOUGHT, &"blip_guard", 3.4)


func _refresh_vhs_objective() -> void:
	if _vhs_objective == null:
		return
	if cold_open_active:
		_vhs_objective.visible = false
		return
	_vhs_objective.visible = true
	var gs := get_node_or_null("/root/GameState")
	var line := _t(&"HUD_OBJ_DEFAULT")

	if _ftue != null and not _ftue.completed and gs != null and gs.shift_mode == &"standard":
		match _ftue.step:
			FtuePhone.Step.RINGING:
				line = _t(&"HUD_OBJ_RINGING")
			FtuePhone.Step.STEP_TUNE_CH1:
				line = _t(&"HUD_OBJ_TUNE_CH1")
			FtuePhone.Step.STEP_FIRST_KNOCK:
				line = _t(&"HUD_OBJ_FIRST_KNOCK")
			FtuePhone.Step.STEP_FIX_BREAKER:
				line = _t(&"HUD_OBJ_FIX_BREAKER")
			_:
				line = _t(&"HUD_OBJ_RINGING")
	else:
		if _dm != null and not _dm.dp1_on and not _dm.dp2_on:
			line = _t(&"HUD_OBJ_BOTH_DOWN")
		elif _door != null and not _door.active_case.is_empty():
			line = _t(&"HUD_OBJ_KNOCK")
		elif _dm != null and not _dm.dp1_on:
			line = _t(&"HUD_OBJ_DP1")
		elif _dm != null and not _dm.dp2_on:
			line = _t(&"HUD_OBJ_DP2")
		elif gs != null and float(gs.wakefulness) < 38.0:
			line = _t(&"HUD_OBJ_DROWSY")

	if line != _last_obj_text:
		_last_obj_text = line
		_vhs_objective.text = line


func _refresh_stand_hint() -> void:
	if _stand_hint_lbl == null:
		return
	var urgent_outside: bool = (_door != null and not _door.active_case.is_empty()) or (_dm != null and (not _dm.dp1_on or not _dm.dp2_on))
	var show_it: bool = (_player_mode == &"SEATED") and not cold_open_active and not _inspect_open and (not _has_stood_once or urgent_outside)
	_stand_hint_lbl.visible = show_it
	if show_it:
		_stand_hint_lbl.modulate.a = 0.72 + 0.28 * absf(sin(Time.get_ticks_msec() * 0.004))


func _on_mode_changed(m: StringName) -> void:
	_player_mode = m
	if m == &"WALKING":
		_has_stood_once = true
	_refresh_stand_hint()
	if _reticle_canvas != null:
		_reticle_canvas.queue_redraw()
	_refresh_control_hints()


func _on_hint_device_changed(_gamepad: bool) -> void:
	_refresh_control_hints()


func _refresh_control_hints() -> void:
	if _micro_hint == null:
		return
	var devices := get_node_or_null("/root/InputDeviceManager")
	var gamepad: bool = devices != null and devices.is_gamepad
	var keys := {
		"interact": _keycap_prompt.label_for(&"interact", "E"),
		"stand": _keycap_prompt.label_for(&"stand_toggle", "SPACE"),
		"watch": _keycap_prompt.label_for(&"watch_view", "TAB"),
		"flashlight": _keycap_prompt.label_for(&"flashlight", "F"),
		"manual": _keycap_prompt.label_for(&"manual_open", "H"),
		"channel": _keycap_prompt.label_for(&"channel_next", "RB"),
		"left": _keycap_prompt.label_for(&"tune_left", "←"),
		"right": _keycap_prompt.label_for(&"tune_right", "→"),
		"back": _keycap_prompt.label_for(&"ui_cancel", "ESC"),
	}
	_stand_hint_lbl.text = _t(&"HUD_STAND_PAD" if gamepad else &"HUD_STAND").format(keys)
	var controls: String = ""
	match _player_mode:
		&"SEATED":
			controls = _t(&"HUD_HINT_SEATED_PAD" if gamepad else &"HUD_HINT_SEATED") + _t(&"HUD_MANUAL_SUFFIX")
		&"CRT_FOCUS":
			controls = _t(&"HUD_HINT_CRT_PAD" if gamepad else &"HUD_HINT_CRT")
		&"WALKING":
			controls = _t(&"HUD_HINT_WALK_PAD" if gamepad else &"HUD_HINT_WALK") + _t(&"HUD_MANUAL_SUFFIX")
		&"PEEPHOLE":
			controls = _t(&"HUD_HINT_PEEP_PAD" if gamepad else &"HUD_HINT_PEEP")
	_micro_hint.text = controls.format(keys)
