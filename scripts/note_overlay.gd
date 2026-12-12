class_name NoteOverlay
extends Control

const FLIP_ACTION: StringName = &"notebook_flip"

var current_doc_kind: StringName = &"rules"

@onready var _paper: Control = %Paper
@onready var _title_lbl: Label = %Title
@onready var _rules_box: VBoxContainer = %RulesBox
@onready var _flip_btn: Button = %FlipBtn
@onready var _close_btn: Button = %CloseBtn

var _cached_rules: Array[NightRule] = []
var _last_complain: float = 0.0
var _boil_tick: float = 0.0
var _boil_frame: int = 0
var _scroll: ScrollContainer
var _standalone_manual: bool = false
var _manual_rows: Dictionary[StringName, Label] = {}


func _ready() -> void:
	visible = false
	var f := SketchUi.get_retro_font()
	if f != null and _title_lbl != null:
		_title_lbl.add_theme_font_override("font", f)
	for b: Button in [_flip_btn, _close_btn]:
		if b != null:
			var empty := StyleBoxEmpty.new()
			for st: String in ["normal", "hover", "pressed", "focus", "disabled"]:
				b.add_theme_stylebox_override(st, empty)
			if f != null:
				b.add_theme_font_override("font", f)
			b.add_theme_font_size_override("font_size", 13)
			b.flat = true
	if _paper != null:
		_paper.draw.connect(_draw_torn_notebook_page)
	var pages: Node = _rules_box.get_parent()
	var page_index: int = _rules_box.get_index()
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pages.add_child(_scroll)
	pages.move_child(_scroll, page_index)
	_rules_box.reparent(_scroll)
	_rules_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_close_btn.pressed.connect(close_doc)
	_flip_btn.pressed.connect(_flip_page)
	if not InputMap.has_action(FLIP_ACTION):
		InputMap.add_action(FLIP_ACTION)
		var key := InputEventKey.new()
		key.physical_keycode = KEY_Q
		InputMap.action_add_event(FLIP_ACTION, key)
		var pad := InputEventJoypadButton.new()
		pad.device = -1
		pad.button_index = JOY_BUTTON_RIGHT_SHOULDER
		InputMap.action_add_event(FLIP_ACTION, pad)
	var devices := get_node_or_null("/root/InputDeviceManager")
	if devices != null:
		devices.device_changed.connect(func(_using_gamepad: bool) -> void: _refresh_input_labels())


func _tr(vi_s: String, en_s: String) -> String:
	var loc := get_node_or_null("/root/Loc")
	return str(loc.tr_pair(vi_s, en_s)) if loc != null else vi_s


func _process(delta: float) -> void:
	if not visible:
		return
	_boil_tick += delta
	if _boil_tick >= 0.166:
		_boil_tick = 0.0
		_boil_frame = (_boil_frame + 1) % 16
		if _paper != null:
			_paper.queue_redraw()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	var close_interact: bool = (event is InputEventKey or event is InputEventJoypadButton) and event.is_action_pressed(&"interact", false, true)
	if PlayerController.is_back_input(event) or close_interact or (current_doc_kind == &"manual" and event.is_action_pressed(&"manual_open")):
		close_doc()
		get_viewport().set_input_as_handled()
	elif _flip_btn.visible and event.is_action_pressed(FLIP_ACTION):
		_flip_page()
		get_viewport().set_input_as_handled()


func _flip_page() -> void:
	var gs := get_node_or_null("/root/GameState")
	_last_complain = float(gs.complain) if gs != null else _last_complain
	if current_doc_kind in [&"rules", &"evidence"]:
		open_discipline_sheet(_last_complain)
	elif current_doc_kind == &"logbook":
		open_manual_page()
	else:
		open_rules_note()


func set_rules(rules: Array[NightRule]) -> void:
	_cached_rules = rules.duplicate()
	if current_doc_kind == &"rules":
		_rebuild_rules_view()


func _clear_box() -> void:
	_manual_rows.clear()
	for c in _rules_box.get_children():
		_rules_box.remove_child(c)
		c.queue_free()
	_scroll.scroll_vertical = 0


func _make_ink_label(txt: String, sz: int, col: Color) -> Label:
	var lbl := Label.new()
	var f := SketchUi.get_retro_font()
	if f != null:
		lbl.add_theme_font_override("font", f)
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_size_override("font_size", sz)
	lbl.add_theme_color_override("font_color", col)
	lbl.text = txt
	return lbl


