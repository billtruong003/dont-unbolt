class_name PauseMenu
extends Control

@onready var _canvas: Control = %PauseCanvas
@onready var _title: Label = %Title
@onready var _holder: VBoxContainer = %SlidersHolder

var _boil_tick: float = 0.0
var _boil_frame: int = 0
var _hovered_btn: Button = null
var _manual_overlay: NoteOverlay = null
var _sliders: Array[Dictionary] = []
var _dragging_idx: int = -1


func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	SketchUi.style_retro_label(_title, 22, Color(0.95, 0.26, 0.20, 1.0), 5)
	var btns: Array[Button] = [%BtnResume, %BtnManualPause, %BtnLangPause, %BtnRestart, %BtnMenu]
	for b in btns:
		SketchUi.style_text_button(b, 17)
		b.mouse_entered.connect(func() -> void: _hovered_btn = b; _canvas.queue_redraw())
		b.focus_entered.connect(func() -> void: _hovered_btn = b; _canvas.queue_redraw())
	_hovered_btn = %BtnResume
	_build_pause_sliders()
	MainMenu.mount_controls_button(_holder)
	MainMenu.mount_video_button(_holder)
	MainMenu.mount_accessibility_button(_holder)
	_canvas.draw.connect(_draw_pause_retro)

	%BtnResume.pressed.connect(_resume)
	%BtnManualPause.pressed.connect(func() -> void:
		if _manual_overlay == null:
			var packed := load("res://scenes/ui/note_overlay.tscn") as PackedScene
			if packed != null:
				_manual_overlay = packed.instantiate() as NoteOverlay
				_manual_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
				add_child(_manual_overlay)
		if _manual_overlay != null:
			_manual_overlay.open_manual_page(true)
	)
	%BtnLangPause.pressed.connect(func() -> void:
		var loc := get_node_or_null("/root/Loc")
		if loc != null and loc.has_method("toggle_lang"):
			loc.toggle_lang()
		_refresh_texts()
	)
	%BtnRestart.pressed.connect(func() -> void:
		get_tree().paused = false
		var gs := get_node_or_null("/root/GameState")
		if gs != null:
			gs.start_shift(gs.shift_mode)
		get_tree().reload_current_scene()
	)
	%BtnMenu.pressed.connect(func() -> void:
		get_tree().paused = false
		if DisplayServer.get_name() != "headless":
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
	var eb := get_node_or_null("/root/EventBus")
	if eb != null and eb.has_signal("locale_changed"):
		eb.locale_changed.connect(func(_l: StringName) -> void: _refresh_texts())
	_refresh_texts()


func _build_pause_sliders() -> void:
	var gs := get_node_or_null("/root/GameState")
	var defs: Array[Array] = [
		[&"SET_MASTER_VOL", 0.0, 1.0, float(gs.user_master_vol) if gs != null else 0.85, "master"],
		[&"SET_AMBIENT_VOL", 0.0, 1.0, float(gs.user_ambient_vol) if (gs != null and "user_ambient_vol" in gs) else 0.80, "ambient"],
		[&"SET_SFX_VOL", 0.0, 1.0, float(gs.user_sfx_vol) if (gs != null and "user_sfx_vol" in gs) else 0.90, "sfx"],
		[&"SET_SCARE_VOL", 0.0, 1.2, float(gs.user_scare_vol) if (gs != null and "user_scare_vol" in gs) else 0.90, "scare"],
		[&"SET_MOUSE_SENS", 0.3, 2.2, clampf(float(gs.user_mouse_sens) / 0.0022, 0.3, 2.2) if gs != null else 1.0, "sens"],
		[&"SET_GAMMA", 0.75, 1.35, float(gs.user_gamma) if gs != null else 1.0, "gamma"],
	]
	for idx in range(defs.size()):
		var d: Array = defs[idx]
		var row := VBoxContainer.new()
		row.add_theme_constant_override("separation", 2)
		var lbl := Label.new()
		SketchUi.style_retro_label(lbl, 13, Color(0.88, 0.85, 0.76, 0.92), 3)
		row.add_child(lbl)
		var track := Control.new()
		track.custom_minimum_size = Vector2(320.0, 22.0)
		track.focus_mode = Control.FOCUS_ALL
		row.add_child(track)
		_holder.add_child(row)
		_sliders.append({"key": d[0], "min": float(d[1]), "max": float(d[2]), "val": float(d[3]), "id": str(d[4]), "lbl": lbl, "track": track})
		var s_idx := idx
		track.focus_entered.connect(track.queue_redraw)
		track.focus_exited.connect(track.queue_redraw)
		track.gui_input.connect(func(ev: InputEvent) -> void:
			if ev.is_action_pressed(&"ui_left") or ev.is_action_pressed(&"ui_right"):
				var values: Dictionary = _sliders[s_idx]
				var fraction: float = inverse_lerp(float(values["min"]), float(values["max"]), float(values["val"]))
				_apply_slider(s_idx, fraction + (0.05 if ev.is_action_pressed(&"ui_right") else -0.05))
				track.accept_event()
			elif ev is InputEventMouseButton and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
				_dragging_idx = s_idx if (ev as InputEventMouseButton).pressed else -1
				if (ev as InputEventMouseButton).pressed:
					_apply_slider(s_idx, (ev as InputEventMouseButton).position.x / maxf(1.0, track.size.x))
			elif ev is InputEventMouseMotion and _dragging_idx == s_idx:
				_apply_slider(s_idx, (ev as InputEventMouseMotion).position.x / maxf(1.0, track.size.x))
		)
		track.draw.connect(func() -> void:
			var e: Dictionary = _sliders[s_idx]
			var r := (float(e["val"]) - float(e["min"])) / maxf(0.001, float(e["max"]) - float(e["min"]))
			SketchUi.draw_sketch_slider(track, Rect2(Vector2.ZERO, track.size), r, _boil_frame, track.has_focus() or _dragging_idx == s_idx)
		)


func _apply_slider(idx: int, ratio: float) -> void:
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
				gs.user_master_vol = v; gs.save_settings()
		"ambient":
			if audio != null and audio.has_method("set_ambient_volume"):
				audio.set_ambient_volume(v)
			if gs != null:
				gs.user_ambient_vol = v; gs.save_settings()
		"sfx":
			if audio != null and audio.has_method("set_sfx_volume"):
				audio.set_sfx_volume(v)
			if gs != null:
				gs.user_sfx_vol = v; gs.save_settings()
		"scare":
			if audio != null and audio.has_method("set_scare_volume"):
				audio.set_scare_volume(v)
			if gs != null:
				gs.user_scare_vol = v; gs.save_settings()
		"sens":
			if gs != null:
				gs.set_mouse_sensitivity(v)
		"gamma":
			if gs != null:
				gs.set_gamma(v)
	_refresh_texts()
	(e["track"] as Control).queue_redraw()


func _t(k: StringName) -> String:
	var loc := get_node_or_null("/root/Loc")
	return str(loc.t(k)) if loc != null else String(k)


func _refresh_texts() -> void:
	_title.text = _t(&"PAUSE_TITLE")
	%BtnResume.text = _t(&"PAUSE_RESUME") + " [ESC]"
	%BtnManualPause.text = _t(&"MENU_MANUAL")
	%BtnLangPause.text = _t(&"MENU_LANGUAGE")
	%BtnRestart.text = _t(&"PAUSE_RETRY")
	%BtnMenu.text = _t(&"PAUSE_MENU")
	for e in _sliders:
		var v := float(e["val"])
		var vt := "%.2fx" % v if str(e["id"]) in ["sens", "gamma"] else "%d%%" % int(roundf(v * 100.0))
		(e["lbl"] as Label).text = "%s  [%s]" % [_t(e["key"] as StringName), vt]


func _process(delta: float) -> void:
	if not visible:
		return
	if DisplayServer.get_name() != "headless" and Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_boil_tick += delta
	if _boil_tick >= 0.166:
		_boil_tick = 0.0
		_boil_frame = (_boil_frame + 1) % 32
		_canvas.queue_redraw()
		for e in _sliders:
			(e["track"] as Control).queue_redraw()


func _draw_pause_retro() -> void:
	for y in range(0, int(_canvas.size.y), 4):
		_canvas.draw_line(Vector2(0, y), Vector2(_canvas.size.x, y), Color(0, 0, 0, 0.20), 1.0)
	if _hovered_btn != null and _hovered_btn.is_visible_in_tree():
		SketchUi.draw_boiling_underline(_canvas, Rect2(_hovered_btn.global_position, _hovered_btn.size), _boil_frame, Color(0.96, 0.25, 0.18, 0.95))


func _unhandled_input(event: InputEvent) -> void:
	if PlayerController.is_back_input(event) and handle_back():
		get_viewport().set_input_as_handled()


func handle_back() -> bool:
	var gs := get_node_or_null("/root/GameState")
	if gs != null and bool(gs.shift_ended_flag):
		return false
	if _manual_overlay != null and _manual_overlay.visible:
		_manual_overlay.close_doc()
		return true
	if visible:
		_resume()
		return true
	var scene: Node = get_parent().get_parent()
	var inspector := scene.find_child("EvidenceInspector3D", true, false) as EvidenceInspector3D
	if inspector != null and inspector.is_open:
		inspector.close_inspector()
		return true
	var note := scene.get_node_or_null("FxOverlay/NoteOverlay") as NoteOverlay
	if note != null and note.visible:
		note.close_doc()
		return true
	var player := scene.get_node_or_null("SubViewportContainer/SubViewport/Player") as PlayerController
	if player != null:
		if player.leave_focus_mode():
			return true
		if player.mode not in [&"WALKING", &"SEATED"]:
			return false
	visible = true
	get_tree().paused = true
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_refresh_texts()
	%BtnResume.grab_focus()
	return true


func _resume() -> void:
	visible = false
	get_tree().paused = false
	var gs := get_node_or_null("/root/GameState")
	if DisplayServer.get_name() != "headless" and (gs == null or not bool(gs.shift_ended_flag)):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
