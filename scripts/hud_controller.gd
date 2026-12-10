class_name HudController
extends Control

const CH_NAMES := {
	1: "CH-1 Cổng Nhà Xe",
	2: "CH-2 Hành Lang",
	3: "CH-3 Khu Phơi Đồ",
	4: "CH-4 Miếu Thờ",
}

@onready var _clock_label: Label = %ClockLabel
@onready var _wake_label: Label = get_node_or_null("%WakeLabel")
@onready var _wake_bar: ProgressBar = %WakeBar
@onready var _complain_label: Label = get_node_or_null("%ComplainLabel")
@onready var _complain_bar: ProgressBar = %ComplainBar
@onready var _dp1_label: Label = get_node_or_null("%Dp1Label")
@onready var _dp2_label: Label = get_node_or_null("%Dp2Label")
@onready var _obj_panel: PanelContainer = get_node_or_null("%ObjectivePanel")
@onready var _obj_title: Label = get_node_or_null("%ObjectiveTitle")
@onready var _obj_body: Label = get_node_or_null("%ObjectiveBody")
@onready var _status_label: Label = %StatusLabel
@onready var _dp_alert: Label = %DpAlertLabel
@onready var _prompt_label: Label = %PromptLabel
@onready var _hold_bar: ProgressBar = %HoldBar
@onready var _subtitle_box: PanelContainer = get_node_or_null("%SubtitleBox")
@onready var _subtitle_label: Label = %SubtitleLabel
@onready var _controls_label: Label = get_node_or_null("%ControlsLabel")
@onready var _toast_label: Label = get_node_or_null("%ToastLabel")

var _dm: DefenseManager = null
var _ftue: FtuePhone = null
var _door: DoorController = null
var _radar: RadarController = null
var _drowned: DrownedStalker = null
var _tc: TeaCigaretteController = null

var _tea_cups: int = 1
var _tea_max: int = 2
var _cigs: int = 3
var _ch: int = 1
var _freq: float = 50.0
var _clarity: float = 0.0
var _in_neg: bool = false
var _dp1_on: bool = true
var _dp2_on: bool = true
var _both_down_sec: float = -1.0
var _sub_timer: float = 0.0
var _toast_timer: float = 0.0
var _ui_tick: float = 0.0
var _pulse_time: float = 0.0
var _wake_fill: StyleBoxFlat = null
var _obj_style: StyleBoxFlat = null


func bind_systems(dm: DefenseManager, ftue: FtuePhone, door: DoorController, radar: RadarController, drowned: DrownedStalker, tc: TeaCigaretteController) -> void:
	_dm = dm
	_ftue = ftue
	_door = door
	_radar = radar
	_drowned = drowned
	_tc = tc
	_refresh_live_ux()


func _ready() -> void:
	_hold_bar.visible = false
	_dp_alert.visible = false
	_subtitle_label.visible = false
	if _subtitle_box != null:
		_subtitle_box.visible = false
	if _toast_label != null:
		_toast_label.visible = false
	_wake_fill = _wake_bar.get_theme_stylebox("fill") as StyleBoxFlat
	if _obj_panel != null:
		_obj_style = _obj_panel.get_theme_stylebox("panel") as StyleBoxFlat
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.wakefulness_changed.connect(_on_wake_changed)
		eb.complain_changed.connect(_on_complain_changed)
		eb.tea_changed.connect(func(c: int, m: int) -> void:
			_tea_cups = c
			_tea_max = m
			_refresh_status()
		)
		eb.cigarette_changed.connect(func(left: int) -> void:
			_cigs = left
			_refresh_status()
		)
		eb.radar_tuned.connect(func(ch: int, freq: float, cl: float, in_neg: bool) -> void:
			_ch = ch
			_freq = freq
			_clarity = cl
			_in_neg = in_neg
			_refresh_status()
		)
		eb.dp_state_changed.connect(func(dp_id: StringName, is_on: bool, _dur: float) -> void:
			if dp_id == &"dp1":
				_dp1_on = is_on
			elif dp_id == &"dp2":
				_dp2_on = is_on
			_both_down_sec = -1.0
			_refresh_dp_alert(-1.0)
			_refresh_live_ux()
		)
		eb.both_dp_down_countdown.connect(func(sec: float) -> void:
			_both_down_sec = sec
			_refresh_dp_alert(sec)
		)
		eb.subtitle_requested.connect(_on_subtitle)
		eb.player_mode_changed.connect(_on_mode_changed)
		eb.smoke_started.connect(func(_d: float) -> void: show_toast("Hút 1 điếu Con Ngựa (+45 Tỉnh Táo, khói mờ 8s)", 3.5))
	_on_mode_changed(&"SEATED")
	_refresh_status()


