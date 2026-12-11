class_name HudController
extends Control

@onready var _vhs_objective: Label = %VhsObjectiveLabel
@onready var _reticle_canvas: Control = %ReticleCanvas
@onready var _prompt_label: Label = %PromptLabel
@onready var _micro_hint: Label = %MicroHintLabel

var voice_box: VisualVoiceBox = null
var wristwatch: WristwatchOverlay = null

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
var _last_obj_text: String = ""
var _warned_drowsy: bool = false
var _warned_critical: bool = false


func bind_systems(dm: DefenseManager, ftue: FtuePhone, door: DoorController, radar: RadarController, drowned: DrownedStalker, tc: TeaCigaretteController) -> void:
	_dm = dm
	_ftue = ftue
	_door = door
	_radar = radar
	_drowned = drowned
	_tc = tc
	_refresh_vhs_objective()


func _ready() -> void:
	voice_box = VisualVoiceBox.new()
	voice_box.name = "VisualVoiceBox"
	voice_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	voice_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	voice_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	voice_box.offset_left = -380.0
	voice_box.offset_right = 380.0
	voice_box.offset_bottom = -30.0
	voice_box.offset_top = -170.0
	add_child(voice_box)

	wristwatch = WristwatchOverlay.new()
	wristwatch.name = "WristwatchOverlay"
	add_child(wristwatch)

	if _reticle_canvas != null:
		_reticle_canvas.draw.connect(_draw_reticle)

	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.wakefulness_changed.connect(_on_wake_changed)
		eb.tea_changed.connect(func(c: int, _m: int) -> void: _tea_cups = c)
		eb.dp_state_changed.connect(func(_id: StringName, _on: bool, _d: float) -> void: _refresh_vhs_objective())
		eb.subtitle_requested.connect(func(sp: String, tx: String, dur: float) -> void:
			var prio := VisualVoiceBox.P1_STORY if not sp.is_empty() and sp != "Bảo Vệ" else VisualVoiceBox.P2_THOUGHT
			voice_box.enqueue_voice(sp, tx, prio, &"", dur)
		)
		eb.voice_requested.connect(func(sp: String, tx: String, prio: int, blip: StringName, dur: float) -> void:
			voice_box.enqueue_voice(sp, tx, prio, blip, dur)
		)
		eb.door_choices_changed.connect(func(vis: bool, acc: String, rej: String) -> void:
			voice_box.set_door_choices(vis, acc, rej)
		)
		eb.document_inspect_changed.connect(func(is_open: bool, _k: StringName) -> void:
			_inspect_open = is_open
			if _reticle_canvas != null:
				_reticle_canvas.visible = not is_open
			if _prompt_label != null and is_open:
				_prompt_label.visible = false
		)
		eb.player_mode_changed.connect(_on_mode_changed)
		eb.smoke_started.connect(func(_d: float) -> void:
			voice_box.enqueue_voice("Bảo Vệ", "Làm một hơi Con Ngựa đỡ sụp mí mắt hẳn... Chỉ tội khói thuốc hơi mù màn hình.", VisualVoiceBox.P2_THOUGHT, &"blip_guard", 3.5)
		)
	_on_mode_changed(&"SEATED")
	_refresh_vhs_objective()


func _input(event: InputEvent) -> void:
	if is_inside_tree() and get_tree().paused:
		return
	if event is InputEventKey and (event as InputEventKey).physical_keycode == KEY_TAB and not (event as InputEventKey).echo:
		if wristwatch != null:
			wristwatch.set_peek_held((event as InputEventKey).pressed)
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_ui_tick += delta
	if _ui_tick >= 0.2:
		_ui_tick = 0.0
		_refresh_vhs_objective()
		if wristwatch != null and _drowned != null:
			wristwatch.anomaly_nearby = _drowned.active and _drowned.step_pos <= 2


func show_toast(msg: String, dur: float = 2.8) -> void:
	if voice_box != null:
		voice_box.enqueue_voice("Bảo Vệ", msg, VisualVoiceBox.P2_THOUGHT, &"blip_guard", dur)


func set_interact_prompt(text: String, progress: float) -> void:
	if _inspect_open or _player_mode in [&"JUMPSCARE", &"DOOR_BLINK"]:
		_has_target = false
		_hold_progress = 0.0
		_prompt_label.visible = false
		if _reticle_canvas != null:
			_reticle_canvas.queue_redraw()
		return
	_has_target = not text.is_empty()
	_hold_progress = clampf(progress, 0.0, 1.0)
	_prompt_label.text = text
	_prompt_label.visible = _has_target
	if _reticle_canvas != null:
		_reticle_canvas.queue_redraw()


