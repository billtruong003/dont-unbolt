class_name EndingScreen
extends Control

var last_ending_id: StringName = &""
var last_ending_code: StringName = &""
var secret_stinger_active: bool = false
var true_ending_active: bool = false
var insanity_ending_active: bool = false
var stamp_slammed: bool = false
var current_page: int = 1
var total_pages: int = 2
var page1_text: String = ""
var page2_text: String = ""
var report_text: String = ""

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
var _btn_page: Button = null
var _page_badge: Label = null
var _unlock_banner: Label = null
var _ending_stats: Dictionary = {}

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

	_page_badge = Label.new()
	_page_badge.name = "PageBadge"
	_page_badge.position = Vector2(360.0, 24.0)
	_page_badge.size = Vector2(124.0, 24.0)
	_page_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var f_b := SketchUi.get_retro_font()
	if f_b != null:
		_page_badge.add_theme_font_override("font", f_b)
	_page_badge.add_theme_font_size_override("font_size", 12)
	_page_badge.add_theme_color_override("font_color", Color(0.56, 0.14, 0.12, 0.92))
	_paper.add_child(_page_badge)
	_unlock_banner = Label.new()
	_unlock_banner.name = "NewEndingBanner"
	_unlock_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_unlock_banner.offset_left = -240.0
	_unlock_banner.offset_right = 240.0
	_unlock_banner.offset_top = 52.0
	_unlock_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	SketchUi.style_retro_label(_unlock_banner, 17, Color(1.0, 0.79, 0.36), 4)
	add_child(_unlock_banner)

	_btn_page = Button.new()
	_btn_page.name = "BtnPageFlip"
	_btn_page.position = Vector2(38.0, 384.0)
	_btn_page.size = Vector2(440.0, 32.0)
	_btn_page.flat = true
	var empty_p := StyleBoxEmpty.new()
	for st_p: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		_btn_page.add_theme_stylebox_override(st_p, empty_p)
	if f_b != null:
		_btn_page.add_theme_font_override("font", f_b)
	_btn_page.add_theme_font_size_override("font_size", 14)
	_btn_page.add_theme_color_override("font_color", Color(0.68, 0.08, 0.08, 0.98))
	_btn_page.add_theme_color_override("font_hover_color", Color(0.92, 0.12, 0.10, 1.0))
	_btn_page.pressed.connect(func() -> void: flip_next_page())
	_paper.add_child(_btn_page)

	var credit_lbl := Label.new()
	credit_lbl.name = "StudioCreditFooter"
	credit_lbl.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	credit_lbl.offset_left = -380.0
	credit_lbl.offset_right = -24.0
	credit_lbl.offset_top = -30.0
	credit_lbl.offset_bottom = -8.0
	credit_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	SketchUi.style_retro_label(credit_lbl, 11, Color(0.84, 0.80, 0.72, 0.72), 3)
	credit_lbl.text = "DON'T UNBOLT  ·  © Bill Studio (billthedevstudio)"
	add_child(credit_lbl)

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
			show_ending.call_deferred(eid, stats, false)
		)
		if eb.has_signal("locale_changed"):
			eb.locale_changed.connect(func(_l: StringName) -> void:
				_refresh_button_labels()
				if visible:
					_refresh_report(last_ending_id, _ending_stats)
					if current_page == 3:
						set_page(3, true)
			)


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
		_btn_retry.text = "> " + _tr("CHƠI LẠI CA ĐÊM", "PLAY AGAIN")
	if _btn_menu != null:
		_btn_menu.text = "> " + _tr("VỀ MÀN HÌNH CHÍNH", "MAIN MENU")
	if _btn_page != null:
		if current_page == 1:
			_btn_page.text = "> " + _tr("LẬT TRANG 2: QUYẾT ĐỊNH CỦA BẠN", "NEXT PAGE: YOUR CHOICE")
		elif total_pages == 3:
			_btn_page.text = _t(&"REPORT_TITLE") if current_page == 2 else _t(&"REPORT_RETURN")
		else:
			_btn_page.text = "< " + _tr("XEM LẠI TRANG 1", "BACK TO PAGE 1")
	if _page_badge != null:
		_page_badge.text = _t(&"REPORT_PAGE") % [current_page, total_pages]


