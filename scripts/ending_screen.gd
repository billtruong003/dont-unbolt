class_name EndingScreen
extends Control

const ENTITY_TIPS := {
	&"mimic": "Bị Kẻ Giả Dạng (Mimic) lừa mở cửa! Luôn đối chiếu Camera và Sổ Tay Quy Tắc Đêm.",
	&"shrine_keeper": "Cả 2 Điểm Phòng Thủ (Tủ Điện & Bát Hương) tắt quá 25 giây!",
	&"drowned": "Để Bóng Đen (The Drowned) áp sát! Hãy nhìn Gương Cầu Lồi và chiếu đèn pin [F] 1 giây.",
	&"glitch": "Dừng quá 1.5 giây trong vùng Tọa Độ Âm! Lướt nhanh qua vùng rít đỏ.",
}

@onready var _bg: ColorRect = %Bg
@onready var _title: Label = %TitleLabel
@onready var _body: Label = %BodyLabel


func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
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
		eb.shift_ended.connect(show_ending)


func show_ending(ending_id: StringName, stats: Dictionary) -> void:
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	match ending_id:
		&"dawn_6am":
			_bg.color = Color(0.18, 0.14, 0.08, 0.92)
			_title.text = "ENDING 1: BÌNH MINH CỦA NGƯỜI LAO ĐỘNG (6:00 AM)"
			var txt := "Nắng sớm tràn qua cửa sắt.\n\"Bánh mì Sài Gòn đặc ruột bơ sữa đây...\"\nÔng Trưởng Ban: Ca đêm nay em trực tốt lắm! Lương ca đêm: 150.000 VNĐ."
			if int(stats.get("neg_coord_hits", 0)) >= 2:
				txt += "\n\n(Bí mật: Trên băng Radar vẫn còn tiếng thì thầm từ Tọa Độ Âm...)"
			_body.text = txt
		&"madman":
			_bg.color = Color(0.10, 0.04, 0.04, 0.94)
			_title.text = "ENDING 2: KẺ ĐIÊN (KHIẾU NẠI 100%)"
			_body.text = "QUYẾT ĐỊNH SA THẢI\nBạn đã bỏ mặc quá nhiều cư dân ngoài cửa.\nTiếng xì xầm vang vọng khắp phòng bảo vệ..."
		_:
			_bg.color = Color(0.16, 0.02, 0.02, 0.95)
			var eid: StringName = stats.get("entity", &"mimic")
			_title.text = "ENDING 3: BỊ BẮT (%s)" % str(eid).to_upper()
			_body.text = str(ENTITY_TIPS.get(eid, "Ca trực đã kết thúc trong bóng tối."))
