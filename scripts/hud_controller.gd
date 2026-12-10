class_name HudController
extends Control

@onready var _clock_label: Label = %ClockLabel
@onready var _wake_bar: ProgressBar = %WakeBar
@onready var _complain_bar: ProgressBar = %ComplainBar
@onready var _status_label: Label = %StatusLabel
@onready var _dp_alert: Label = %DpAlertLabel
@onready var _prompt_label: Label = %PromptLabel
@onready var _hold_bar: ProgressBar = %HoldBar
@onready var _subtitle_box: PanelContainer = get_node_or_null("%SubtitleBox")
@onready var _subtitle_label: Label = %SubtitleLabel
@onready var _controls_label: Label = get_node_or_null("%ControlsLabel")
@onready var _toast_label: Label = get_node_or_null("%ToastLabel")

var _tea_cups: int = 1
var _tea_max: int = 2
var _cigs: int = 3
var _ch: int = 1
var _freq: float = 50.0
var _in_neg: bool = false
var _dp1_on: bool = true
var _dp2_on: bool = true
var _sub_timer: float = 0.0
var _toast_timer: float = 0.0
var _wake_fill: StyleBoxFlat = null


func _ready() -> void:
	_hold_bar.visible = false
	_dp_alert.visible = false
	_subtitle_label.visible = false
	if _subtitle_box != null:
		_subtitle_box.visible = false
	if _toast_label != null:
		_toast_label.visible = false
	_wake_fill = _wake_bar.get_theme_stylebox("fill") as StyleBoxFlat
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.wakefulness_changed.connect(_on_wake_changed)
		eb.complain_changed.connect(func(val: float) -> void: _complain_bar.value = val)
		eb.tea_changed.connect(func(c: int, m: int) -> void:
			_tea_cups = c
			_tea_max = m
			_refresh_status()
		)
		eb.cigarette_changed.connect(func(left: int) -> void:
			_cigs = left
			_refresh_status()
		)
		eb.radar_tuned.connect(func(ch: int, freq: float, _cl: float, in_neg: bool) -> void:
			_ch = ch
			_freq = freq
			_in_neg = in_neg
			_refresh_status()
		)
		eb.dp_state_changed.connect(func(dp_id: StringName, is_on: bool, _dur: float) -> void:
			if dp_id == &"dp1":
				_dp1_on = is_on
			elif dp_id == &"dp2":
				_dp2_on = is_on
			_refresh_dp_alert(-1.0)
		)
		eb.both_dp_down_countdown.connect(func(sec: float) -> void: _refresh_dp_alert(sec))
		eb.subtitle_requested.connect(_on_subtitle)
		eb.player_mode_changed.connect(_on_mode_changed)
		eb.smoke_started.connect(func(_d: float) -> void: show_toast("Hut 1 dieu Con Ngua (+45 Tinh Tao, khoi mo 8s)", 3.5))
	_on_mode_changed(&"SEATED")
	_refresh_status()


func _process(delta: float) -> void:
	var gs := get_node_or_null("/root/GameState")
	if gs != null:
		_clock_label.text = gs.get_formatted_clock()
	if _sub_timer > 0.0:
		_sub_timer -= delta
		if _sub_timer <= 0.0:
			_subtitle_label.visible = false
			if _subtitle_box != null:
				_subtitle_box.visible = false
	if _toast_timer > 0.0 and _toast_label != null:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_label.visible = false


func show_toast(msg: String, dur: float = 2.8) -> void:
	if _toast_label == null:
		return
	_toast_label.text = msg
	_toast_label.visible = true
	_toast_timer = dur


func set_interact_prompt(text: String, progress: float) -> void:
	_prompt_label.text = text
	_prompt_label.visible = not text.is_empty()
	_hold_bar.visible = progress > 0.0
	_hold_bar.value = progress * 100.0


func _on_wake_changed(val: float, _st: StringName) -> void:
	_wake_bar.value = val
	if _wake_fill != null:
		if val > 50.0:
			_wake_fill.bg_color = Color(0.24, 0.72, 0.42, 0.95)
		elif val > 25.0:
			_wake_fill.bg_color = Color(0.85, 0.62, 0.18, 0.95)
		else:
			_wake_fill.bg_color = Color(0.88, 0.20, 0.18, 0.95)


func _refresh_status() -> void:
	var neg_tag := "  [TOA DO AM!]" if _in_neg else ""
	_status_label.text = "[Q] Tra: %d/%d  |  [C] Thuoc: %d  |  [N] Quy Tac  |  CH-%d  %.1f%s" % [_tea_cups, _tea_max, _cigs, _ch, _freq, neg_tag]


func _refresh_dp_alert(countdown: float) -> void:
	if not _dp1_on and not _dp2_on:
		_dp_alert.visible = true
		_dp_alert.text = "CANH BAO: 2 DP TAT! (%.0fs)" % maxf(0.0, countdown)
	elif not _dp1_on:
		_dp_alert.visible = true
		_dp_alert.text = "DP1: TU DIEN TAT (Nha Xe)"
	elif not _dp2_on:
		_dp_alert.visible = true
		_dp_alert.text = "DP2: BAT HUONG TAT (Cau Thang)"
	else:
		_dp_alert.visible = false


func _on_subtitle(speaker: String, text: String, duration: float) -> void:
	_subtitle_label.text = "%s: %s" % [speaker, text]
	_subtitle_label.visible = true
	if _subtitle_box != null:
		_subtitle_box.visible = true
	_sub_timer = duration


func _on_mode_changed(m: StringName) -> void:
	if _controls_label == null:
		return
	match m:
		&"SEATED":
			_controls_label.text = "[Click] Vat tren ban  |  [Chuot phai] Xoay  |  [1-4 / Cuon] Radar  |  [SPACE] Dung day"
		&"WALKING":
			_controls_label.text = "[WASD] Di  |  [Shift] Chay  |  [F] Den pin  |  [E/Click] Tuong tac  |  [R] Duoi cua  |  [SPACE] Ngoi"
		&"PEEPHOLE":
			_controls_label.text = "[E / SPACE] Thoat  |  [R] Khong mo cua (Duoi)"
		_:
			_controls_label.text = ""