func _refresh_input_labels() -> void:
	var devices := get_node_or_null("/root/InputDeviceManager")
	var pad: bool = devices != null and devices.is_gamepad
	_flip_btn.visible = not (current_doc_kind == &"manual" and _standalone_manual)
	var flip_label: String
	var close_label: String
	match current_doc_kind:
		&"logbook":
			flip_label = _tr("Mở cẩm nang", "Open shift manual")
			close_label = _tr("Đóng sổ trực", "Close logbook")
		&"manual":
			flip_label = _tr("Xem lại tờ nội quy", "Back to night rules")
			close_label = _tr("Đóng cẩm nang", "Close manual")
		&"evidence":
			flip_label = _tr("Xem nhật ký hầm B1", "View Basement B1 diary")
			close_label = _tr("Cất vào hồ sơ", "File into archive")
		_:
			flip_label = _tr("Mở sổ trực", "Open logbook")
			close_label = _tr("Hạ giấy xuống", "Put note down")
	var close_actions := "[{ui_cancel} / {interact}] " if pad else _tr("[{interact} / Chuột phải] ", "[{interact} / R-click] ")
	if current_doc_kind == &"manual":
		if _standalone_manual:
			close_actions = "[{ui_cancel}] " if pad else _tr("[{ui_cancel} / Chuột phải] ", "[{ui_cancel} / R-click] ")
		else:
			close_actions = "[{manual_open} / {ui_cancel}] " if pad else _tr("[{manual_open} / {interact} / Chuột phải] ", "[{manual_open} / {interact} / R-click] ")
	_flip_btn.text = KeycapPromptUi.resolve_bindings("[{notebook_flip}] " + flip_label, self)
	_close_btn.text = KeycapPromptUi.resolve_bindings(close_actions + close_label, self)

	var loc := get_node_or_null("/root/Loc")
	var gs := get_node_or_null("/root/GameState")
	var difficulty: StringName = gs.difficulty if gs != null else &"normal"
	var read_pct := int(roundf(float(ShiftConfig.NOTE_READING_TIME_SCALE.get(difficulty, 0.20)) * 100.0))
	for key: StringName in _manual_rows:
		var text: String = str(loc.t(key)) if loc != null else String(key)
		if key == &"MANUAL_READING":
			text = text % read_pct
		_manual_rows[key].text = KeycapPromptUi.resolve_bindings(text, self)


func _rebuild_rules_view() -> void:
	if _title_lbl != null:
		_title_lbl.text = _tr("GHI CHÚ CA TRỰC ĐÊM — LÔ C (13/11/1998)", "NIGHT WATCH RULES — BLOCK C (NOV 13, 1998)")
	_clear_box()
	_refresh_input_labels()
	var loc := get_node_or_null("/root/Loc")
	for idx in range(_cached_rules.size()):
		var r := _cached_rules[idx]
		var r_txt: String = str(loc.t(r.rule_id)) if (loc != null and LocStoryData.STRINGS.has(r.rule_id)) else r.text
		var col := Color(0.66, 0.06, 0.06) if r.is_sleeper_curse else Color(0.11, 0.14, 0.21)
		_rules_box.add_child(_make_ink_label("%d) %s" % [idx + 1, r_txt], 14, col))


func open_rules_note() -> void:
	current_doc_kind = &"rules"
	_rebuild_rules_view()
	_set_open(true)
	var eb := get_node_or_null("/root/EventBus")
	var loc := get_node_or_null("/root/Loc")
	if eb != null and not _cached_rules.is_empty():
		var parts: PackedStringArray = []
		for i in range(_cached_rules.size()):
			var r := _cached_rules[i]
			var r_txt: String = str(loc.t(r.rule_id)) if (loc != null and LocStoryData.STRINGS.has(r.rule_id)) else r.text
			parts.append("(%d) %s" % [i + 1, r_txt])
		var prefix := _tr("Để đọc kỹ tờ giấy ca trước ghim lại: ", "Let's read the pinned shift rules carefully: ")
		eb.voice_requested.emit(_tr("Bảo Vệ", "Guard"), prefix + "  ".join(parts), VisualVoiceBox.P0_CRITICAL, &"blip_guard", 5.5)


