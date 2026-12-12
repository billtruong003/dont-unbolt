class_name NoteOverlay
extends Control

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
	_close_btn.pressed.connect(close_doc)
	_flip_btn.pressed.connect(_flip_page)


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
	if PlayerController.is_back_input(event):
		close_doc()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		var kc := (event as InputEventKey).physical_keycode
		if kc == KEY_E:
			close_doc()
			get_viewport().set_input_as_handled()
		elif kc == KEY_H and current_doc_kind == &"manual":
			close_doc()
			get_viewport().set_input_as_handled()
		elif kc == KEY_Q:
			_flip_page()
			get_viewport().set_input_as_handled()


func _flip_page() -> void:
	var gs := get_node_or_null("/root/GameState")
	_last_complain = float(gs.complain) if gs != null else _last_complain
	if current_doc_kind == &"rules":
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
	for c in _rules_box.get_children():
		c.queue_free()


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


func _rebuild_rules_view() -> void:
	if _title_lbl != null:
		_title_lbl.text = _tr("GHI CHÚ CA TRỰC ĐÊM — LÔ C (13/11/1998)", "NIGHT WATCH RULES — BLOCK C (NOV 13, 1998)")
	if _flip_btn != null:
		_flip_btn.text = _tr("[Q] Lật Sổ Biên Bản & Nhật Ký Hầm B1", "[Q] Flip to Logbook & Basement B1 Diary")
	if _close_btn != null:
		_close_btn.text = _tr("[E / Chuột Phải] Hạ Giấy Xuống", "[E / R-Click] Put Note Down")
	_clear_box()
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
	var max_strikes := maxi(2, int(roundf(100.0 / maxf(step_amt, 1.0))))
	var strikes := clampi(int(roundf(complain_val / maxf(step_amt, 1.0))), 0, max_strikes)
	if _title_lbl != null:
		_title_lbl.text = _tr("SỔ BIÊN BẢN & NHẬT KÝ HẦM B1", "DISCIPLINE LOG & BASEMENT B1 DIARY")
	if _flip_btn != null:
		_flip_btn.text = _tr("[Q] Xem Cẩm Nang Trực Đêm (4 Bước)", "[Q] Flip to Shift Manual (How to Play)")
	if _close_btn != null:
		_close_btn.text = _tr("[E / Chuột Phải] Đóng Sổ Trực", "[E / R-Click] Close Logbook")
	_clear_box()

	var explain_txt := _tr(
		"KỶ LUẬT CA TRỰC: Chưa bị cư dân khiếu nại (0/%d lỗi — Nhốt nhầm cư dân thật ngoài cửa đủ %d lần sẽ bị sa thải):" % [max_strikes, max_strikes],
		"SHIFT DISCIPLINE: 0/%d resident complaints (Locking real residents out %d times = Fired immediately):" % [max_strikes, max_strikes]
	) if strikes == 0 else _tr(
		"KỶ LUẬT CA TRỰC: Đã bị cư dân khiếu nại %d/%d lần! (Đủ %d lỗi = Bị sa thải ngay trong đêm):" % [strikes, max_strikes, max_strikes],
		"SHIFT DISCIPLINE: %d/%d resident complaints logged! (Reaching %d strikes = Fired immediately):" % [strikes, max_strikes, max_strikes]
	)
	_rules_box.add_child(_make_ink_label(explain_txt, 12, Color(0.68, 0.07, 0.07) if strikes > 0 else Color(0.16, 0.24, 0.18)))

	var marks: PackedStringArray = []
	for i in range(max_strikes):
		if i < strikes:
			marks.append(_tr("Lần %d: [✕ BỊ KHIẾU NẠI]" % (i + 1), "Strike %d: [✕ REPORTED]" % (i + 1)))
		else:
			marks.append(_tr("Lần %d: [ Chưa bị ]" % (i + 1), "Strike %d: [ None ]" % (i + 1)))
	var row_lbl := _make_ink_label("  ".join(marks), 12, Color(0.72, 0.07, 0.07) if strikes > 0 else Color(0.15, 0.27, 0.19))
	_rules_box.add_child(row_lbl)

	var div_lbl := _make_ink_label(
		_tr("── GHI CHÉP & MANH MỐI VỤ NGẬP HẦM B1 (13/11/1997) ──", "── BASEMENT B1 FLOOD DIARY & CLUES (NOV 13, 1997) ──"),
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
	for i in range(maxi(0, heard.size() - 6), heard.size()):
		var entry_text: String = "%s: %s" % [str(heard[i]["speaker"]), str(heard[i]["text"])]
		if entry_text.length() > 110:
			entry_text = entry_text.substr(0, 107) + "..."
		_rules_box.add_child(_make_ink_label(entry_text, 12, Color(0.15, 0.16, 0.22)))

	_set_open(true)
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		var msg := _tr("Sổ trực đang sạch (%d mảnh bí mật hầm B1 đã ghi nhận)." % lore_list.size(), "Logbook is clean (%d Basement B1 clues recorded)." % lore_list.size()) if strikes == 0 else _tr("Đã bị gạch %d/%d dấu đỏ cảnh cáo rồi!" % [strikes, max_strikes], "Marked with %d/%d red warning strikes!" % [strikes, max_strikes])
		eb.voice_requested.emit(_tr("Bảo Vệ", "Guard"), msg, VisualVoiceBox.P0_CRITICAL, &"blip_guard", 4.0)


func open_manual_page(standalone_menu: bool = false) -> void:
	current_doc_kind = &"manual"
	if _title_lbl != null:
		_title_lbl.text = _tr("CẨM NANG BÀN GIAO CA ĐÊM — LÔ C (4 BƯỚC SỐNG SÓT)", "BLOCK C NIGHT SHIFT MANUAL — 4 SURVIVAL STEPS")
	if _flip_btn != null:
		_flip_btn.visible = not standalone_menu
		_flip_btn.text = _tr("[Q] Xem Lại Tờ Quy Tắc Đêm", "[Q] Flip to Night Rules")
	if _close_btn != null:
		_close_btn.text = _tr("[ESC / Chuột Phải] Đóng Cẩm Nang", "[ESC / R-Click] Close Manual") if standalone_menu else _tr("[H / E / Chuột Phải] Hạ Giấy Xuống", "[H / E / R-Click] Put Manual Down")
	_clear_box()
	var sections: Array[Array] = [
		[
			"1. XÉT DUYỆT GÕ CỬA (NHANH & CHUẨN): Có tiếng gõ -> Bấm [E] vào CRT ([1..4] chuyển kênh, Lăn chuột/A-D vặn nét, né sóng đỏ < 1.5s) + coi Giấy Quy Tắc -> Ra Lỗ Cửa bấm [E] Mở Chốt (dân thật) hoặc [R] Từ Chối (giả dạng).",
			"1. DOOR VERIFICATION: On knock -> Aim at CRT [E] ([1..4] switch cam, Scroll/A-D tune clear, pass red static < 1.5s) + check Night Rules -> Inspect Peephole -> [E] Unbolt (real) or [R] Turn Away (mimic).",
			Color(0.11, 0.14, 0.22),
		],
		[
			"",
			"",
			Color(0.14, 0.22, 0.18),
			&"MANUAL_CAMERA_MAP",
		],
		[
			"3. HỘP 2 ĐÈN BÁO & VŨNG NƯỚC ĐEN: Đèn Trái đỏ (Tủ Điện DP1) -> cầm Đèn Pin [F] rẽ TRÁI xuống Nhà Xe kéo cầu dao. Đèn Phải vàng/đỏ (Bát Hương DP2) -> rẽ PHẢI qua Cầu Thang thắp nhang. Nếu thấy vũng nước đen trồi tay: rọi thẳng Đèn Pin [F] vào nước để ép lặn xuống!",
			"3. 2 ALARM LEDS & BLACK PUDDLE: Left Red LED (Breaker DP1) -> take Flashlight [F], turn LEFT to Garage. Right Amber/Red LED (Incense DP2) -> turn RIGHT to Stairs. If black puddle arms rise: shine Flashlight [F] directly on the puddle to submerge them!",
			Color(0.64, 0.08, 0.08),
		],
		[
			"4. CHỐNG NGỦ GỤC & ĐỌC CHI TIẾT: Mắt sụp mí -> Uống Trà Đá / hút Thuốc Lá trên bàn (hết trà thì xách Phích Rạng Đông ra Bình Nước sảnh trái giữ [E]). Đang mở Cẩm Nang [H] thời gian DỪNG HẲN; đọc Giấy/Nhật Ký thời gian CHẬM 0.2x — cứ thong thả đọc kỹ!",
			"4. STAYING AWAKE & READING: Heavy eyelids -> Drink Iced Tea or smoke on desk (empty? carry Thermos to West Lobby Water Cooler, hold [E]). Reading this Manual [H] PAUSES time; reading Notes/Diary slows time to 0.2x!",
			Color(0.16, 0.16, 0.24),
		],
	]
	var loc_m := get_node_or_null("/root/Loc")
	for s in sections:
		var text: String = _tr(str(s[0]), str(s[1]))
		if s.size() > 3 and loc_m != null:
			text = str(loc_m.t(s[3] as StringName))
		_rules_box.add_child(_make_ink_label(text, 12, s[2] as Color))
	_set_open(true)


func open_evidence_item(ev: Dictionary) -> void:
	current_doc_kind = &"evidence"
	var loc := get_node_or_null("/root/Loc")
	var is_en := bool(loc.is_en()) if (loc != null and loc.has_method("is_en")) else false
	var gs := get_node_or_null("/root/GameState")
	var tot: int = gs.collected_evidence.size() if (gs != null and "collected_evidence" in gs) else 1
	if _title_lbl != null:
		_title_lbl.text = _tr("THU THẬP VẬT CHỨNG HIỆN TRƯỜNG [%s]" % str(ev.get("id", "")), "FIELD EVIDENCE COLLECTED [%s]" % str(ev.get("id", "")))
	if _flip_btn != null:
		_flip_btn.visible = true
		_flip_btn.text = _tr("[Q] Xem Sổ Nhật Ký Hầm B1", "[Q] View Basement B1 Diary")
	if _close_btn != null:
		_close_btn.text = _tr("[E / Chuột Phải] Cất Vào Hồ Sơ", "[E / R-Click] File Into Archive")
	_clear_box()
	var title_txt := str(ev.get("title_en" if is_en else "title_vi", ""))
	var story_txt := str(ev.get("story_en" if is_en else "story_vi", ""))
	_rules_box.add_child(_make_ink_label("• " + title_txt, 15, Color(0.68, 0.08, 0.08)))
	_rules_box.add_child(_make_ink_label(story_txt, 13, Color(0.12, 0.14, 0.20)))
	_rules_box.add_child(_make_ink_label(
		_tr("Đã lưu vĩnh viễn vào Tủ Hồ Sơ Vật Chứng Lô C [%d / %d] (xem lại ở Main Menu)." % [tot, EvidenceCatalog.TOTAL_COUNT],
			"Permanently filed into Block C Evidence Archive [%d / %d] (review anytime from Main Menu)." % [tot, EvidenceCatalog.TOTAL_COUNT]),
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
