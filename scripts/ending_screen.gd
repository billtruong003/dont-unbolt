class_name EndingScreen
extends Control

var last_ending_id: StringName = &""
var secret_stinger_active: bool = false
var true_ending_active: bool = false
var stamp_slammed: bool = false

@onready var _bg: ColorRect = %Bg
@onready var _retro_canvas: Control = %RetroCanvas
@onready var _osd: Label = %OsdHeader
@onready var _caption: Label = %SceneCaption
@onready var _paper: Control = %PaperSheet
@onready var _org: Label = %HeaderOrg
@onready var _stamp_pivot: Control = %StampPivot
@onready var _stamp: Label = %StampLabel
@onready var _title: Label = %TitleLabel
@onready var _body: Label = %BodyLabel
@onready var _btn_retry: Button = %BtnRetry
@onready var _btn_menu: Button = %BtnMenu

var _reveal_seq: int = 0
var _boil_tick: float = 0.0
var _boil_frame: int = 0
var _hover_idx: int = 0
var _full_body_text: String = ""
var _typed_chars: int = 0
var _type_timer: float = 0.0
var _typing_active: bool = false


func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	_apply_retro_paper_fonts()
	_retro_canvas.draw.connect(_draw_vhs_overlay)
	_paper.draw.connect(_draw_torn_paper)
	_stamp_pivot.draw.connect(_draw_red_rubber_stamp)

	_btn_retry.mouse_entered.connect(func() -> void: _hover_idx = 0; _paper.queue_redraw())
	_btn_menu.mouse_entered.connect(func() -> void: _hover_idx = 1; _paper.queue_redraw())
	_btn_retry.focus_entered.connect(func() -> void: _hover_idx = 0; _paper.queue_redraw())
	_btn_menu.focus_entered.connect(func() -> void: _hover_idx = 1; _paper.queue_redraw())

	_btn_retry.pressed.connect(func() -> void:
		get_tree().paused = false
		var gs := get_node_or_null("/root/GameState")
		if gs != null:
			gs.start_shift(gs.shift_mode)
		get_tree().reload_current_scene()
	)
	_btn_menu.pressed.connect(func() -> void:
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.shift_started.connect(func(_m: StringName, _s: int) -> void:
			_reveal_seq += 1
			visible = false
			secret_stinger_active = false
			true_ending_active = false
			stamp_slammed = false
		)
		eb.shift_ended.connect(func(eid: StringName, stats: Dictionary) -> void:
			show_ending(eid, stats, false)
		)
		if eb.has_signal("locale_changed"):
			eb.locale_changed.connect(func(_l: StringName) -> void: _refresh_button_labels())


func _apply_retro_paper_fonts() -> void:
	SketchUi.style_retro_label(_osd, 15, Color(0.93, 0.90, 0.78, 0.96), 4)
	SketchUi.style_retro_label(_caption, 14, Color(0.92, 0.88, 0.76, 0.96), 4)
	var f := SketchUi.get_retro_font()
	for entry: Array in [
		[_org, 12, Color(0.28, 0.23, 0.18, 0.92)],
		[_title, 15, Color(0.09, 0.09, 0.12, 0.98)],
		[_body, 13, Color(0.13, 0.15, 0.20, 0.96)],
		[_stamp, 14, Color(0.76, 0.08, 0.08, 0.92)],
	]:
		var lbl := entry[0] as Label
		if lbl != null:
			if f != null:
				lbl.add_theme_font_override("font", f)
			lbl.add_theme_font_size_override("font_size", int(entry[1]))
			lbl.add_theme_color_override("font_color", entry[2] as Color)
			lbl.add_theme_constant_override("outline_size", 0)
	var empty := StyleBoxEmpty.new()
	for btn: Button in [_btn_retry, _btn_menu]:
		if btn != null:
			btn.flat = true
			for st: String in ["normal", "hover", "pressed", "focus", "disabled"]:
				btn.add_theme_stylebox_override(st, empty)
			if f != null:
				btn.add_theme_font_override("font", f)
			btn.add_theme_font_size_override("font_size", 14)
			btn.add_theme_constant_override("outline_size", 0)


func _tr(vi_s: String, en_s: String) -> String:
	var loc := get_node_or_null("/root/Loc")
	if loc != null and loc.has_method("tr_pair"):
		return str(loc.tr_pair(vi_s, en_s))
	return vi_s


func _refresh_button_labels() -> void:
	if _btn_retry != null:
		_btn_retry.text = "> " + _tr("TRỰC LẠI CA ĐÊM", "REPLAY NIGHT SHIFT")
	if _btn_menu != null:
		_btn_menu.text = "> " + _tr("VỀ BĂNG CHÍNH", "RETURN TO MAIN TAPE")


func _process(delta: float) -> void:
	if not visible:
		return
	if DisplayServer.get_name() != "headless" and Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_boil_tick += delta
	if _boil_tick >= 0.166:
		_boil_tick = 0.0
		_boil_frame = (_boil_frame + 1) % 32
		_paper.queue_redraw()
		_retro_canvas.queue_redraw()
		if stamp_slammed:
			_stamp_pivot.queue_redraw()
	if _typing_active:
		_type_timer -= delta
		while _type_timer <= 0.0 and _typing_active:
			_typed_chars += 2
			if _typed_chars >= _full_body_text.length():
				_body.visible_characters = -1
				_typing_active = false
				_slam_red_stamp()
				break
			_body.visible_characters = _typed_chars
			_type_timer += 0.022


func _slam_red_stamp() -> void:
	stamp_slammed = true
	_stamp_pivot.visible = true
	_stamp_pivot.queue_redraw()
	var audio := get_node_or_null("/root/AudioSynth")
	if audio != null:
		audio.play_sfx_varied(&"crt_btn_clunk", 1.5, 0.78, 0.88)


func show_ending(ending_id: StringName, stats: Dictionary, immediate_card: bool = true) -> void:
	_reveal_seq += 1
	var seq := _reveal_seq
	last_ending_id = ending_id
	var neg_hits := int(stats.get("neg_coord_hits", 0))
	var has_muddy_log := bool(stats.get("muddy_log_found", false))
	secret_stinger_active = (ending_id == &"dawn_6am" and neg_hits >= 2)
	true_ending_active = (ending_id == &"dawn_6am" and has_muddy_log and not secret_stinger_active)
	stamp_slammed = false
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_refresh_button_labels()
	_hover_idx = 0
	_btn_retry.grab_focus()

	match ending_id:
		&"dawn_6am":
			_bg.color = Color(0.14, 0.10, 0.04, 0.14)
			if true_ending_active:
				_osd.text = _tr("PLAY ▶  SP   06:32:10 AM   14.11.1998   [HỒ SƠ KHỞI TỐ HẦM B1]", "PLAY ▶  SP   06:32:10 AM   NOV 14 1998   [BASEMENT B1 REOPENED]")
				_org.text = _tr("CƠ QUAN ĐIỀU TRA — BIÊN BẢN THU GIỮ SỔ TRỰC 13/11/1997", "CRIMINAL INVESTIGATION — SEIZED 1997 FLOOD LOGBOOK")
				_title.text = _tr("ENDING 1C (TRUE ENDING): KHUI NẮP BÊ TÔNG HẦM LÔ C", "ENDING 1C (TRUE ENDING): BREAKING THE BASEMENT SEAL")
				_caption.text = _tr("06:30 sáng: Tiếng búa khoan bê tông vang rền dưới gầm cầu thang. Lệnh khóa hầm năm 1997 bị phơi bày.", "06:30 AM: Jackhammers shatter the concrete beneath the stairwell shrine. The 1997 cover-up is exposed.")
				_stamp.text = _tr("KHỞI TỐ VỤ ÁN\nHẦM LÔ C", "CASE REOPENED\nBLOCK C B1")
				_full_body_text = _tr(
					"Nhờ cứu sống cư dân trong đêm giỗ đầu 13/11, bạn đã giữ được Tờ Biên Bản Dính Bùn năm 1997.\n\n• 06:15 AM: Bạn từ chối phong bì 150.000đ bịt miệng và nộp thẳng bằng chứng cho Công An Phường.\n• 06:32 AM: Nắp xi măng dưới Miếu Thờ được đục mở — trả lại tên tuổi cho Cô Thủy và những người kẹt dưới hầm B1.",
					"By protecting the residents on Nov 13, you recovered the Mud-Stained 1997 Logbook.\n\n• 06:15 AM: You refused the hush money and handed the signed order directly to Ward Police.\n• 06:32 AM: Concrete beneath the stairwell shrine was broken open—giving Thuy and the B1 victims rest at last."
				)
			elif secret_stinger_active:
				_osd.text = _tr("PLAY ▶  SP   06:00:00 AM   [DƯ ÂM TỌA ĐỘ ÂM -13.4 MHz]", "PLAY ▶  SP   06:00:00 AM   [SYNCED AT -13.4 MHz]")
				_org.text = _tr("PHIẾU THANH TOÁN CA ĐÊM — CHUNG CƯ HOÀNG HÔN LÔ C", "NIGHT SHIFT VOUCHER — TWILIGHT BLOCK C")
				_title.text = _tr("ENDING 1B: BÌNH MINH & DƯ ÂM TẦNG ÂM", "ENDING 1B: DAWN & NEGATIVE ECHO")
				_caption.text = _tr("\"Bánh mì Sài Gòn nóng giòn đây...\" — Chiếc CRT đã rút điện vẫn lóe sáng bóng lưng chính bạn dưới hầm nước.", "\"Hot Saigon baguette...\" — Behind you, the unplugged CRT still glows with your own silhouette underwater.")
				_stamp.text = _tr("ĐỒNG BỘ SÓNG ÂM\n[-13.4 MHz]", "NEGATIVE SYNC\n[-13.4 MHz]")
				_full_body_text = _tr(
					"• Thù lao ca đêm: 150.000 VNĐ (Tiền mặt)\n• Khiếu nại cư dân: %d%%\n\n[GHI CHÚ BẤT THƯỜNG — %d LẦN CHẠM SÓNG ÂM]\nSợi cáp đồng trục thứ 5 dưới nền xi măng vẫn chưa tắt. Trên màn kính đen, bóng lưng của bạn vẫn đang ngồi trực ở Tầng Âm B1." % [int(roundf(float(stats.get("complain", 0.0)))), neg_hits],
					"• Shift pay: 150,000 VND (Cash)\n• Resident complaints: %d%%\n\n[ANOMALY LOG — %d NEGATIVE TUNINGS]\nThe 5th coaxial line under the concrete never shut off. On the dead glass, your reflection is still sitting down in Basement B1." % [int(roundf(float(stats.get("complain", 0.0)))), neg_hits]
				)
			else:
				_osd.text = _tr("PLAY ▶  SP   06:00:00 AM   14.11.1998 — BÌNH MINH", "PLAY ▶  SP   06:00:00 AM   NOV 14 1998 — DAWN")
				_org.text = _tr("PHIẾU CHI LƯƠNG CA ĐÊM — BAN QUẢN LÝ LÔ C", "CASH PAYROLL SLIP — BLOCK C MANAGEMENT")
				_title.text = _tr("ENDING 1A: BÌNH MINH CỦA NGƯỜI LAO ĐỘNG", "ENDING 1A: WORKING MAN'S DAWN")
				_caption.text = _tr("Nắng sớm Sài Gòn chiếu xiên qua khe cửa sắt. Tiếng chim sẻ và tiếng rao bánh mì vang lên đầu hẻm...", "Early Saigon sunlight cuts through the iron door. Sparrows chirp over a distant street vendor's call...")
				_stamp.text = _tr("ĐÃ THANH TOÁN\n150.000 VNĐ", "PAID IN CASH\n150,000 VND")
				_full_body_text = _tr(
					"• Mức thù lao ca thử việc: 150.000 VNĐ\n• Mức phản ánh cư dân: %d%% / 100%%\n• Ghi nhận bàn giao: \"Trụ qua nổi đêm 13/11 vậy là cứng bóng vía hơn thằng Tuấn ca trước rồi đó chú em.\"" % int(roundf(float(stats.get("complain", 0.0)))),
					"• Probation shift pay: 150,000 VND\n• Resident complaints: %d%% / 100%%\n• Handover note: \"Surviving the Nov 13 shift puts your nerves way ahead of Tuan from the last watch, kid.\"" % int(roundf(float(stats.get("complain", 0.0))))
				)

		&"madman":
			_bg.color = Color(0.10, 0.03, 0.03, 0.20)
			_osd.text = _tr("STOP ■  SP   BIÊN BẢN KỶ LUẬT KHẨN — ĐỦ DẤU ĐỎ", "STOP ■  SP   DISCIPLINARY TERMINATION")
			_org.text = _tr("BAN QUẢN LÝ CHUNG CƯ HOÀNG HÔN — PHÒNG NHÂN SỰ", "TWILIGHT APARTMENT — PERSONNEL OFFICE")
			_title.text = _tr("ENDING 2: QUYẾT ĐỊNH SA THẢI NGAY TRONG ĐÊM", "ENDING 2: IMMEDIATE TERMINATION")
			_caption.text = _tr("Cư dân đập cửa la ó ngoài hành lang. Tổ trưởng gọi điện quát tháo thu hồi chìa khóa...", "Angry residents pound the corridor rails. The supervisor barks over the line demanding your keys...")
			_stamp.text = _tr("SA THẢI\nKHÔNG LƯƠNG", "TERMINATED\nNO PAY")
			_full_body_text = _tr(
				"QUYẾT ĐỊNH CHẤM DỨT HỢP ĐỒNG THỬ VIỆC\n\n• Vi phạm: Khóa trái cửa bỏ mặc cư dân thật ngoài hành lang vượt mức cho phép.\n• Xử lý: Thu hồi chìa khóa phòng trực Lô C ngay lập tức. (Ít nhất... bạn đã bước ra khỏi tòa nhà này khi trời chưa sáng).",
				"PROBATIONARY CONTRACT REVOKED\n\n• Violation: Repeatedly locking real residents out in the night corridor.\n• Action: Turn in your booth keys immediately. (At least... you walked away from Block C alive)."
			)

		_:
			var eid: StringName = stats.get("entity", &"mimic")
			_bg.color = Color(0.02, 0.04, 0.06, 0.22)
			_osd.text = _tr("REC ●  CAM-02 HÀNH LANG TRỆT   06:18:04 AM   14.11.1998", "REC ●  CAM-02 GROUND HALL   06:18:04 AM   NOV 14 1998")
			_org.text = _tr("CÔNG AN PHƯỜNG — TRÍCH XUẤT BĂNG VHS HIỆN TRƯỜNG", "WARD POLICE — SEIZED VHS EVIDENCE LOG")
			_title.text = _tr("ENDING 3: BẢO VỆ CA ĐÊM MẤT TÍCH [%s]" % str(eid).to_upper(), "ENDING 3: NIGHT GUARD MISSING [%s]" % str(eid).to_upper())
			_caption.text = _tr("Băng VHS CAM-02 sáng hôm sau: Cửa sắt mở toang, cây đèn pin lăn dưới sàn gạch ẩm vẫn còn sáng đèn...", "CAM-02 VHS tape next morning: The iron door stands wide open; a lit flashlight rolls on the damp tiles...")
			_stamp.text = _tr("HỒ SƠ MẤT TÍCH\nCHƯA RÕ TUNG TÍCH", "MISSING PERSON\nUNSOLVED")
			_full_body_text = _get_entity_report(eid)

	_body.text = _full_body_text
	var sd := get_node_or_null("/root/ShaderDirector")
	var fast: bool = immediate_card or DisplayServer.get_name() == "headless" or (sd != null and sd.fast_test_mode)
	if fast:
		_paper.visible = true
		_paper.modulate.a = 1.0
		_body.visible_characters = -1
		_typing_active = false
		stamp_slammed = true
		_stamp_pivot.visible = true
	else:
		_paper.visible = true
		_paper.modulate.a = 0.0
		_body.visible_characters = 0
		_typed_chars = 0
		_stamp_pivot.visible = false
		await get_tree().create_timer(1.3).timeout
		if not is_inside_tree() or _reveal_seq != seq:
			return
		var tw := create_tween()
		tw.tween_property(_paper, "modulate:a", 1.0, 0.45)
		_typing_active = true
		_type_timer = 0.02


func _get_entity_report(eid: StringName) -> String:
	match eid:
		&"shrine_keeper":
			return _tr(
				"GHI NHẬN HIỆN TRƯỜNG (06:18 AM):\n• Cả Cầu Dao Tổng (DP1) và Bát Hương Cầu Thang (DP2) đều tắt lạnh.\n• Tro nhang ướt bùn trải dài từ miếu thờ vào tới ghế ngồi.\n• Gợi ý sống sót: Ra khắc phục ngay khi 1 trong 2 đèn báo trên bàn vừa chuyển đỏ.",
				"SCENE NOTES (06:18 AM):\n• Both Garage Breaker (DP1) and Stairwell Incense (DP2) were stone cold.\n• Wet ash trails from the stairwell altar straight to the guard chair.\n• Survival tip: Repair DP1 or DP2 immediately before both go dark together."
			)
		&"drowned":
			return _tr(
				"GHI NHẬN HIỆN TRƯỜNG (06:18 AM):\n• Bát hương cầu thang tắt ngúm, vũng nước bùn đen từ hầm B1 tràn ngập hành lang.\n• Gợi ý sống sót: Giữ nhang DP2 luôn cháy; khi nhang tắt phải rọi Đèn Pin [F] thẳng vào vũng nước đen để ép đôi tay lặn xuống!",
				"SCENE NOTES (06:18 AM):\n• Stairwell incense burned out; black Basement B1 silt water pooled across the hall.\n• Survival tip: Keep DP2 lit; if it dies, shine Flashlight [F] onto the black puddle to force those hands down!"
			)
		&"glitch":
			return _tr(
				"GHI NHẬN HIỆN TRƯỜNG (06:18 AM):\n• Đèn hình CRT nổ khét ở dải tần âm [-13.4 MHz].\n• Gợi ý sống sót: Khi nghe tiếng rít đỏ Tọa Độ Âm, phải vặn núm tần số lướt qua ngay dưới 1.5 giây.",
				"SCENE NOTES (06:18 AM):\n• The CRT picture tube imploded while locked onto [-13.4 MHz].\n• Survival tip: Sweep rapidly past red Negative Coordinate static in under 1.5 seconds."
			)
		_:
			return _tr(
				"GHI NHẬN HIỆN TRƯỜNG (06:18 AM):\n• Chốt cửa sắt phòng trực được chính bảo vệ mở từ bên trong lúc nửa đêm.\n• Gợi ý sống sót: Đối chiếu kỹ bằng chứng trên CH-1..4, bóng lưng trên CH-2 và Tờ Giấy Quy Tắc trước khi mở chốt.",
				"SCENE NOTES (06:18 AM):\n• The heavy iron bolt was unlatched from the inside past midnight.\n• Survival tip: Cross-check CH-1..4 evidence, CH-2 hallway shadow, and Night Rules before unbolting."
			)


func _draw_vhs_overlay() -> void:
	var sz := _retro_canvas.size
	for y in range(0, int(sz.y), 4):
		_retro_canvas.draw_line(Vector2(0, y), Vector2(sz.x, y), Color(0, 0, 0, 0.16), 1.0)
	var track_y := fmod(float(_boil_frame) * 23.0, maxf(sz.y, 1.0))
	_retro_canvas.draw_rect(Rect2(0, track_y, sz.x, 3.0), Color(1.0, 0.96, 0.85, 0.06), true)


func _draw_torn_paper() -> void:
	var w := _paper.size.x
	var h := _paper.size.y
	# Drop shadow + aged 1998 cement-manila paper polygon with jagged torn bottom edge
	var pts := PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h - 10.0)])
	var segs := 18
	for i in range(segs, -1, -1):
		var px := (w * float(i)) / float(segs)
		var jag := 7.0 if (i % 2 == 0) else 0.0
		pts.append(Vector2(px, h - jag))
	var sh_pts := PackedVector2Array()
	for p in pts:
		sh_pts.append(p + Vector2(8.0, 10.0))
	_paper.draw_colored_polygon(sh_pts, Color(0, 0, 0, 0.62))
	_paper.draw_colored_polygon(pts, Color(0.85, 0.80, 0.68, 0.96))

	# Faint horizontal notebook lines + vertical faded red margin + coffee ring stain
	for ly in range(48, int(h) - 24, 24):
		_paper.draw_line(Vector2(14, ly), Vector2(w - 14, ly), Color(0.32, 0.44, 0.58, 0.18), 1.0)
	_paper.draw_line(Vector2(30, 10), Vector2(30, h - 14), Color(0.72, 0.22, 0.20, 0.35), 1.5)
	_paper.draw_arc(Vector2(w - 74, 62), 34.0, 0.2, 5.6, 24, Color(0.42, 0.26, 0.12, 0.14), 3.0)
	# Rusty top-left iron staple
	_paper.draw_line(Vector2(16, 22), Vector2(36, 14), Color(0.25, 0.18, 0.15, 0.85), 2.5)

	# 6-FPS Boiling Hand-Sketched Red Ballpoint Pen Oval around active choice!
	var target_btn := _btn_retry if _hover_idx == 0 else _btn_menu
	if target_btn != null:
		var r := Rect2(target_btn.position + _btn_retry.get_parent().position, target_btn.size)
		_draw_boiling_pen_oval(_paper, r.grow_individual(6.0, 3.0, 6.0, 3.0), Color(0.76, 0.08, 0.08, 0.88))


func _draw_boiling_pen_oval(canvas: Control, rect: Rect2, col: Color) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9001 + _boil_frame * 37
	var center := rect.position + rect.size * 0.5
	var rx := rect.size.x * 0.5
	var ry := rect.size.y * 0.55
	for pass_i in range(2):
		var prev := Vector2.ZERO
		var steps := 20
		for s in range(steps + 1):
			var ang := (TAU * float(s)) / float(steps) + float(pass_i) * 0.15
			var jx := rng.randf_range(-1.8, 1.8)
			var jy := rng.randf_range(-1.5, 1.5)
			var pt := center + Vector2(cos(ang) * rx + jx, sin(ang) * ry + jy)
			if s > 0:
				canvas.draw_line(prev, pt, col, 1.8 if pass_i == 0 else 1.1)
			prev = pt


func _draw_red_rubber_stamp() -> void:
	if not stamp_slammed:
		return
	var sz := _stamp_pivot.size
	var col := Color(0.76, 0.09, 0.08, 0.86)
	_stamp_pivot.draw_rect(Rect2(2, 2, sz.x - 4, sz.y - 4), col, false, 3.0)
	_stamp_pivot.draw_rect(Rect2(7, 7, sz.x - 14, sz.y - 14), col, false, 1.2)
