class_name EndingScreen
extends Control

const ENTITY_TIPS := {
	&"mimic": "Hiện trường: Chốt cửa sắt bị mở từ bên trong lúc nửa đêm.\nKinh nghiệm: Luôn đối chiếu hình ảnh trên 4 kênh Camera, bóng đổ trên CH-2 và Sổ Tay Quy Tắc Đêm trước khi mở chốt.",
	&"shrine_keeper": "Hiện trường: Cầu dao tổng Nhà Xe và Bát Hương cầu thang đều tắt ngúm quá 25 giây.\nKinh nghiệm: Theo dõi đèn cảnh báo trên bàn trực và ra ngoài khắc phục ngay khi 1 trong 2 điểm vừa sập.",
	&"drowned": "Hiện trường: Vết nước ướt sũng kéo dài từ sảnh chờ tới sát ngưỡng cửa sắt.\nKinh nghiệm: Luôn liếc Gương Cầu Lồi và xoay người bấm [F] rọi đèn pin 1 giây để đốt tan Bóng Đen.",
	&"glitch": "Hiện trường: Màn hình CRT cháy khét ở dải tần âm.\nKinh nghiệm: Vặn lướt nhanh qua vùng rít đỏ Tọa Độ Âm dưới 1.5 giây.",
}

var last_ending_id: StringName = &""
var secret_stinger_active: bool = false

@onready var _bg: ColorRect = %Bg
@onready var _osd: Label = %OsdHeader
@onready var _caption: Label = %SceneCaption
@onready var _card: PanelContainer = %DossierCard
@onready var _stamp: Label = %StampLabel
@onready var _title: Label = %TitleLabel
@onready var _body: Label = %BodyLabel

var _reveal_seq: int = 0


