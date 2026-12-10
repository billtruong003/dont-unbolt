class_name EndingScreen
extends Control

const ENTITY_TIPS := {
	&"mimic": "Bi The Mimic lua mo cua! Luon doi chieu Camera va Giay Note Quy Tac.",
	&"shrine_keeper": "Ca 2 Diem Phong Thu (Tu Dien & Bat Huong) tat qua 25 giay!",
	&"drowned": "De The Drowned ap sat! Hay nhin Guong Cau Loi va chieu den pin [F] 1 giay.",
	&"glitch": "Dung qua 1.5 giay trong vung Toa Do Am! Luot nhanh qua vung rit do.",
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
			_title.text = "ENDING 1: BINH MINH CUA NGUOI LAO DONG (6:00 AM)"
			var txt := "Nang som tran qua cua sat.\n\"Banh mi Sai Gon dac ruot bo sua day...\"\nOng Truong Ban: Ca dem nay em truc tot lam! Luong ca dem: 150.000 VND."
			if int(stats.get("neg_coord_hits", 0)) >= 2:
				txt += "\n\n(Bi mat: Tren bang Radar van con tieng thi tham tu Toa Do Am...)"
			_body.text = txt
		&"madman":
			_bg.color = Color(0.10, 0.04, 0.04, 0.94)
			_title.text = "ENDING 2: KE DIEN (COMPLAIN 100%)"
			_body.text = "QUYET DINH SA THAI\nBan da bo mac qua nhieu cu dan ngoai cua.\nTieng xi xam vang vong khap phong bao ve..."
		_:
			_bg.color = Color(0.16, 0.02, 0.02, 0.95)
			var eid: StringName = stats.get("entity", &"mimic")
			_title.text = "ENDING 3: BI BAT (%s)" % str(eid).to_upper()
			_body.text = str(ENTITY_TIPS.get(eid, "Ca truc da ket thuc trong bong toi."))
