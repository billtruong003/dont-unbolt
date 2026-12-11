class_name MainMenu
extends Control

@onready var _sketch_canvas: Control = %SketchCanvas
@onready var _title_lbl: Label = %TitleLabel
@onready var _sub_lbl: Label = %SubtitleLabel
@onready var _record_lbl: Label = %RecordLabel
@onready var _cam_clock: Label = %CamClockLabel
@onready var _cover_box: VBoxContainer = %CoverBox
@onready var _settings_box: VBoxContainer = %SettingsBox
@onready var _diff_desc: Label = %DiffDescLabel
@onready var _menu_light: OmniLight3D = get_node_or_null("MenuStage/SubViewport/MenuHallLight")

var settings_open: bool = false
var _manual_overlay: NoteOverlay = null
var _archive_overlay: EvidenceArchiveOverlay = null
var _elapsed: float = 0.0
var _boil_tick: float = 0.0
var _boil_frame: int = 0
var _hovered_btn: Button = null
var _sliders: Array[Dictionary] = []
var _dragging_slider: int = -1


func _ready() -> void:
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var sd := get_node_or_null("/root/ShaderDirector")
	var stage_sv := get_node_or_null("MenuStage/SubViewport")
	var bg_shell := get_node_or_null("MenuStage/SubViewport/V4HallBg")
	if bg_shell != null:
		for ch in bg_shell.get_children():
			if ch.name.begins_with("HLight_"):
				bg_shell.remove_child(ch)
				ch.free()
	if sd != null and stage_sv != null:
		sd.apply_psx_to_tree(stage_sv)

	SketchUi.style_title_label(_title_lbl, 46, Color(0.96, 0.21, 0.15, 1.0))
	SketchUi.style_retro_label(_sub_lbl, 14, Color(0.88, 0.84, 0.74, 0.92), 4)
	SketchUi.style_retro_label(_record_lbl, 13, Color(0.95, 0.78, 0.38, 0.94), 4)
	SketchUi.style_retro_label(_diff_desc, 13, Color(0.74, 0.84, 0.78, 0.88), 3)
	SketchUi.style_retro_label(_cam_clock, 14, Color(0.92, 0.89, 0.78, 0.92), 4)

	var all_btns: Array[Button] = [%BtnStandard, %BtnDifficulty, %BtnEndless, %BtnManual, %BtnArchive, %BtnSettings, %BtnLang, %BtnQuit, %BtnShake, %BtnSetLang, %BtnBackCover]
	for b in all_btns:
		SketchUi.style_text_button(b, 18)
		b.mouse_entered.connect(func() -> void:
			_hovered_btn = b
			_play_scribble_sfx()
			_sketch_canvas.queue_redraw()
		)
		b.focus_entered.connect(func() -> void:
			_hovered_btn = b
			_sketch_canvas.queue_redraw()
		)

	_hovered_btn = %BtnStandard
	_build_sketch_sliders()
	_sketch_canvas.draw.connect(_draw_menu_sketches)

	%BtnStandard.pressed.connect(func() -> void: _launch(&"standard", false))
	%BtnDifficulty.pressed.connect(func() -> void:
		var gs := get_node_or_null("/root/GameState")
		if gs != null and gs.has_method("cycle_difficulty"):
			gs.cycle_difficulty()
		_play_scribble_sfx()
		_refresh_texts()
	)
	%BtnEndless.pressed.connect(func() -> void: _launch(&"endless", false))
	%BtnManual.pressed.connect(func() -> void: open_manual())
	%BtnArchive.pressed.connect(func() -> void: open_archive())
	%BtnSettings.pressed.connect(func() -> void: open_settings(true))
	%BtnLang.pressed.connect(_toggle_locale)
	%BtnSetLang.pressed.connect(_toggle_locale)
	%BtnShake.pressed.connect(func() -> void:
		var gs := get_node_or_null("/root/GameState")
		if gs != null:
			gs.user_shake_enabled = not bool(gs.user_shake_enabled)
			gs.save_settings()
		_play_scribble_sfx()
		_refresh_texts()
	)
	%BtnBackCover.pressed.connect(func() -> void: open_settings(false))
	%BtnQuit.pressed.connect(func() -> void: get_tree().quit())

	var eb := get_node_or_null("/root/EventBus")
	if eb != null and eb.has_signal("locale_changed"):
		eb.locale_changed.connect(func(_l: StringName) -> void: _refresh_texts())
	var audio := get_node_or_null("/root/AudioSynth")
	if audio != null and audio.has_method("start_menu_ambient"):
		audio.start_menu_ambient()
	_refresh_texts()