func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	_apply_card_style(Color(0.07, 0.07, 0.09, 0.90), Color(0.85, 0.70, 0.35, 0.75))
	%BtnRetry.pressed.connect(func() -> void:
		get_tree().paused = false
		var gs := get_node_or_null("/root/GameState")
		if gs != null:
			gs.start_shift(gs.shift_mode)
		get_tree().reload_current_scene()
	)
	%BtnMenu.pressed.connect(func() -> void:
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.shift_started.connect(func(_m: StringName, _s: int) -> void:
			_reveal_seq += 1
			visible = false
			secret_stinger_active = false
		)
		eb.shift_ended.connect(func(eid: StringName, stats: Dictionary) -> void:
			show_ending(eid, stats, false)
		)


func _process(_delta: float) -> void:
	if visible and DisplayServer.get_name() != "headless" and Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _apply_card_style(bg_col: Color, border_col: Color) -> void:
	if _card == null:
		return
	var st := StyleBoxFlat.new()
	st.bg_color = bg_col
	st.border_width_left = 3
	st.border_width_top = 1
	st.border_width_right = 1
	st.border_width_bottom = 1
	st.border_color = border_col
	st.corner_radius_top_left = 3
	st.corner_radius_top_right = 3
	st.corner_radius_bottom_left = 3
	st.corner_radius_bottom_right = 3
	_card.add_theme_stylebox_override("panel", st)


func show_ending(ending_id: StringName, stats: Dictionary, immediate_card: bool = true) -> void:
	_reveal_seq += 1
	var seq := _reveal_seq
	last_ending_id = ending_id
	var neg_hits := int(stats.get("neg_coord_hits", 0))
	secret_stinger_active = (ending_id == &"dawn_6am" and neg_hits >= 2)
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if has_node("%BtnRetry"):
		(%BtnRetry as Button).grab_focus()

	match ending_id:
		&"dawn_6am":
			_bg.color = Color(0.18, 0.12, 0.04, 0.14)
			_apply_card_style(Color(0.08, 0.07, 0.05, 0.88), Color(0.95, 0.74, 0.32, 0.85))
			_stamp.text = "PHIẾU THANH TOÁN CA ĐÊM — CHUNG CƯ HOÀNG HÔN (LÔ C)"
			_stamp.add_theme_color_override("font_color", Color(0.96, 0.78, 0.36))
			if secret_stinger_active:
				_osd.text = "● 06:00 AM — BÌNH MINH  |  [CẢNH BÁO: DƯ ÂM TỌA ĐỘ ÂM ĐÃ ĐỒNG BỘ]"
				_title.text = "ENDING 1B: BÌNH MINH & DƯ ÂM TỌA ĐỘ ÂM"
				_caption.text = "\"Bánh mì Sài Gòn đặc ruột nóng giòn đây...\" — Màn hình CRT tắt điện chợt lóe sáng âm bản sau lưng bạn."
			else:
				_osd.text = "● 06:00 AM — CA TRỰC ĐÊM HOÀN TẤT"
				_title.text = "ENDING 1: BÌNH MINH CỦA NGƯỜI LAO ĐỘNG"
				_caption.text = "Nắng sớm Sài Gòn chiếu xiên qua khe cửa sắt. Tiếng chim sẻ và tiếng rao bánh mì vang lên đầu hẻm..."
			var txt := "• Mức thù lao ca đêm: 150.000 VNĐ (Đã duyệt tiền mặt)\n• Khiếu nại cư dân: %d%% / 100%%\n• Ghi nhận Tổ Trưởng Tuấn: \"Đêm đầu trụ vững tới sáng vậy là cứng tay lắm chú em!\"" % int(roundf(float(stats.get("complain", 0.0))))
			if secret_stinger_active:
				txt += "\n\n[ĐÓNG DẤU MẬT — TỌA ĐỘ ÂM (%d LẦN)]\nChiếc CRT đã rút phích cắm vẫn tự bật sáng khung hình âm bản ghi lại bóng lưng của chính bạn." % neg_hits
			_body.text = txt

		&"madman":
			_bg.color = Color(0.12, 0.03, 0.03, 0.20)
			_apply_card_style(Color(0.09, 0.04, 0.04, 0.90), Color(0.92, 0.28, 0.24, 0.85))
			_osd.text = "● BIÊN BẢN KỶ LUẬT KHẨN — ĐỦ 3/3 DẤU ĐỎ PHẢN ÁNH"
			_stamp.text = "BAN QUẢN LÝ CHUNG CƯ HOÀNG HÔN — QUYẾT ĐỊNH NHÂN SỰ"
			_stamp.add_theme_color_override("font_color", Color(0.95, 0.38, 0.34))
			_title.text = "ENDING 2: QUYẾT ĐỊNH SA THẢI (3/3 KHIẾU NẠI)"
			_caption.text = "Cư dân đập cửa la ó ngoài hành lang. Điện thoại bàn reo dồn dập giọng Tổ Trưởng quát tháo..."
			_body.text = "QUYẾT ĐỊNH CHẤM DỨT HỢP ĐỒNG THỬ VIỆC\n• Lý do: Từ chối hoặc bỏ mặc cư dân thật ngoài cửa quá 3 lần trong ca trực.\n• Chỉ đạo: \"Khóa sổ bàn giao chìa khóa ngay lập tức, sáng mai cậu khỏi cần tới nhận ca nữa!\""

		_:
			var eid: StringName = stats.get("entity", &"mimic")
			_bg.color = Color(0.03, 0.05, 0.07, 0.22)
			_apply_card_style(Color(0.05, 0.06, 0.08, 0.88), Color(0.86, 0.22, 0.20, 0.85))
			_osd.text = "● REC  CAM-02 HÀNH LANG TRỆT  |  06:18:04 AM (SÁNG HÔM SAU)"
			_stamp.text = "CÔNG AN PHƯỜNG — BIÊN BẢN GHI NHẬN HIỆN TRƯỜNG"
			_stamp.add_theme_color_override("font_color", Color(0.95, 0.34, 0.32))
			_title.text = "ENDING 3: BẢO VỆ CA ĐÊM MẤT TÍCH (%s)" % str(eid).to_upper()
			_caption.text = "Băng ghi hình CAM-02 sáng hôm sau: Cửa sắt phòng trực mở toang, cây đèn pin rơi dưới sàn vẫn còn sáng đèn..."
			_body.text = "HỒ SƠ VỤ VIỆC: NHÂN VIÊN TRỰC ĐÊM BIẾN MẤT\n• Thời điểm trích xuất băng: 06:18 sáng hôm sau.\n• %s" % str(ENTITY_TIPS.get(eid, "Không tìm thấy nhân viên bảo vệ trong phòng trực."))

	var sd := get_node_or_null("/root/ShaderDirector")
	var fast: bool = immediate_card or DisplayServer.get_name() == "headless" or (sd != null and sd.fast_test_mode)
	if fast:
		_card.visible = true
		_card.modulate.a = 1.0
	else:
		_card.visible = true
		_card.modulate.a = 0.0
		await get_tree().create_timer(2.4).timeout
		if not is_inside_tree() or _reveal_seq != seq:
			return
		var tw := create_tween()
		tw.tween_property(_card, "modulate:a", 1.0, 0.85)