func _process(delta: float) -> void:
	_pulse_time += delta
	_ui_tick += delta
	var gs := get_node_or_null("/root/GameState")
	if gs != null:
		_clock_label.text = gs.get_formatted_clock()
	if _ui_tick >= 0.12:
		_ui_tick = 0.0
		_refresh_live_ux()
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
	if _wake_label != null:
		_wake_label.text = "TỈNH TÁO: %d%%" % int(roundf(val))
	if _wake_fill != null:
		if val > 50.0:
			_wake_fill.bg_color = Color(0.24, 0.72, 0.42, 0.95)
		elif val > 25.0:
			_wake_fill.bg_color = Color(0.85, 0.62, 0.18, 0.95)
		else:
			_wake_fill.bg_color = Color(0.88, 0.20, 0.18, 0.95)


func _on_complain_changed(val: float) -> void:
	_complain_bar.value = val
	if _complain_label != null:
		_complain_label.text = "KHIẾU NẠI: %d%%" % int(roundf(val))


func _refresh_status() -> void:
	var ch_name: String = str(CH_NAMES.get(_ch, "CH-%d" % _ch))
	var sig_pct := int(roundf(_clarity * 100.0))
	var sig_tag := ""
	if _in_neg:
		sig_tag = " [! TỌA ĐỘ ÂM - CUỘN RA !]"
	elif _clarity >= 0.85:
		sig_tag = " [NÉT %d%%]" % sig_pct
	else:
		sig_tag = " [NHIỄU %d%% - Cuộn chuột]" % sig_pct
	_status_label.text = "[Q] Trà: %d/%d  |  [C] Thuốc: %d  |  [N] Quy Tắc  |  %s (%.1f)%s" % [_tea_cups, _tea_max, _cigs, ch_name, _freq, sig_tag]


func _refresh_dp_alert(countdown: float) -> void:
	if not _dp1_on and not _dp2_on:
		_dp_alert.visible = true
		_dp_alert.text = "NGUY HIỂM: CẢ 2 DP TẮT! Còn %.0fs → Sửa ngay!" % maxf(0.0, countdown)
	elif not _dp1_on:
		_dp_alert.visible = true
		_dp_alert.text = "CẢNH BÁO: MẤT ĐIỆN (DP1 TẮT)!"
	elif not _dp2_on:
		_dp_alert.visible = true
		_dp_alert.text = "CẢNH BÁO: BÁT HƯƠNG DP2 TẮT!"
	else:
		_dp_alert.visible = false