func _draw_reticle() -> void:
	if _reticle_canvas == null or _player_mode in [&"JUMPSCARE", &"DOOR_BLINK", &"CRT_FOCUS", &"PEEPHOLE"]:
		return
	var c := _reticle_canvas.size * 0.5
	if _has_target:
		_reticle_canvas.draw_arc(c, 4.5, 0.0, TAU, 24, Color(0.98, 0.94, 0.84, 0.92), 1.6)
	else:
		_reticle_canvas.draw_circle(c, 1.6, Color(1.0, 1.0, 1.0, 0.34))
	if _hold_progress > 0.01:
		_reticle_canvas.draw_arc(c, 13.5, 0.0, TAU, 32, Color(0.08, 0.09, 0.12, 0.72), 3.2)
		_reticle_canvas.draw_arc(c, 13.5, -PI * 0.5, -PI * 0.5 + TAU * _hold_progress, 32, Color(0.96, 0.78, 0.34, 0.96), 2.6)


func _on_wake_changed(val: float, _st: StringName) -> void:
	if val > 54.0:
		_warned_drowsy = false
		_warned_critical = false
	elif val < 24.0 and not _warned_critical:
		_warned_critical = true
		if voice_box != null:
			voice_box.enqueue_voice("Bảo Vệ", "Mắt díp cứng lại rồi... Không uống trà hay châm điếu thuốc ngay là gục trên bàn mất!", VisualVoiceBox.P1_STORY, &"blip_guard", 3.6)
	elif val < 48.0 and not _warned_drowsy:
		_warned_drowsy = true
		if voice_box != null:
			var hint := "Ngáp... Cay mắt quá. Làm ngụm trà đá trên bàn cho tỉnh thôi." if _tea_cups > 0 else "Ngáp... Cơn buồn ngủ kéo tới mà phích trà cạn rồi, phải xách ra sảnh hứng nước thôi."
			voice_box.enqueue_voice("Bảo Vệ", hint, VisualVoiceBox.P2_THOUGHT, &"blip_guard", 3.4)


func _refresh_vhs_objective() -> void:
	if _vhs_objective == null:
		return
	var gs := get_node_or_null("/root/GameState")
	var line := "• Trực ca đêm đến 06:00 sáng"

	if _ftue != null and not _ftue.completed and gs != null and gs.shift_mode == &"standard":
		match _ftue.step:
			FtuePhone.Step.RINGING:
				line = "• Nghe điện thoại bàn"
			FtuePhone.Step.STEP_TUNE_CH1:
				line = "• Dò nét kênh CH-1 trên màn hình CRT"
			FtuePhone.Step.STEP_FIRST_KNOCK:
				line = "• Kiểm tra tiếng gõ ở cửa sắt"
			FtuePhone.Step.STEP_FIX_BREAKER:
				line = "• Ra hành lang xuống Nhà Xe đóng lại cầu dao điện"
			_:
				line = "• Nhận bàn giao ca trực"
	else:
		if _dm != null and not _dm.dp1_on and not _dm.dp2_on:
			line = "• KHẨN CẤP: Cả điện Nhà Xe lẫn hương Miếu Thờ đều đã tắt!"
		elif _door != null and not _door.active_case.is_empty():
			line = "• Có người đang đứng gõ cửa sắt"
		elif _dm != null and not _dm.dp1_on:
			line = "• Cầu dao điện dưới Nhà Xe vừa sập"
		elif _dm != null and not _dm.dp2_on:
			line = "• Hương khói ngoài Miếu Thờ cầu thang đã tắt lạnh"
		elif gs != null and float(gs.wakefulness) < 38.0:
			line = "• Giữ cho bản thân không ngủ gật"

	if line != _last_obj_text:
		_last_obj_text = line
		_vhs_objective.text = line
		_vhs_objective.modulate.a = 0.35
		var tw := create_tween()
		tw.tween_property(_vhs_objective, "modulate:a", 0.94, 0.25)


func _on_mode_changed(m: StringName) -> void:
	_player_mode = m
	if _reticle_canvas != null:
		_reticle_canvas.queue_redraw()
	if _micro_hint == null:
		return
	match m:
		&"SEATED":
			_micro_hint.text = "[E / Chuột Trái] Tương tác   ·   [SPACE] Đứng dậy   ·   [Giữ TAB] Đồng hồ"
		&"CRT_FOCUS":
			_micro_hint.text = "[1-4] Chọn kênh   ·   [Cuộn / A-D] Xoay núm tần số   ·   [Chuột Phải] Lùi ra"
		&"WALKING":
			_micro_hint.text = "[E / Chuột Trái] Tương tác   ·   [F] Đèn pin   ·   [Giữ TAB] Đồng hồ"
		&"PEEPHOLE":
			_micro_hint.text = "[Chuột Phải] Rút mắt khỏi lỗ cửa"
		_:
			_micro_hint.text = ""
