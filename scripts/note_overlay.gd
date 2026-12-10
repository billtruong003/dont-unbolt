class_name NoteOverlay
extends Control

var current_doc_kind: StringName = &"rules"

@onready var _title_lbl: Label = get_node_or_null("Paper/Margin/VBox/Title")
@onready var _rules_box: VBoxContainer = %RulesBox
@onready var _close_btn: Button = %CloseBtn

var _cached_rules: Array[NightRule] = []


func _ready() -> void:
	visible = false
	_close_btn.pressed.connect(close_doc)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT:
		close_doc()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		var kc := (event as InputEventKey).physical_keycode
		if kc == KEY_ESCAPE or kc == KEY_E:
			close_doc()
			get_viewport().set_input_as_handled()


func set_rules(rules: Array[NightRule]) -> void:
	_cached_rules = rules.duplicate()
	if current_doc_kind == &"rules":
		_rebuild_rules_view()


func _rebuild_rules_view() -> void:
	if _title_lbl != null:
		_title_lbl.text = "GHI CHÚ CA TRỰC ĐÊM — CHUNG CƯ HOÀNG HÔN"
	for c in _rules_box.get_children():
		c.queue_free()
	for idx in range(_cached_rules.size()):
		var r := _cached_rules[idx]
		var lbl := Label.new()
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_font_size_override("font_size", 16)
		lbl.text = "%d. %s" % [idx + 1, r.text]
		if r.is_sleeper_curse:
			lbl.add_theme_color_override("font_color", Color(0.58, 0.06, 0.06))
		else:
			lbl.add_theme_color_override("font_color", Color(0.11, 0.15, 0.22))
		_rules_box.add_child(lbl)


func open_rules_note() -> void:
	current_doc_kind = &"rules"
	_rebuild_rules_view()
	_set_open(true)
	var eb := get_node_or_null("/root/EventBus")
	if eb != null and not _cached_rules.is_empty():
		var summary_parts: PackedStringArray = []
		for i in range(_cached_rules.size()):
			summary_parts.append("(%d) %s" % [i + 1, _cached_rules[i].text])
		var line := "Để đọc kỹ tờ giấy ca trước ghim lại: " + "  ".join(summary_parts)
		eb.voice_requested.emit("Bảo Vệ", line, VisualVoiceBox.P0_CRITICAL, &"blip_guard", 5.5)


func open_discipline_sheet(complain_val: float) -> void:
	current_doc_kind = &"logbook"
	var strikes := clampi(int(roundf(complain_val / 34.0)), 0, 3)
	if _title_lbl != null:
		_title_lbl.text = "SỔ BIÊN BẢN TRỰC ĐÊM & PHẢN ÁNH CƯ DÂN"
	for c in _rules_box.get_children():
		c.queue_free()

	var row := Label.new()
	row.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_theme_font_size_override("font_size", 20)
	var marks: PackedStringArray = []
	for i in range(3):
		marks.append("[ ✕ LỖI %d ]" % (i + 1) if i < strikes else "[   TRỐNG   ]")
	row.text = "   ".join(marks)
	row.add_theme_color_override("font_color", Color(0.68, 0.08, 0.08) if strikes > 0 else Color(0.16, 0.24, 0.18))
	_rules_box.add_child(row)

	var desc := Label.new()
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_size_override("font_size", 15)
	desc.add_theme_color_override("font_color", Color(0.14, 0.16, 0.22))
	desc.text = "Quy định Ban Quản Lý Lô C: Nhân viên bảo vệ bỏ mặc hoặc từ chối mở cửa cho cư dân thật quá 2 lần (đủ 3 dấu cảnh cáo đỏ) sẽ bị lập biên bản sa thải ngay lập tức."
	_rules_box.add_child(desc)
	_set_open(true)

	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		var msg := "Sổ trực đang sạch chưa bị ai mắng vốn." if strikes == 0 else ("Đã bị ghi %d/3 dấu đỏ phản ánh rồi... Đuổi nhầm cư dân thật nữa là mất việc!" % strikes)
		eb.voice_requested.emit("Bảo Vệ", msg, VisualVoiceBox.P0_CRITICAL, &"blip_guard", 4.0)


func toggle_note() -> void:
	if visible:
		close_doc()
	else:
		open_rules_note()


func close_doc() -> void:
	if not visible:
		return
	_set_open(false)


func _set_open(open_state: bool) -> void:
	visible = open_state
	var audio := get_node_or_null("/root/AudioSynth")
	if audio != null and audio.clips.has(&"paper_rustle"):
		audio.play_sfx(&"paper_rustle", -5.0)
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.document_inspect_changed.emit(visible, current_doc_kind)