func _refresh_live_ux() -> void:
	var blink := sin(_pulse_time * 8.0) > 0.0
	if _dm != null:
		_update_dp_row(_dp1_label, "DP1 Tủ Điện", _dm.dp1_on, _dm.dp1_durability, blink)
		_update_dp_row(_dp2_label, "DP2 Bát Hương", _dm.dp2_on, _dm.dp2_durability, blink)
	if _obj_title == null or _obj_body == null:
		return
	var gs := get_node_or_null("/root/GameState")
	var urgent := false
	var lines: PackedStringArray = []

	if _ftue != null and not _ftue.completed and gs != null and gs.shift_mode == &"standard":
		_obj_title.text = "HƯỚNG DẪN CA TRỰC (12AM - 1AM)"
		match _ftue.step:
			FtuePhone.Step.RINGING:
				urgent = true
				lines.append("[1/4] Điện thoại bàn đang REO! Click điện thoại đỏ hoặc bấm [E] để nghe.")
			FtuePhone.Step.STEP_TUNE_CH1:
				var cl_pct := int(roundf((_radar.clarity if _radar != null else _clarity) * 100.0))
				lines.append("[2/4] Bấm [1] chọn CH-1 (hoặc [TAB] zoom CRT), cuộn chuột vặn núm cho NÉT ≥ 85%% (hiện tại: %d%%)." % cl_pct)
			FtuePhone.Step.STEP_FIRST_KNOCK:
				urgent = true
				lines.append("[3/4] Anh Hậu đang gõ cửa! Bấm [SPACE] đứng dậy → tới Cửa Sắt bấm [E] soi & mở cửa.")
			FtuePhone.Step.STEP_FIX_BREAKER:
				urgent = true
				lines.append("[4/4] MẤT ĐIỆN DP1! Mở cửa ra Hành Lang → quẹo TRÁI → đi thẳng xuống Nhà Xe, giữ [E] 2.5s gạt cầu dao.")
			_:
				lines.append("Chờ cuộc gọi bàn giao ca...")
	else:
		if _dm != null and not _dm.dp1_on:
			urgent = true
			lines.append("[!] DP1 TỦ ĐIỆN TẮT → Ra Hành Lang, quẹo TRÁI → Nhà Xe (Giữ [E] 2.5s)")
		elif _dm != null and _dm.dp1_durability < 0.25:
			lines.append("[>] DP1 Tủ Điện sắp tắt (%d%%) → Nhà Xe (quẹo TRÁI)" % int(_dm.dp1_durability * 100.0))
		if _dm != null and not _dm.dp2_on:
			urgent = true
			lines.append("[!] DP2 BÁT HƯƠNG TẮT → Ra Hành Lang, quẹo PHẢI → Cầu Thang (Giữ [E] 2.5s)")
		elif _dm != null and _dm.dp2_durability < 0.25:
			lines.append("[>] DP2 Bát Hương sắp tắt (%d%%) → Cầu Thang (quẹo PHẢI)" % int(_dm.dp2_durability * 100.0))
		if _drowned != null and _drowned.active:
			urgent = true
			lines.append("[!] BÓNG ĐEN TRONG GƯƠNG! Quay 180° bật Đèn Pin [F] chiếu 1s!")
		if _door != null and not _door.active_case.is_empty():
			urgent = true
			var npc := _door.active_case.get("npc") as NpcProfile
			var nm := npc.display_name if npc != null else "Người lạ"
			var cam_ch := npc.cam_channel if npc != null else 1
			var rem := int(ceilf(_door.get_knock_remaining_sec()))
			lines.append("[!] %s đang gõ cửa (%ds)! Soi Cam [%d] + [N] Quy Tắc → [SPACE] ra Mở [E] / Đuổi [R]" % [nm, rem, cam_ch])
		if gs != null and gs.wakefulness < 48.0:
			if _tea_cups > 0:
				lines.append("[>] Buồn ngủ (%d%%)! Bấm [Q] uống Trà Đá (hoặc [C] hút Thuốc)" % int(gs.wakefulness))
			else:
				lines.append("[>] Buồn ngủ & HẾT TRÀ! Ra Sảnh Chờ (quẹo TRÁI) giữ [E] Máy Nước")
		if lines.is_empty():
			_obj_title.text = "NHIỆM VỤ HIỆN TẠI"
			lines.append("[OK] Quan sát Radar ([TAB] zoom CRT + [1-4/Cuộn]) & đối chiếu [N] Sổ Quy Tắc đến 6:00 AM.")
		else:
			_obj_title.text = "CẢNH BÁO KHẨN CẤP!" if urgent else "VIỆC CẦN LÀM"

	_obj_body.text = "\n".join(lines)
	if _obj_style != null:
		if urgent:
			_obj_style.border_color = Color(1.0, 0.24, 0.2, 0.95) if blink else Color(0.65, 0.14, 0.12, 0.75)
			_obj_title.add_theme_color_override("font_color", Color(1.0, 0.36, 0.28) if blink else Color(1.0, 0.72, 0.32))
		else:
			_obj_style.border_color = Color(0.88, 0.68, 0.28, 0.85)
			_obj_title.add_theme_color_override("font_color", Color(0.98, 0.82, 0.36))


func _update_dp_row(lbl: Label, title: String, is_on: bool, dur: float, blink: bool) -> void:
	if lbl == null:
		return
	var pct := int(roundf(dur * 100.0))
	if not is_on:
		lbl.text = "%s: 0%% [TẮT!]" % title
		lbl.add_theme_color_override("font_color", Color(1.0, 0.22, 0.18) if blink else Color(0.75, 0.18, 0.16))
	elif dur < 0.25:
		lbl.text = "%s: %d%% [SẮP TẮT]" % [title, pct]
		lbl.add_theme_color_override("font_color", Color(1.0, 0.76, 0.22))
	else:
		lbl.text = "%s: %d%% [BẬT]" % [title, pct]
		lbl.add_theme_color_override("font_color", Color(0.36, 0.92, 0.48))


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
			_controls_label.text = "[TAB/Click CRT] Zoom CRT  |  [1-4/Cuộn] Vặn Núm  |  [Chuột phải] Xoay  |  [SPACE] Đứng dậy"
		&"CRT_FOCUS":
			_controls_label.text = "[1-4] Đổi Kênh  |  [Cuộn / A-D] Vặn Núm Dò Sóng  |  [TAB / Chuột phải] Thoát Zoom"
		&"WALKING":
			_controls_label.text = "[WASD] Đi  |  [Shift] Chạy  |  [F] Đèn pin  |  [E] Tương tác  |  [R] Đuổi  |  [SPACE] Ngồi"
		&"PEEPHOLE":
			_controls_label.text = "[E / SPACE] Thoát  |  [R] Không mở cửa (Đuổi)"
		_:
			_controls_label.text = ""
