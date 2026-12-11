class_name EvidenceArchiveOverlay
extends Control

var _paper: Control = null
var _header_lbl: Label = null
var _list_box: VBoxContainer = null
var _detail_title: Label = null
var _detail_body: Label = null
var _close_btn: Button = null
var _selected_id: StringName = &"EV_01"
var _boil_tick: float = 0.0
var _boil_frame: int = 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	visible = false


func _tr(vi_s: String, en_s: String) -> String:
	var loc := get_node_or_null("/root/Loc")
	return str(loc.tr_pair(vi_s, en_s)) if loc != null else vi_s


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.015, 0.018, 0.022, 0.80)
	add_child(dim)

	_paper = Control.new()
	_paper.name = "ArchiveBinder"
	_paper.set_anchors_preset(Control.PRESET_CENTER)
	_paper.offset_left = -450.0
	_paper.offset_right = 450.0
	_paper.offset_top = -275.0
	_paper.offset_bottom = 275.0
	_paper.draw.connect(_draw_binder_paper)
	add_child(_paper)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.offset_left = 44.0
	vbox.offset_right = -28.0
	vbox.offset_top = 20.0
	vbox.offset_bottom = -24.0
	vbox.add_theme_constant_override("separation", 10)
	_paper.add_child(vbox)

	_header_lbl = Label.new()
	_header_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var f := SketchUi.get_retro_font()
	if f != null:
		_header_lbl.add_theme_font_override("font", f)
	_header_lbl.add_theme_font_size_override("font_size", 17)
	_header_lbl.add_theme_color_override("font_color", Color(0.68, 0.08, 0.08))
	vbox.add_child(_header_lbl)

	var split := HBoxContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 22)
	vbox.add_child(split)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(360.0, 380.0)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_child(scroll)

	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 6)
	scroll.add_child(_list_box)

	var right_col := VBoxContainer.new()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_col.add_theme_constant_override("separation", 12)
	split.add_child(right_col)

	_detail_title = Label.new()
	_detail_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if f != null:
		_detail_title.add_theme_font_override("font", f)
	_detail_title.add_theme_font_size_override("font_size", 15)
	_detail_title.add_theme_color_override("font_color", Color(0.10, 0.11, 0.16))
	right_col.add_child(_detail_title)

	_detail_body = Label.new()
	_detail_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if f != null:
		_detail_body.add_theme_font_override("font", f)
	_detail_body.add_theme_font_size_override("font_size", 13)
	_detail_body.add_theme_color_override("font_color", Color(0.15, 0.16, 0.22))
	right_col.add_child(_detail_body)

	_close_btn = Button.new()
	_close_btn.flat = true
	var empty := StyleBoxEmpty.new()
	for st: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		_close_btn.add_theme_stylebox_override(st, empty)
	if f != null:
		_close_btn.add_theme_font_override("font", f)
	_close_btn.add_theme_font_size_override("font_size", 14)
	_close_btn.add_theme_color_override("font_color", Color(0.66, 0.08, 0.08))
	_close_btn.add_theme_color_override("font_hover_color", Color(0.92, 0.12, 0.10))
	_close_btn.pressed.connect(close_archive)
	vbox.add_child(_close_btn)


func open_archive() -> void:
	visible = true
	_rebuild_list()
	_select_item(_selected_id)
	var audio := get_node_or_null("/root/AudioSynth")
	if audio != null:
		audio.play_sfx_varied(&"paper_rustle", -3.0, 0.92, 1.08)


func close_archive() -> void:
	visible = false