func set_page(page_idx: int, instant: bool = false) -> void:
	current_page = clampi(page_idx, 1, total_pages)
	_full_body_text = page1_text if current_page == 1 else (page2_text if current_page == 2 else report_text)
	_body.text = _full_body_text
	_refresh_button_labels()
	var on_p2: bool = (current_page == 2)
	if _btn_retry != null:
		_btn_retry.visible = current_page == total_pages
	if _btn_menu != null:
		_btn_menu.visible = current_page == total_pages
	if instant:
		_body.visible_characters = -1
		_typing_active = false
		if on_p2:
			stamp_slammed = true
			_stamp_pivot.visible = true
			_stamp_pivot.queue_redraw()
		else:
			_stamp_pivot.visible = false
	else:
		_body.visible_characters = 0
		_typed_chars = 0
		_typing_active = true
		_type_timer = 0.018
		if not on_p2:
			_stamp_pivot.visible = false
	var audio := get_node_or_null("/root/AudioSynth")
	if audio != null and not instant:
		audio.play_sfx_varied(&"paper_rustle", -2.0, 0.92, 1.12)
	_paper.queue_redraw()


func flip_next_page() -> void:
	var nxt: int = current_page % total_pages + 1
	var sd := get_node_or_null("/root/ShaderDirector")
	var fast: bool = DisplayServer.get_name() == "headless" or (sd != null and sd.fast_test_mode)
	set_page(nxt, fast)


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
				if current_page == 2:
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
	_ending_stats = stats
	total_pages = 3 if stats.has("door_report") else 2
	_refresh_report(ending_id, stats)
	var neg_hits := int(stats.get("neg_coord_hits", 0))
	var has_muddy_log := bool(stats.get("muddy_log_found", false))
	secret_stinger_active = (ending_id == &"dawn_6am" and neg_hits >= 2)
	true_ending_active = (ending_id == &"dawn_6am" and has_muddy_log and not secret_stinger_active)
	insanity_ending_active = (ending_id == &"insane")
	last_ending_code = &"1C" if true_ending_active else (&"1B" if secret_stinger_active else (&"1A" if ending_id == &"dawn_6am" else (&"2" if ending_id == &"madman" else (&"4" if insanity_ending_active else &"3"))))
	stamp_slammed = false
	current_page = 1
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_refresh_button_labels()
	_hover_idx = 0
	if _btn_page != null:
		_btn_page.grab_focus()

	match ending_id:
		&"dawn_6am":
			_bg.color = Color(0.14, 0.10, 0.04, 0.14)
			if true_ending_active:
				_osd.text = _tr("06:32 SÁNG · 14/11/1998 — HỒ SƠ KHỞI TỐ HẦM B1", "06:32 AM · NOV 14, 1998 — BASEMENT B1 REOPENED")
				_org.text = _tr("CƠ QUAN ĐIỀU TRA — BIÊN BẢN THU GIỮ SỔ TRỰC 13/11/1997", "CRIMINAL INVESTIGATION — SEIZED 1997 FLOOD LOGBOOK")
				_title.text = _tr("KẾT CỤC 1C (CHÍNH THỨC): KHUI NẮP BÊ TÔNG HẦM LÔ C", "ENDING 1C (TRUE ENDING): BREAKING THE BASEMENT SEAL")
				_caption.text = _tr("06:30 sáng: Tiếng búa khoan bê tông vang rền dưới gầm cầu thang. Lệnh khóa hầm năm 1997 bị phơi bày.", "06:30 AM: Jackhammers shatter the concrete beneath the stairwell shrine. The 1997 cover-up is exposed.")
				_stamp.text = _tr("KHỞI TỐ VỤ ÁN\nHẦM LÔ C", "CASE REOPENED\nBLOCK C B1")
				page1_text = _tr(
					"[TRANG 1 — SÁNG 14/11/1998]\n06:05 AM: Nắng sớm rọi vào sảnh Lô C. Nhờ mở cửa nhận lời khai cư dân thật và gom đủ vật chứng trong đêm giỗ đầu 13/11, bạn đã ghép trọn vẹn sự thật về Biên Bản Dính Bùn năm 1997.\n\nTổ trưởng Ban Quản Lý vừa tới giao ca liền run tay nhét phong bì 150.000đ cùng tờ giấy cam kết bịt miệng vào túi áo bạn.",
					"[PAGE 1 — MORNING OF NOV 14, 1998]\n06:05 AM: Morning sun floods Block C lobby. By admitting real residents for their testimonies and gathering the hidden evidence, you pieced together the 1997 Basement B1 cover-up.\n\nThe Management Chief arrives with shaking hands, shoving a 150,000 VND hush-money envelope into your coat."
				)
				page2_text = _tr(
					"[TRANG 2 — QUYẾT ĐỊNH CỦA BẠN]\nBạn ném trả phong bì tiền bịt miệng ngay trên bàn trực và chạy thẳng ra Công An Phường nộp toàn bộ vật chứng cùng Tờ Biên Bản Khóa Hầm.\n\n• 06:32 AM: Đội khoan đục phá lớp xi măng dưới Miếu Thờ Ông Địa — trả lại tên tuổi cho Cô Thủy và các nạn nhân hầm B1. Ca trực đêm ám ảnh chính thức khép lại.",
					"[PAGE 2 — YOUR CHOICE]\nYou threw the hush-money envelope back on the desk and walked straight to Ward Police with every piece of evidence and the signed flood order.\n\n• 06:32 AM: Jackhammers broke the concrete beneath the stairwell shrine—giving Thuy and the B1 victims peace at last."
				)
			elif secret_stinger_active:
				_osd.text = _tr("06:00 SÁNG · 14/11/1998 — DƯ ÂM TẦN SỐ -13.4 MHz", "06:00 AM · NOV 14, 1998 — SYNCED AT -13.4 MHz")
				_org.text = _tr("PHIẾU THANH TOÁN CA ĐÊM — CHUNG CƯ HOÀNG HÔN LÔ C", "NIGHT SHIFT VOUCHER — TWILIGHT BLOCK C")
				_title.text = _tr("KẾT CỤC 1B: BÌNH MINH & DƯ ÂM TẦNG HẦM", "ENDING 1B: DAWN & NEGATIVE ECHO")
				_caption.text = _tr("\"Bánh mì Sài Gòn nóng giòn đây...\" — Chiếc CRT đã rút điện vẫn lóe sáng bóng lưng chính bạn dưới hầm nước.", "\"Hot Saigon baguette...\" — Behind you, the unplugged CRT still glows with your own silhouette underwater.")
				_stamp.text = _tr("ĐỒNG BỘ SÓNG ÂM\n[-13.4 MHz]", "NEGATIVE SYNC\n[-13.4 MHz]")
				page1_text = _tr(
					"[TRANG 1 — SÁNG 14/11/1998]\n06:00 AM: Bạn sống sót tới bình minh (Khiếu nại: %d%%), nhận đủ 150.000đ tiền mặt. Nhưng %d lần chạm vào dải tần âm [-13.4 MHz] đã để lại tiếng ù rè không dứt trong tai bạn.\n\nTrước khi rời phòng trực, bạn rút phích cắm chiếc TV CRT cũ... vậy mà màn kính đen vẫn lóe xanh le lói." % [int(roundf(float(stats.get("complain", 0.0)))), neg_hits],
					"[PAGE 1 — MORNING OF NOV 14, 1998]\n06:00 AM: You survived until dawn (Complaints: %d%%) and received 150,000 VND cash. Yet tuning into [-13.4 MHz] %d times left a cold static hum ringing inside your skull.\n\nYou unplugged the old CRT before leaving... yet its dead glass still flickered pale green." % [int(roundf(float(stats.get("complain", 0.0)))), neg_hits]
				)
				page2_text = _tr(
					"[TRANG 2 — QUYẾT ĐỊNH CỦA BẠN]\nBạn vội vã bỏ chạy về phòng trọ, tự nhủ sẽ không bao giờ quay lại Lô C nữa.\n\n• 03:33 AM đêm hôm sau: Chiếc radio cũ trong phòng trọ bạn tự bật, phát tiếng gõ ống nước đều đặn từ tầng hầm B1. Trên màn hình phản chiếu, bóng lưng của chính bạn vẫn đang ngồi trực ca đêm.",
					"[PAGE 2 — YOUR CHOICE]\nYou fled back to your rented room, swearing never to step near Block C again.\n\n• 03:33 AM the next night: Your bedroom radio turned itself on, broadcasting rhythmic pipe knocking from Basement B1. In the dark glass, your reflection never left the booth."
				)
			else:
				_osd.text = _tr("06:00 SÁNG · 14/11/1998 — KẾT THÚC CA TRỰC", "06:00 AM · NOV 14, 1998 — SHIFT COMPLETE")
				_org.text = _tr("PHIẾU CHI LƯƠNG CA ĐÊM — BAN QUẢN LÝ LÔ C", "CASH PAYROLL SLIP — BLOCK C MANAGEMENT")
				_title.text = _tr("KẾT CỤC 1A: BÌNH MINH CỦA NGƯỜI LAO ĐỘNG", "ENDING 1A: WORKING MAN'S DAWN")
				_caption.text = _tr("Nắng sớm Sài Gòn chiếu xiên qua khe cửa sắt. Tiếng chim sẻ và tiếng rao bánh mì vang lên đầu hẻm...", "Early Saigon sunlight cuts through the iron door. Sparrows chirp over a distant street vendor's call...")
				_stamp.text = _tr("ĐÃ THANH TOÁN\n150.000 VNĐ", "PAID IN CASH\n150,000 VND")
				page1_text = _tr(
					"[TRANG 1 — SÁNG 14/11/1998]\n06:00 AM: Cửa sắt phòng trực mở ra đón nắng sớm. Cư dân lục tục dắt xe đi làm như chưa từng có đêm kinh hoàng nào vừa trôi qua (Phản ánh cư dân: %d%%).\n\nÔng quản lý cười khẩy giao phong bì 150.000 VNĐ tiền mặt: \"Trụ qua nổi đêm 13/11 là cứng bóng vía hơn thằng Tuấn ca trước rồi đó chú em.\"" % int(roundf(float(stats.get("complain", 0.0)))),
					"[PAGE 1 — MORNING OF NOV 14, 1998]\n06:00 AM: The iron booth door swings open to golden sunlight. Residents wheel out their motorbikes as if last night's terror never happened (Complaints: %d%%).\n\nManagement hands over 150,000 VND cash: \"Surviving Nov 13 puts your nerves way ahead of Tuan, kid.\"" % int(roundf(float(stats.get("complain", 0.0))))
				)
				page2_text = _tr(
					"[TRANG 2 — QUYẾT ĐỊNH CỦA BẠN]\nBạn lặng lẽ cất phong bì tiền công vào túi, trả lại chùm chìa khóa phòng trực và chọn im lặng bước ra khỏi con hẻm Lô C.\n\n• Bạn giữ được mạng sống và tiền công — nhưng bí mật dưới nắp xi măng Miếu Cầu Thang vẫn ngủ yên, chờ người bảo vệ thời vụ tiếp theo vào ngày 13/11 năm sau.",
					"[PAGE 2 — YOUR CHOICE]\nYou pocketed your shift pay, returned the booth keys, and walked silently out of Block C's alley.\n\n• You kept your life and wages—yet whatever lies sealed beneath the stairwell concrete waits for next year's Nov 13 temp guard."
				)

		&"madman":
			_bg.color = Color(0.10, 0.03, 0.03, 0.20)
			_osd.text = _tr("BIÊN BẢN CHẤM DỨT HỢP ĐỒNG — ĐỦ MỨC KHIẾU NẠI", "TERMINATION NOTICE — TOO MANY COMPLAINTS")
			_org.text = _tr("BAN QUẢN LÝ CHUNG CƯ HOÀNG HÔN — PHÒNG NHÂN SỰ", "TWILIGHT APARTMENT — PERSONNEL OFFICE")
			_title.text = _tr("KẾT CỤC 2: BỊ SA THẢI NGAY TRONG ĐÊM", "ENDING 2: FIRED BEFORE DAWN")
			_caption.text = _tr("Cư dân đập cửa la ó ngoài hành lang. Tổ trưởng gọi điện quát tháo thu hồi chìa khóa...", "Angry residents pound the corridor rails. The supervisor barks over the line demanding your keys...")
			_stamp.text = _tr("SA THẢI\nKHÔNG LƯƠNG", "TERMINATED\nNO PAY")
			page1_text = _tr(
				"[TRANG 1 — NỬA ĐÊM TẠI SẢNH LÔ C]\nVì quá hoang mang trước các bóng ma, bạn đã khóa trái cửa bỏ mặc nhiều cư dân thật ngoài hành lang lạnh lẽo. Tiếng đập cửa và chửi bới đánh thức cả khu tập thể.\n\nTổ trưởng lập tức gọi điện xuống phòng trực lập biên bản sa thải khẩn cấp không trả lương.",
				"[PAGE 1 — MIDNIGHT AT BLOCK C]\nOverwhelmed by paranoia, you kept the iron door bolted against real residents waiting in the corridor. Angry shouting woke the whole building.\n\nManagement phoned the booth immediately to terminate your shift without pay."
			)
			page2_text = _tr(
				"[TRANG 2 — QUYẾT ĐỊNH CỦA BẠN]\nBạn chọn không cãi vã, đặt chùm chìa khóa lên bàn và đi thẳng ra cổng chính giữa đêm khuya.\n\n• Mất trắng 150.000đ tiền công và mang tiếng xấu — nhưng có lẽ bị đuổi việc trước 03:33 sáng lại là điều may mắn nhất đời bạn.",
				"[PAGE 2 — YOUR CHOICE]\nYou didn't argue—you dropped the booth keys on the desk and walked straight out into the night.\n\n• You lost your 150,000 VND wages—yet getting fired before 03:33 AM may have saved your life."
			)

		&"insane":
			_bg.color = Color(0.14, 0.03, 0.12, 0.24)
			_osd.text = _tr("05:42 SÁNG · 14/11/1998 — HOẢNG SỢ 100%", "05:42 AM · NOV 14, 1998 — FEAR 100%")
			_org.text = _tr("BỆNH VIỆN TÂM THẦN BIÊN HÒA — HỒ SƠ TIẾP NHẬN KHẨN", "BIEN HOA PSYCHIATRIC WARD — EMERGENCY ADMISSION")
			_title.text = _tr("KẾT CỤC 4: PHÁT ĐIÊN TRONG PHÒNG TRỰC", "ENDING 4: BROKEN MIND IN THE BOOTH")
			_caption.text = _tr("05:42 sáng: Cư dân thấy bạn co ro dưới gầm bàn trực, xé nát tờ quy tắc và lẩm bẩm '-13.4 MHz' không ngừng...", "05:42 AM: Residents found you curled under the desk shredding the rules sheet, muttering '-13.4 MHz'...")
			_stamp.text = _tr("NHẬP VIỆN\nMẤT NĂNG LỰC", "ADMITTED\nPSYCH WARD")
			page1_text = _tr(
				"[TRANG 1 — SÁNG 14/11/1998]\nLiên tiếp hứng chịu những cú hù dọa cận mặt và ảo giác tầng hầm, tâm trí bạn hoàn toàn đứt gãy khi thanh Hoảng Sợ chạm mức 100%%.\n\n05:42 AM: Xe cấp cứu hú còi trước hẻm Lô C. Bạn bị tìm thấy dưới gầm bàn trực, tay siết chặt mảnh kính đèn pin, mắt trợn trừng nhìn trân trân vào màn hình CRT tắt ngúm.",
				"[PAGE 1 — MORNING OF NOV 14, 1998]\nBattered by relentless encounters and basement hallucinations, your sanity snapped completely as Fear hit 100%%.\n\n05:42 AM: An ambulance siren echoed down Block C's alley. You were found curled under the guard desk clutching a broken flashlight, staring wide-eyed at the dead CRT."
			)
			page2_text = _tr(
				"[TRANG 2 — HẬU QUẢ & LỰA CHỌN]\nTại phòng cách âm Bệnh Viện Tâm Thần, bạn kiên quyết yêu cầu che kín mọi tấm gương và rút điện toàn bộ TV trong hành lang.\n\n• Các bác sĩ kết luận bạn bị sang chấn do trực đêm thiếu ngủ — nhưng đêm nào đúng 03:33 sáng, bạn vẫn nghe tiếng mõ gỗ gõ cốc cốc ngay dưới gầm giường bệnh.",
				"[PAGE 2 — AFTERMATH]\nInside the padded ward, you begged nurses to cover every mirror and unplug every television down the hall.\n\n• Doctors blamed sleep deprivation—yet every night at 03:33 AM, you still hear a wooden moktak knocking right beneath your hospital bed."
			)

		_:
			var eid: StringName = stats.get("entity", &"mimic")
			_bg.color = Color(0.02, 0.04, 0.06, 0.22)
			_osd.text = _tr("06:18 SÁNG · 14/11/1998 — TRÍCH XUẤT CAMERA HÀNH LANG", "06:18 AM · NOV 14, 1998 — HALLWAY CCTV ARCHIVE")
			_org.text = _tr("CÔNG AN PHƯỜNG — HỒ SƠ HIỆN TRƯỜNG", "WARD POLICE — CRIME SCENE REPORT")
			_title.text = _tr("KẾT CỤC 3: BẢO VỆ CA ĐÊM MẤT TÍCH", "ENDING 3: NIGHT GUARD MISSING")
			_caption.text = _tr("Băng VHS CAM-02 sáng hôm sau: Cửa sắt mở toang, cây đèn pin lăn dưới sàn gạch ẩm vẫn còn sáng đèn...", "CAM-02 VHS tape next morning: The iron door stands wide open; a lit flashlight rolls on the damp tiles...")
			_stamp.text = _tr("HỒ SƠ MẤT TÍCH\nCHƯA RÕ TUNG TÍCH", "MISSING PERSON\nUNSOLVED")
			page1_text = _tr(
				"[TRANG 1 — HIỆN TRƯỜNG 06:18 AM]\nSáng 14/11, cửa sắt phòng trực Lô C mở toang. Ly trà đá vẫn còn nửa ly, đèn pin lăn dưới sàn gạch ướt bùn đen nhưng người bảo vệ mới đã bốc hơi không dấu vết.\n\n",
				"[PAGE 1 — CRIME SCENE 06:18 AM]\nOn the morning of Nov 14, Block C's iron booth door stood wide open. Half a glass of iced tea sat untouched, a lit flashlight rolled across black-silt tiles—and the night guard had vanished.\n\n"
			) + _get_entity_report(eid)
			page2_text = _tr(
				"[TRANG 2 — HỒ SƠ KHÉP LẠI]\nBan Quản Lý nhanh chóng thanh lý hợp đồng thời vụ không dấu và dọn sạch vệt bùn ngoài hành lang trước khi Công An Phường tới.\n\n• Ba ngày sau, một tờ rơi tuyển bảo vệ ca đêm lương 150.000đ lại được dán mới ngay đầu hẻm Chung Cư Hoàng Hôn Lô C.",
				"[PAGE 2 — CASE COLD]\nManagement quietly burned the unstamped temp contract and mopped away the silt tracks before Ward Police arrived.\n\n• Three days later, a fresh 'Night Guard Wanted — 150,000 VND' flyer was taped to Block C's front gate."
			)

	var sd := get_node_or_null("/root/ShaderDirector")
	var fast: bool = immediate_card or DisplayServer.get_name() == "headless" or (sd != null and sd.fast_test_mode)
	if fast:
		_paper.visible = true
		_paper.modulate.a = 1.0
		set_page(1, true)
		stamp_slammed = true
		_stamp_pivot.visible = true
		_btn_retry.visible = true
		_btn_menu.visible = true
	else:
		_paper.visible = true
		_paper.modulate.a = 0.0
		_body.visible_characters = 0
		_typed_chars = 0
		_stamp_pivot.visible = false
		_btn_retry.visible = false
		_btn_menu.visible = false
		await get_tree().create_timer(1.1).timeout
		if not is_inside_tree() or _reveal_seq != seq:
			return
		var tw := create_tween()
		tw.tween_property(_paper, "modulate:a", 1.0, 0.45)
		set_page(1, false)