func open_archive() -> void:
	if _archive_overlay == null:
		_archive_overlay = EvidenceArchiveOverlay.new()
		_archive_overlay.name = "EvidenceArchiveOverlay"
		add_child(_archive_overlay)
	_archive_overlay.open_archive()


func open_manual() -> void:
	if _manual_overlay == null:
		var packed := load("res://scenes/ui/note_overlay.tscn") as PackedScene
		if packed != null:
			_manual_overlay = packed.instantiate() as NoteOverlay
			add_child(_manual_overlay)
	if _manual_overlay != null:
		_manual_overlay.open_manual_page(true)


func open_settings(open_flag: bool) -> void:
	settings_open = open_flag
	_cover_box.visible = not open_flag
	_settings_box.visible = open_flag
	_hovered_btn = %BtnBackCover if open_flag else %BtnStandard
	_play_scribble_sfx()
	_refresh_texts()
	_sketch_canvas.queue_redraw()


func _toggle_locale() -> void:
	var loc := get_node_or_null("/root/Loc")
	if loc != null and loc.has_method("toggle_lang"):
		loc.toggle_lang()
	_play_scribble_sfx()
	_refresh_texts()


func _play_scribble_sfx() -> void:
	var audio := get_node_or_null("/root/AudioSynth")
	if audio != null:
		audio.play_sfx_varied(&"paper_rustle", -4.0, 0.95, 1.25)


func _build_sketch_sliders() -> void:
	var gs := get_node_or_null("/root/GameState")
	var defs: Array[Array] = [
		[&"SET_MASTER_VOL", 0.0, 1.0, float(gs.user_master_vol) if gs != null else 0.85, "master"],
		[&"SET_SCARE_VOL", 0.0, 1.2, float(gs.user_scare_vol) if (gs != null and "user_scare_vol" in gs) else 0.90, "scare"],
		[&"SET_MOUSE_SENS", 0.3, 2.2, clampf(float(gs.user_mouse_sens) / 0.0022, 0.3, 2.2) if gs != null else 1.0, "sens"],
		[&"SET_GAMMA", 0.75, 1.35, float(gs.user_gamma) if gs != null else 1.0, "gamma"],
	]
	for idx in range(defs.size()):
		var d: Array = defs[idx]
		var row := VBoxContainer.new()
		row.add_theme_constant_override("separation", 3)
		var lbl := Label.new()
		SketchUi.style_retro_label(lbl, 14, Color(0.90, 0.87, 0.78, 0.95), 4)
		row.add_child(lbl)
		var track := Control.new()
		track.custom_minimum_size = Vector2(360.0, 26.0)
		track.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		row.add_child(track)
		_settings_box.add_child(row)
		_settings_box.move_child(row, idx)
		var entry := {"key": d[0], "min": float(d[1]), "max": float(d[2]), "val": float(d[3]), "id": str(d[4]), "lbl": lbl, "track": track, "hot": false}
		_sliders.append(entry)
		var s_idx := idx
		track.mouse_entered.connect(func() -> void: _sliders[s_idx]["hot"] = true; track.queue_redraw())
		track.mouse_exited.connect(func() -> void: _sliders[s_idx]["hot"] = false; track.queue_redraw())
		track.gui_input.connect(func(ev: InputEvent) -> void: _on_slider_input(s_idx, ev))
		track.draw.connect(func() -> void:
			var e: Dictionary = _sliders[s_idx]
			var ratio := (float(e["val"]) - float(e["min"])) / maxf(0.001, float(e["max"]) - float(e["min"]))
			SketchUi.draw_sketch_slider(track, Rect2(Vector2.ZERO, track.size), ratio, _boil_frame, bool(e["hot"]) or _dragging_slider == s_idx)
		)


