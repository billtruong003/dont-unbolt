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
var _credit_label: Label = null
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

	_credit_label = Label.new()
	_credit_label.name = "StudioCreditFooter"
	_credit_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_credit_label.offset_left = -380.0
	_credit_label.offset_right = -24.0
	_credit_label.offset_top = -30.0
	_credit_label.offset_bottom = -8.0
	_credit_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	SketchUi.style_retro_label(_credit_label, 11, Color(0.84, 0.80, 0.72, 0.72), 3)
	add_child(_credit_label)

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
	var devices := get_node_or_null("/root/InputDeviceManager")
	if devices != null:
		devices.device_changed.connect(_refresh_death_hint)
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
		eb.door_decision_made.connect(func(opened: bool, was_real: bool, _npc_id: StringName) -> void:
			if visible and last_ending_id == &"madman" and not opened and was_real:
				_refresh_report(last_ending_id, _ending_stats)
				if current_page == 3:
					set_page(3, true)
		)
		if eb.has_signal("locale_changed"):
			eb.locale_changed.connect(func(_l: StringName) -> void:
				if not visible:
					_refresh_button_labels()
					return
				var previous_page: int = current_page
				show_ending(last_ending_id, _ending_stats)
				set_page(previous_page, true)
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
			# Shape the localized button text only after installing the paper font.
			btn.text = ""
			btn.flat = true
			for st: String in ["normal", "hover", "pressed", "focus", "disabled"]:
				btn.add_theme_stylebox_override(st, empty)
			if f != null:
				btn.add_theme_font_override("font", f)
			btn.add_theme_font_size_override("font_size", 14)
			btn.add_theme_constant_override("outline_size", 0)



func _refresh_button_labels() -> void:
	if _credit_label != null:
		_credit_label.text = _t(&"GAME_TITLE") + "  ·  © " + MainMenu.STUDIO_NAME
	if _btn_retry != null:
		_btn_retry.text = "> " + _t(&"ENDING_RETRY")
	if _btn_menu != null:
		_btn_menu.text = "> " + _t(&"ENDING_MENU")
	if _btn_page != null:
		if current_page == 1:
			_btn_page.text = "> " + _t(&"ENDING_NEXT")
		elif total_pages == 3:
			_btn_page.text = _t(&"REPORT_TITLE") if current_page == 2 else _t(&"REPORT_RETURN")
		else:
			_btn_page.text = "< " + _t(&"ENDING_PREVIOUS")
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
	var has_report := bool(stats.get("has_basement_report", false))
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
				_osd.text = _t(_c1(&"ENDING_1C_OSD", has_report))
				_org.text = _t(_c1(&"ENDING_1C_ORG", has_report))
				_title.text = _t(_c1(&"ENDING_1C_TITLE", has_report))
				_caption.text = _t(_c1(&"ENDING_1C_CAPTION", has_report))
				_stamp.text = _t(_c1(&"ENDING_1C_STAMP", has_report))
				page1_text = _t(_c1(&"ENDING_1C_STORY", has_report))
				page2_text = _t(_c1(&"ENDING_1C_AFTERMATH", has_report))
			elif secret_stinger_active:
				_osd.text = _t(&"ENDING_1B_OSD")
				_org.text = _t(&"ENDING_1B_ORG")
				_title.text = _t(&"ENDING_1B_TITLE")
				_caption.text = _t(&"ENDING_1B_CAPTION")
				_stamp.text = _t(&"ENDING_1B_STAMP")
				page1_text = _t(&"ENDING_1B_STORY") % [int(roundf(float(stats.get("complain", 0.0)))), neg_hits]
				page2_text = _t(&"ENDING_1B_AFTERMATH")
			else:
				_osd.text = _t(&"ENDING_1A_OSD")
				_org.text = _t(&"ENDING_1A_ORG")
				_title.text = _t(&"ENDING_1A_TITLE")
				_caption.text = _t(&"ENDING_1A_CAPTION")
				_stamp.text = _t(&"ENDING_1A_STAMP")
				page1_text = _t(&"ENDING_1A_STORY") % int(roundf(float(stats.get("complain", 0.0))))
				page2_text = _t(&"ENDING_1A_AFTERMATH")

		&"madman":
			_bg.color = Color(0.10, 0.03, 0.03, 0.20)
			_osd.text = _t(&"ENDING_2_OSD")
			_org.text = _t(&"ENDING_2_ORG")
			_title.text = _t(&"ENDING_2_TITLE")
			_caption.text = _t(&"ENDING_2_CAPTION")
			_stamp.text = _t(&"ENDING_2_STAMP")
			page1_text = _t(&"ENDING_2_STORY")
			page2_text = _t(&"ENDING_2_AFTERMATH")

		&"insane":
			_bg.color = Color(0.14, 0.03, 0.12, 0.24)
			_osd.text = _t(&"ENDING_4_OSD")
			_org.text = _t(&"ENDING_4_ORG")
			_title.text = _t(&"ENDING_4_TITLE")
			_caption.text = _t(&"ENDING_4_CAPTION")
			_stamp.text = _t(&"ENDING_4_STAMP")
			page1_text = _t(&"ENDING_4_STORY")
			page2_text = _t(&"ENDING_4_AFTERMATH")

		_:
			var eid: StringName = stats.get("entity", &"mimic")
			_bg.color = Color(0.02, 0.04, 0.06, 0.22)
			_osd.text = _t(&"ENDING_3_OSD")
			_org.text = _t(&"ENDING_3_ORG")
			_title.text = _t(&"ENDING_3_TITLE")
			_caption.text = _t(&"ENDING_3_CAPTION")
			_stamp.text = _t(&"ENDING_3_STAMP")
			page1_text = _t(&"ENDING_3_STORY") + _get_entity_report(eid)
			page2_text = _t(&"ENDING_3_AFTERMATH")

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


func _c1(key: StringName, full_account: bool) -> StringName:
	return key if full_account else StringName(String(key) + "_PARTIAL")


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
			return _t(&"ENDING_ENTITY_SHRINE")
		&"drowned":
			return KeycapPromptUi.resolve_bindings(_t(&"ENDING_ENTITY_DROWNED"), self)
		&"glitch":
			return _t(&"ENDING_ENTITY_GLITCH")
		_:
			return _t(&"ENDING_ENTITY_MIMIC")


func _refresh_death_hint(_using_gamepad: bool) -> void:
	if not visible or last_ending_id != &"caught":
		return
	var entity: StringName = _ending_stats.get("entity", &"mimic")
	page1_text = _t(&"ENDING_3_STORY") + _get_entity_report(entity)
	if current_page == 1:
		_full_body_text = page1_text
		_body.text = page1_text
		_body.visible_characters = _typed_chars if _typing_active else -1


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