func _rebuild_list() -> void:
	var gs := get_node_or_null("/root/GameState")
	var owned: Array = gs.collected_evidence if (gs != null and "collected_evidence" in gs) else []
	_header_lbl.text = _tr(
		"HỒ SƠ VẬT CHỨNG VỤ ÁN LÔ C  [ %d / %d ]" % [owned.size(), EvidenceCatalog.TOTAL_COUNT],
		"BLOCK C EVIDENCE ARCHIVE  [ %d / %d ]" % [owned.size(), EvidenceCatalog.TOTAL_COUNT]
	)
	_close_btn.text = _tr("[ESC / Chuột Phải] Đóng Hồ Sơ Sưu Tập", "[ESC / R-Click] Close Evidence Binder")

	for ch in _list_box.get_children():
		ch.queue_free()

	var f := SketchUi.get_retro_font()
	var empty := StyleBoxEmpty.new()
	var loc := get_node_or_null("/root/Loc")
	var is_en := bool(loc.is_en()) if (loc != null and loc.has_method("is_en")) else false

	for idx in range(EvidenceCatalog.ITEMS.size()):
		var it: Dictionary = EvidenceCatalog.ITEMS[idx]
		var eid: StringName = it["id"] as StringName
		var has_it := owned.has(eid)
		var btn := Button.new()
		btn.flat = true
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		for st: String in ["normal", "hover", "pressed", "focus", "disabled"]:
			btn.add_theme_stylebox_override(st, empty)
		if f != null:
			btn.add_theme_font_override("font", f)
		btn.add_theme_font_size_override("font_size", 12)
		btn.text = ("%02d. %s" % [idx + 1, str(it["title_en"] if is_en else it["title_vi"])]) if has_it else ("%02d. [ ??? — %s ]" % [idx + 1, _tr("CHƯA THU THẬP", "UNCOLLECTED")])
		btn.add_theme_color_override("font_color", Color(0.10, 0.14, 0.22) if has_it else Color(0.45, 0.42, 0.38))
		btn.add_theme_color_override("font_hover_color", Color(0.74, 0.08, 0.08))
		btn.pressed.connect(func() -> void: _select_item(eid))
		_list_box.add_child(btn)


func _select_item(ev_id: StringName) -> void:
	_selected_id = ev_id
	var it := EvidenceCatalog.get_item(ev_id)
	if it.is_empty():
		return
	var gs := get_node_or_null("/root/GameState")
	var owned: Array = gs.collected_evidence if (gs != null and "collected_evidence" in gs) else []
	var loc := get_node_or_null("/root/Loc")
	var is_en := bool(loc.is_en()) if (loc != null and loc.has_method("is_en")) else false
	if owned.has(ev_id):
		_detail_title.text = "[%s] %s" % [String(ev_id), str(it["title_en"] if is_en else it["title_vi"])]
		_detail_body.text = str(it["story_en"] if is_en else it["story_vi"])
	else:
		_detail_title.text = "[%s] ??? — %s" % [String(ev_id), _tr("CHƯA TÌM THẤY Ở LÔ C", "NOT YET FOUND IN BLOCK C")]
		_detail_body.text = str(it["hint_en"] if is_en else it["hint_vi"]) + "\n\n" + _tr(
			"• Mỗi ca trực xuất hiện ngẫu nhiên 5 vật chứng mới ngoài hành lang/sảnh/nhà xe/cầu thang.\n• Quét Đèn Pin [F] vào các góc tối để thấy ánh phản quang vàng nhặt lên!",
			"• Each shift randomly spawns 5 evidence items across dark corners of the hallway, lobby, garage, and stairs.\n• Sweep your Flashlight [F] to spot their subtle gold PS1 glint!"
		)


func _process(delta: float) -> void:
	if not visible:
		return
	_boil_tick += delta
	if _boil_tick >= 0.166:
		_boil_tick = 0.0
		_boil_frame = (_boil_frame + 1) % 24
		if _paper != null:
			_paper.queue_redraw()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT:
		close_archive()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo and (event as InputEventKey).physical_keycode == KEY_ESCAPE:
		close_archive()
		get_viewport().set_input_as_handled()


func _draw_binder_paper() -> void:
	var w := _paper.size.x
	var h := _paper.size.y
	_paper.draw_rect(Rect2(10, 12, w, h), Color(0, 0, 0, 0.65), true)
	_paper.draw_rect(Rect2(0, 0, w, h), Color(0.86, 0.80, 0.68, 0.98), true)
	for ly in range(54, int(h) - 24, 24):
		_paper.draw_line(Vector2(14, ly), Vector2(w - 14, ly), Color(0.30, 0.42, 0.56, 0.16), 1.0)
	_paper.draw_line(Vector2(34, 8), Vector2(34, h - 8), Color(0.74, 0.20, 0.18, 0.36), 1.5)
	_paper.draw_line(Vector2(418, 56), Vector2(418, h - 46), Color(0.38, 0.28, 0.20, 0.32), 1.5)
	SketchUi.draw_title_double_rule(_paper, Rect2(140, 22, w - 280, 26), _boil_frame, Color(0.72, 0.10, 0.10, 0.72))