func _on_slider_input(idx: int, ev: InputEvent) -> void:
	var track := _sliders[idx]["track"] as Control
	if ev is InputEventMouseButton:
		var mb := ev as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_dragging_slider = idx if mb.pressed else -1
			if mb.pressed:
				_set_slider_from_x(idx, mb.position.x / maxf(1.0, track.size.x))
	elif ev is InputEventMouseMotion and _dragging_slider == idx:
		var mm := ev as InputEventMouseMotion
		_set_slider_from_x(idx, mm.position.x / maxf(1.0, track.size.x))


func _set_slider_from_x(idx: int, ratio: float) -> void:
	var e: Dictionary = _sliders[idx]
	var v := lerpf(float(e["min"]), float(e["max"]), clampf(ratio, 0.0, 1.0))
	e["val"] = v
	var gs := get_node_or_null("/root/GameState")
	var audio := get_node_or_null("/root/AudioSynth")
	match str(e["id"]):
		"master":
			if audio != null:
				audio.set_master_volume(v)
			if gs != null:
				gs.user_master_vol = v
				gs.save_settings()
		"scare":
			if audio != null and audio.has_method("set_scare_volume"):
				audio.set_scare_volume(v)
			if gs != null:
				gs.user_scare_vol = v
				gs.save_settings()
		"sens":
			if gs != null:
				gs.set_mouse_sensitivity(v)
		"gamma":
			if gs != null:
				gs.set_gamma(v)
	_refresh_slider_labels()
	(e["track"] as Control).queue_redraw()


func _t(k: StringName) -> String:
	var loc := get_node_or_null("/root/Loc")
	return str(loc.t(k)) if loc != null else String(k)


func _tr(vi_s: String, en_s: String) -> String:
	var loc := get_node_or_null("/root/Loc")
	return str(loc.tr_pair(vi_s, en_s)) if loc != null else vi_s


func _refresh_texts() -> void:
	var gs := get_node_or_null("/root/GameState")
	_title_lbl.text = _t(&"GAME_TITLE")
	_sub_lbl.text = _t(&"GAME_SUBTITLE")
	var best: float = gs.load_best_record() if gs != null else 0.0
	_record_lbl.text = _tr("Kỷ lục Ca Vô Tận: %.1f giờ" % best, "Endless Record: %.1f hrs" % best)

	var diff: StringName = gs.difficulty if gs != null else &"normal"
	var diff_key: StringName = &"DIFF_EASY" if diff == &"easy" else (&"DIFF_HARD" if diff == &"hard" else &"DIFF_NORMAL")
	var desc_key: StringName = &"DIFF_DESC_EASY" if diff == &"easy" else (&"DIFF_DESC_HARD" if diff == &"hard" else &"DIFF_DESC_NORMAL")

	%BtnStandard.text = _t(&"MENU_PLAY") + "  (00:00 - 06:00)"
	%BtnDifficulty.text = "%s: [ %s ]" % [_t(&"MENU_DIFFICULTY"), _t(diff_key)]
	_diff_desc.text = "  ↳ " + _t(desc_key)
	%BtnEndless.text = _t(&"MENU_ENDLESS")
	%BtnManual.text = _t(&"MENU_MANUAL")
	var ev_cnt: int = gs.collected_evidence.size() if (gs != null and "collected_evidence" in gs) else 0
	%BtnArchive.text = "%s  [ %d / %d ]" % [_t(&"MENU_ARCHIVE"), ev_cnt, EvidenceCatalog.TOTAL_COUNT]
	%BtnSettings.text = _t(&"MENU_SETTINGS")
	%BtnLang.text = _t(&"MENU_LANGUAGE")
	%BtnQuit.text = _t(&"MENU_QUIT")

	var shake_on := gs == null or bool(gs.user_shake_enabled)
	%BtnShake.text = "%s: [ %s ]" % [_t(&"SET_SHAKE"), _tr("BẬT", "ON") if shake_on else _tr("TẮT", "OFF")]
	%BtnSetLang.text = _t(&"MENU_LANGUAGE")
	%BtnBackCover.text = _t(&"MENU_BACK")
	_refresh_slider_labels()
	_sketch_canvas.queue_redraw()