func open_discipline_sheet(complain_val: float) -> void:
	current_doc_kind = &"logbook"
	_last_complain = complain_val
	var gs := get_node_or_null("/root/GameState")
	var step_amt: float = float(gs.get_diff_param("complain_strike", 34.0)) if (gs != null and gs.has_method("get_diff_param")) else 34.0
	var max_strikes := ShiftConfig.strikes_to_fire(step_amt)
	var strikes := clampi(int(floorf(complain_val / maxf(step_amt, 1.0))), 0, max_strikes)
	var loc_n := get_node_or_null("/root/Loc")
	if _title_lbl != null:
		_title_lbl.text = _tr("SỔ TRỰC LÔ C", "BLOCK C SHIFT LOGBOOK")
	_clear_box()
	_refresh_input_labels()

	var level := clampi(int(roundf(complain_val)), 0, 100)
	var explain_txt: String = str(loc_n.t(&"LOGBOOK_COMPLAINT_LEVEL")) % [level, max_strikes] if loc_n != null else ""
	_rules_box.add_child(_make_ink_label(explain_txt, 12, Color(0.68, 0.07, 0.07) if level > 0 else Color(0.16, 0.24, 0.18)))
	var filled := clampi(int(roundf(float(level) / 5.0)), 0, 20)
	var meter := "[%s%s]  %d/100" % ["#".repeat(filled), "-".repeat(20 - filled), level]
	_rules_box.add_child(_make_ink_label(meter, 12, Color(0.72, 0.07, 0.07) if level > 0 else Color(0.15, 0.27, 0.19)))

	var div_lbl := _make_ink_label(
		_tr("GHI CHÉP VỀ VỤ NGẬP HẦM B1 · 13/11/1997", "B1 FLOOD NOTES · NOV 13, 1997"),
		12,
		Color(0.36, 0.22, 0.16)
	)
	_rules_box.add_child(div_lbl)

	# Show unlocked Basement B1 Lore fragments!
	var loc := get_node_or_null("/root/Loc")
	var lore_list: Array = gs.unlocked_lore if (gs != null and "unlocked_lore" in gs) else [&"LORE_DIARY_0"]
	for lid in lore_list:
		var l_str: String = str(loc.t(lid as StringName)) if loc != null else String(lid)
		var l_col := Color(0.62, 0.08, 0.08) if lid == &"LORE_MUDDY_LOG" else Color(0.15, 0.16, 0.22)
		_rules_box.add_child(_make_ink_label(l_str, 12, l_col))

	_rules_box.add_child(_make_ink_label(str(loc.t(&"LOGBOOK_TESTIMONY")) if loc != null else "", 12, Color(0.36, 0.22, 0.16)))
	var heard: Array[Dictionary] = VisualVoiceBox.testimony_log
	if heard.is_empty():
		_rules_box.add_child(_make_ink_label(str(loc.t(&"LOGBOOK_TESTIMONY_EMPTY")) if loc != null else "", 12, Color(0.35, 0.35, 0.38)))
	for entry: Dictionary in heard:
		var entry_text: String = "%s · %s" % [str(entry["speaker"]), str(entry["text"])]
		_rules_box.add_child(_make_ink_label(entry_text, 12, Color(0.15, 0.16, 0.22)))

	_set_open(true)
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		var msg := _tr("Chưa có ai ghi phản ánh.", "No complaints logged yet.") if level == 0 else _tr("Sổ ghi %d/%d lần cảnh cáo." % [strikes, max_strikes], "The log shows %d/%d warnings." % [strikes, max_strikes])
		eb.voice_requested.emit(_tr("Bảo Vệ", "Guard"), msg, VisualVoiceBox.P0_CRITICAL, &"blip_guard", 4.0)


func open_manual_page(standalone_menu: bool = false) -> void:
	current_doc_kind = &"manual"
	_standalone_manual = standalone_menu
	_title_lbl.text = _tr("CẨM NANG BÀN GIAO CA ĐÊM — LÔ C", "BLOCK C NIGHT SHIFT MANUAL")
	_clear_box()
	var sections := {
		&"MANUAL_VERIFY": Color(0.11, 0.14, 0.22),
		&"MANUAL_CAMERA_MAP": Color(0.14, 0.22, 0.18),
		&"MANUAL_DEFENSE": Color(0.64, 0.08, 0.08),
		&"MANUAL_READING": Color(0.16, 0.16, 0.24),
	}
	for key: StringName in sections:
		var row := _make_ink_label("", 12, sections[key])
		_manual_rows[key] = row
		_rules_box.add_child(row)
	_refresh_input_labels()
	_set_open(true)