func _t(key: StringName) -> String:
	var loc := get_node_or_null("/root/Loc")
	return str(loc.t(key)) if loc != null else String(key)


func _refresh_report(ending_id: StringName, stats: Dictionary) -> void:
	var loc := get_node_or_null("/root/Loc")
	var names := PackedStringArray()
	var report: Dictionary = stats.get("door_report", {})
	var rejected: Array = report.get("wrongly_rejected", [])
	if not rejected.is_empty():
		for profile: NpcProfile in NpcCatalog.get_all_npcs():
			if rejected.has(profile.npc_id):
				names.append(profile.get_name_localized(loc != null and loc.is_en()))
	var cause: StringName = {
		&"dawn_6am": &"REPORT_DAWN", &"madman": &"REPORT_COMPLAINTS", &"insane": &"REPORT_FEAR",
	}.get(ending_id, &"REPORT_CAUGHT")
	if ending_id == &"caught":
		cause = {&"shrine_keeper": &"REPORT_DEFENSES", &"drowned": &"REPORT_FLOOD"}.get(stats.get("entity"), cause)
	report_text = "\n\n".join([
		_t(&"REPORT_TITLE"),
		_t(&"REPORT_DECISIONS") % [int(report.get("correct", 0)), int(report.get("incorrect", 0))],
		_t(&"REPORT_REJECTED") % (_t(&"REPORT_NONE") if names.is_empty() else ", ".join(names)),
		_t(&"REPORT_UNATTENDED") % [int(stats.get("missed_residents", 0)), int(stats.get("booth_intrusions", 0))],
		_t(&"REPORT_CAUSE") % _t(cause),
	])
	_unlock_banner.visible = bool(stats.get("new_ending", false))
	_unlock_banner.text = _t(&"REPORT_NEW_ENDING") % int(stats.get("ending_count", 0))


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