func _refresh_slider_labels() -> void:
	for e in _sliders:
		var lbl := e["lbl"] as Label
		var v := float(e["val"])
		var val_txt := "%.2fx" % v if str(e["id"]) in ["sens", "gamma"] else "%d%%" % int(roundf(v * 100.0))
		lbl.text = "%s   [%s]" % [_t(e["key"] as StringName), val_txt]


func _process(delta: float) -> void:
	if DisplayServer.get_name() != "headless" and Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_elapsed += delta
	_boil_tick += delta
	if _boil_tick >= 0.166:
		_boil_tick = 0.0
		_boil_frame = (_boil_frame + 1) % 32
		_sketch_canvas.queue_redraw()
		if settings_open:
			for e in _sliders:
				(e["track"] as Control).queue_redraw()
	if _menu_light != null:
		var flick := (sin(_elapsed * 17.0) + sin(_elapsed * 31.0)) < -1.65
		_menu_light.light_energy = 0.16 if flick else 1.28
	if _cam_clock != null:
		var sec := int(floorf(_elapsed)) % 60
		var blink_dot := "●" if int(_elapsed * 2.0) % 2 == 0 else "○"
		_cam_clock.text = _tr("CAM-02 [HÀNH LANG LÔ C]  %s REC  23:58:%02d  13.11.1998", "CAM-02 [BLOCK C HALL]  %s REC  23:58:%02d  NOV 13 1998") % [blink_dot, sec]


func _unhandled_input(event: InputEvent) -> void:
	if settings_open and event.is_action_pressed("ui_cancel"):
		open_settings(false)
		get_viewport().set_input_as_handled()


func _draw_menu_sketches() -> void:
	SketchUi.draw_ink_smudge(_sketch_canvas, Rect2(38, 42, 636, 626), _boil_frame, 0.85)
	# Hand-scratched crimson double rule beneath Slab-Serif Horror Title (no button chevron)
	var tw := clampf(_title_lbl.get_minimum_size().x + 8.0, 290.0, 540.0)
	var title_rect := Rect2(_title_lbl.global_position, Vector2(tw, _title_lbl.size.y + 4.0))
	SketchUi.draw_title_double_rule(_sketch_canvas, title_rect, _boil_frame, Color(0.88, 0.14, 0.12, 0.94))

	if _hovered_btn != null and _hovered_btn.is_visible_in_tree():
		var r := Rect2(_hovered_btn.global_position, _hovered_btn.size)
		SketchUi.draw_boiling_underline(_sketch_canvas, r, _boil_frame, Color(0.96, 0.25, 0.18, 0.95))


func _launch(mode: StringName, fast: bool) -> void:
	var sd := get_node_or_null("/root/ShaderDirector")
	if sd != null:
		sd.fast_test_mode = fast
	var gs := get_node_or_null("/root/GameState")
	if gs != null:
		gs.play_cold_open = not fast
		gs.start_shift(mode)
	get_tree().change_scene_to_file("res://scenes/apartment_shift.tscn")