func open_evidence_item(ev: Dictionary) -> void:
	current_doc_kind = &"evidence"
	var loc := get_node_or_null("/root/Loc")
	var is_en := bool(loc.is_en()) if (loc != null and loc.has_method("is_en")) else false
	var gs := get_node_or_null("/root/GameState")
	var tot: int = gs.collected_evidence.size() if (gs != null and "collected_evidence" in gs) else 1
	if _title_lbl != null:
		_title_lbl.text = _tr("THU THẬP VẬT CHỨNG HIỆN TRƯỜNG [%s]" % str(ev.get("id", "")), "FIELD EVIDENCE COLLECTED [%s]" % str(ev.get("id", "")))
	_clear_box()
	_refresh_input_labels()
	var title_txt := str(ev.get("title_en" if is_en else "title_vi", ""))
	var story_txt := EvidenceCatalog.format_layers(ev, is_en)
	_rules_box.add_child(_make_ink_label("• " + title_txt, 15, Color(0.68, 0.08, 0.08)))
	_rules_box.add_child(_make_ink_label(story_txt, 13, Color(0.12, 0.14, 0.20)))
	_rules_box.add_child(_make_ink_label(
		_tr("Đã lưu vào hồ sơ vật chứng Lô C [%d / %d]. Mở hồ sơ từ menu chính để xem lại." % [tot, EvidenceCatalog.TOTAL_COUNT],
			"Filed in the Block C evidence archive [%d / %d]. You can reopen it from the main menu." % [tot, EvidenceCatalog.TOTAL_COUNT]),
		12, Color(0.18, 0.30, 0.20)
	))
	_set_open(true)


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
	if _paper != null:
		_paper.queue_redraw()
	var gs := get_node_or_null("/root/GameState")
	if gs != null and gs.has_method("set_document_inspect_dilation"):
		gs.set_document_inspect_dilation(visible, current_doc_kind)
	var audio := get_node_or_null("/root/AudioSynth")
	if audio != null:
		audio.play_sfx_varied(&"paper_rustle", -4.0, 0.92, 1.08)
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.document_inspect_changed.emit(visible, current_doc_kind)


func _draw_torn_notebook_page() -> void:
	var w := _paper.size.x
	var h := _paper.size.y
	var pts := PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h - 10.0)])
	var segs := 22
	for i in range(segs, -1, -1):
		var px := (w * float(i)) / float(segs)
		var jag := 8.0 if (i % 2 == 0) else 1.0
		pts.append(Vector2(px, h - jag))
	var sh := PackedVector2Array()
	for p in pts:
		sh.append(p + Vector2(9.0, 11.0))
	_paper.draw_colored_polygon(sh, Color(0, 0, 0, 0.65))
	_paper.draw_colored_polygon(pts, Color(0.87, 0.82, 0.70, 0.98))
	for ly in range(52, int(h) - 22, 22):
		_paper.draw_line(Vector2(12, ly), Vector2(w - 12, ly), Color(0.28, 0.42, 0.58, 0.20), 1.0)
	_paper.draw_line(Vector2(32, 8), Vector2(32, h - 12), Color(0.74, 0.20, 0.18, 0.38), 1.5)
	_paper.draw_arc(Vector2(w - 68, h - 78), 36.0, 0.4, 5.8, 22, Color(0.42, 0.25, 0.10, 0.16), 3.2)
	_paper.draw_line(Vector2(14, 18), Vector2(34, 12), Color(0.24, 0.17, 0.14, 0.88), 2.5)
	if _flip_btn != null and _flip_btn.size.x > 10.0:
		var fr := Rect2(_flip_btn.global_position - _paper.global_position, _flip_btn.size)
		if fr.position.y > h * 0.65:
			SketchUi.draw_boiling_underline(_paper, fr, _boil_frame, Color(0.68, 0.12, 0.10, 0.55))
