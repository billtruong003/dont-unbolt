class_name Watch3DController
extends Node3D

const WATCH_GLB_PATH := "res://assets/models_v4/props/saferoom/H15_DigitalWatch_90s.glb"
const REST_POS := Vector3(-0.24, -0.34, -0.22)
const PEEK_POS := Vector3(-0.075, -0.072, -0.205)
const REST_ROT_DEG := Vector3(45.0, 28.0, 18.0)
const PEEK_ROT_DEG := Vector3(-7.0, 14.0, -4.0)

var peek_held: bool = false
var anomaly_nearby: bool = false
var watch_model: Node3D = null
var screen_mesh: MeshInstance3D = null
var lcd_viewport: SubViewport = null
var lcd_canvas: Control = null

var _peek_t: float = 0.0
var _lcd_tick: float = 0.0
var _blink_tick: float = 0.0
var _clock_str: String = "12:00 AM"
var _wake_val: float = 100.0
var _fear_val: float = 0.0
var _font: Font = null


func _ready() -> void:
	position = REST_POS
	rotation_degrees = REST_ROT_DEG
	scale = Vector3.ONE * 2.45
	visible = false
	_font = SketchUi.get_retro_font()
	if _font == null:
		_font = ThemeDB.fallback_font
	_build_lcd_viewport()
	_mount_watch_glb()


func _build_lcd_viewport() -> void:
	lcd_viewport = SubViewport.new()
	lcd_viewport.name = "WatchLcdViewport"
	lcd_viewport.size = Vector2i(256, 192)
	lcd_viewport.transparent_bg = false
	lcd_viewport.disable_3d = true
	lcd_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(lcd_viewport)

	lcd_canvas = Control.new()
	lcd_canvas.name = "WatchLcdCanvas"
	lcd_canvas.size = Vector2(256, 192)
	lcd_canvas.draw.connect(_draw_lcd)
	lcd_viewport.add_child(lcd_canvas)


func _mount_watch_glb() -> void:
	var ps := load(WATCH_GLB_PATH) as PackedScene
	if ps != null:
		watch_model = ps.instantiate() as Node3D
		watch_model.name = "H15_DigitalWatch_90s"
		add_child(watch_model)
		screen_mesh = _find_screen_quad(watch_model)
		var sd := get_node_or_null("/root/ShaderDirector")
		if sd != null:
			sd.apply_psx_to_tree(watch_model)
	else:
		# Fallback procedural Casio slab if GLB missing
		watch_model = Node3D.new()
		watch_model.name = "FallbackWatch"
		add_child(watch_model)
		screen_mesh = MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(0.024, 0.018)
		screen_mesh.mesh = qm
		screen_mesh.position = Vector3(0.0, 0.0, 0.011)
		watch_model.add_child(screen_mesh)

	if screen_mesh != null and lcd_viewport != null:
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_texture = lcd_viewport.get_texture()
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		mat.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
		screen_mesh.material_override = mat


func _find_screen_quad(node: Node) -> MeshInstance3D:
	if node is MeshInstance3D and String(node.name).contains("WatchScreenQuad"):
		return node as MeshInstance3D
	for c in node.get_children():
		var hit := _find_screen_quad(c)
		if hit != null:
			return hit
	return null


func set_peek_held(held: bool) -> void:
	if peek_held == held:
		return
	peek_held = held
	if held:
		_refresh_state()
		if lcd_canvas != null:
			lcd_canvas.queue_redraw()
		var audio := get_node_or_null("/root/AudioSynth")
		if audio != null and audio.clips.has(&"watch_beep"):
			audio.play_sfx(&"watch_beep", -10.0)


func is_el_flickering() -> bool:
	var gs := get_node_or_null("/root/GameState")
	var f_val: float = float(gs.fear) if gs != null else _fear_val
	return anomaly_nearby or f_val >= 72.0


func get_displayed_time() -> String:
	return _clock_str


func step_watch(delta: float, sway: Vector2, allow_peek: bool) -> void:
	var target_t: float = 1.0 if (peek_held and allow_peek) else 0.0
	_peek_t = move_toward(_peek_t, target_t, delta * 6.5)
	visible = _peek_t > 0.01
	if not visible:
		return

	var ease_t: float = 1.0 - pow(1.0 - _peek_t, 3.0)
	var tremor := Vector3.ZERO
	if _fear_val >= 65.0:
		var amp: float = clampf((_fear_val - 65.0) / 35.0, 0.0, 1.0) * 0.0022
		tremor = Vector3(sin(Time.get_ticks_msec() * 0.043) * amp, cos(Time.get_ticks_msec() * 0.051) * amp, 0.0)
	position = REST_POS.lerp(PEEK_POS, ease_t) + Vector3(sway.x * 0.45, sway.y * 0.45, 0.0) + tremor
	rotation_degrees = REST_ROT_DEG.lerp(PEEK_ROT_DEG, ease_t)

	_lcd_tick += delta
	_blink_tick += delta
	if _lcd_tick >= 0.14:
		_lcd_tick = 0.0
		_refresh_state()
		if lcd_canvas != null:
			lcd_canvas.queue_redraw()


func _refresh_state() -> void:
	var gs := get_node_or_null("/root/GameState")
	if gs != null:
		_clock_str = gs.get_formatted_clock()
		_wake_val = float(gs.wakefulness)
		_fear_val = float(gs.fear)


func _draw_lcd() -> void:
	if lcd_canvas == null:
		return
	var sz := lcd_canvas.size
	var flicker: bool = is_el_flickering() and int(_blink_tick * 12.0) % 3 == 0
	var bg_col := Color(0.06, 0.24, 0.20, 1.0) if not flicker else Color(0.14, 0.09, 0.09, 1.0)
	var fg_col := Color(0.76, 0.98, 0.86, 1.0) if not flicker else Color(0.96, 0.44, 0.36, 1.0)
	var dim_col := Color(0.14, 0.40, 0.34, 0.85)

	lcd_canvas.draw_rect(Rect2(Vector2.ZERO, sz), bg_col, true)
	# Inner Casio LCD bezel frame
	lcd_canvas.draw_rect(Rect2(6, 6, sz.x - 12, sz.y - 12), dim_col, false, 2.0)

	# Top status row
	var loc := get_node_or_null("/root/Loc")
	var is_en: bool = loc != null and loc.lang == &"en"
	var top_txt := "13-11  REC" if not anomaly_nearby else "ERR // -13.4"
	lcd_canvas.draw_string(_font, Vector2(14, 28), top_txt, HORIZONTAL_ALIGNMENT_LEFT, sz.x - 28, 16, fg_col)

	# Big Digital Clock
	lcd_canvas.draw_string(_font, Vector2(14, 78), _clock_str, HORIZONTAL_ALIGNMENT_CENTER, sz.x - 28, 38, fg_col)
	lcd_canvas.draw_line(Vector2(14, 92), Vector2(sz.x - 14, 92), dim_col, 2.0)

	# Bar 1: WAKEFULNESS (Tinh Tao)
	var wake_lbl := ("WAKE %3d%%" if is_en else "TỈNH %3d%%") % int(roundf(_wake_val))
	var wake_col := Color(0.55, 0.98, 0.72, 1.0) if _wake_val >= 35.0 else Color(0.98, 0.78, 0.28, 1.0)
	lcd_canvas.draw_string(_font, Vector2(14, 114), wake_lbl, HORIZONTAL_ALIGNMENT_LEFT, sz.x - 28, 15, wake_col)
	_draw_segmented_bar(Rect2(14, 120, sz.x - 28, 14), _wake_val / 100.0, wake_col, dim_col)

	# Bar 2: FEAR (Hoang So)
	var fear_lbl := ("FEAR %3d%%" if is_en else "HOẢNG %3d%%") % int(roundf(_fear_val))
	var fear_blink: bool = _fear_val >= 70.0 and int(_blink_tick * 7.0) % 2 == 0
	var fear_col := Color(0.98, 0.26, 0.22, 1.0) if _fear_val >= 65.0 else (Color(0.98, 0.72, 0.26, 1.0) if _fear_val >= 35.0 else Color(0.55, 0.86, 0.82, 1.0))
	if fear_blink:
		fear_col = Color(1.0, 0.92, 0.85, 1.0)
	lcd_canvas.draw_string(_font, Vector2(14, 156), fear_lbl, HORIZONTAL_ALIGNMENT_LEFT, sz.x - 28, 15, fear_col)
	_draw_segmented_bar(Rect2(14, 162, sz.x - 28, 14), _fear_val / 100.0, fear_col, dim_col)


func _draw_segmented_bar(rect: Rect2, ratio: float, fill_col: Color, frame_col: Color) -> void:
	lcd_canvas.draw_rect(rect, frame_col, false, 1.5)
	var segs: int = 12
	var lit: int = int(roundf(clampf(ratio, 0.0, 1.0) * float(segs)))
	var pad: float = 3.0
	var seg_w: float = (rect.size.x - pad * 2.0 - float(segs - 1) * 2.0) / float(segs)
	for i in range(segs):
		var sx: float = rect.position.x + pad + float(i) * (seg_w + 2.0)
		var col: Color = fill_col if i < lit else Color(frame_col.r, frame_col.g, frame_col.b, 0.25)
		lcd_canvas.draw_rect(Rect2(sx, rect.position.y + 3.0, seg_w, rect.size.y - 6.0), col, true)
