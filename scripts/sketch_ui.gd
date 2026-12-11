class_name SketchUi
extends RefCounted

static var _cached_font: FontFile = null
static var _cached_title_font: Font = null


static func get_retro_font() -> FontFile:
	if _cached_font == null:
		var f := load("res://assets/fonts/consolab.ttf") as FontFile
		if f != null:
			f.antialiasing = TextServer.FONT_ANTIALIASING_NONE
			f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
			f.hinting = TextServer.HINTING_NORMAL
			_cached_font = f
	return _cached_font


static func get_title_font() -> Font:
	if _cached_title_font == null:
		var base := load("res://assets/fonts/horror_title_typewriter.ttf") as FontFile
		if base != null:
			base.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
			base.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
			var fv := FontVariation.new()
			fv.base_font = base
			fv.spacing_glyph = 3
			fv.variation_embolden = 0.14
			_cached_title_font = fv
		else:
			_cached_title_font = get_retro_font()
	return _cached_title_font


static func style_title_label(lbl: Label, font_sz: int = 46, col: Color = Color(0.96, 0.21, 0.15, 1.0)) -> void:
	if lbl == null:
		return
	var tf := get_title_font()
	if tf != null:
		lbl.add_theme_font_override("font", tf)
	lbl.add_theme_font_size_override("font_size", font_sz)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.98))
	lbl.add_theme_constant_override("outline_size", 8)
	lbl.add_theme_color_override("font_shadow_color", Color(0.32, 0.02, 0.02, 0.92))
	lbl.add_theme_constant_override("shadow_offset_x", 4)
	lbl.add_theme_constant_override("shadow_offset_y", 4)


static func draw_title_double_rule(canvas: Control, rect: Rect2, boil_frame: int, col: Color) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8819 + boil_frame * 61
	var y_base := rect.position.y + rect.size.y - 1.0
	var x0 := rect.position.x
	var x1 := rect.position.x + minf(rect.size.x, 540.0)
	for pass_i in range(2):
		var segs := 16
		var y_off := float(pass_i) * 3.2
		var prev := Vector2(x0, y_base + y_off)
		for s in range(1, segs + 1):
			var px := lerpf(x0, x1 - float(pass_i) * 18.0, float(s) / float(segs))
			var py := y_base + y_off + rng.randf_range(-1.5, 1.5)
			canvas.draw_line(prev, Vector2(px, py), col, 2.4 if pass_i == 0 else 1.3)
			prev = Vector2(px, py)


static func style_text_button(btn: Button, font_sz: int = 17, col_idle: Color = Color(0.91, 0.88, 0.79, 0.96), col_hot: Color = Color(0.96, 0.25, 0.18, 1.0)) -> void:
	if btn == null:
		return
	var empty := StyleBoxEmpty.new()
	for st_name: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		btn.add_theme_stylebox_override(st_name, empty)
	var f := get_retro_font()
	if f != null:
		btn.add_theme_font_override("font", f)
	btn.add_theme_font_size_override("font_size", font_sz)
	btn.add_theme_color_override("font_color", col_idle)
	btn.add_theme_color_override("font_hover_color", col_hot)
	btn.add_theme_color_override("font_focus_color", col_hot)
	btn.add_theme_color_override("font_pressed_color", Color(1.0, 0.82, 0.42, 1.0))
	btn.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.96))
	btn.add_theme_constant_override("outline_size", 4)
	btn.flat = true


static func style_retro_label(lbl: Label, font_sz: int = 15, col: Color = Color(0.91, 0.88, 0.79, 0.95), outline_sz: int = 4) -> void:
	if lbl == null:
		return
	var f := get_retro_font()
	if f != null:
		lbl.add_theme_font_override("font", f)
	lbl.add_theme_font_size_override("font_size", font_sz)
	lbl.add_theme_color_override("font_color", col)
	if outline_sz > 0:
		lbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.95))
		lbl.add_theme_constant_override("outline_size", outline_sz)


static func draw_boiling_underline(canvas: Control, rect: Rect2, boil_frame: int, col: Color) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4111 + boil_frame * 53 + int(rect.position.y) * 7
	var y_base := rect.position.y + rect.size.y - 2.0
	var x0 := rect.position.x - 4.0
	var x1 := rect.position.x + minf(rect.size.x, 380.0)
	for pass_i in range(2):
		var segs := 14
		var prev := Vector2(x0, y_base + float(pass_i) * 1.6)
		for s in range(1, segs + 1):
			var px := lerpf(x0, x1, float(s) / float(segs))
			var py := y_base + float(pass_i) * 1.4 + rng.randf_range(-1.8, 1.8)
			canvas.draw_line(prev, Vector2(px, py), col, 2.0 if pass_i == 0 else 1.1)
			prev = Vector2(px, py)
	# Hand-drawn scribble chevron at left margin
	var cy := rect.position.y + rect.size.y * 0.48
	var cx := rect.position.x - 16.0 + rng.randf_range(-1.0, 1.0)
	canvas.draw_line(Vector2(cx - 5.0, cy - 5.0), Vector2(cx + 3.0, cy), col, 2.1)
	canvas.draw_line(Vector2(cx + 3.0, cy), Vector2(cx - 5.0, cy + 5.0), col, 2.1)


static func draw_boiling_oval(canvas: Control, rect: Rect2, boil_frame: int, col: Color) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7331 + boil_frame * 41 + int(rect.position.x)
	var center := rect.position + rect.size * 0.5
	var rx := rect.size.x * 0.52
	var ry := rect.size.y * 0.58
	for pass_i in range(2):
		var steps := 18
		var prev := Vector2.ZERO
		for s in range(steps + 1):
			var ang := (TAU * float(s)) / float(steps) + float(pass_i) * 0.2
			var pt := center + Vector2(cos(ang) * rx + rng.randf_range(-1.8, 1.8), sin(ang) * ry + rng.randf_range(-1.4, 1.4))
			if s > 0:
				canvas.draw_line(prev, pt, col, 1.9 if pass_i == 0 else 1.1)
			prev = pt


static func draw_sketch_slider(canvas: Control, rect: Rect2, ratio: float, boil_frame: int, is_hot: bool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2089 + boil_frame * 29 + int(rect.position.y) * 13
	var r := clampf(ratio, 0.0, 1.0)
	var x0 := rect.position.x + 6.0
	var x1 := rect.position.x + rect.size.x - 6.0
	var cy := rect.position.y + rect.size.y * 0.52
	var track_col := Color(0.62, 0.59, 0.52, 0.72)
	var fill_col := Color(0.96, 0.28, 0.20, 0.96) if is_hot else Color(0.93, 0.89, 0.78, 0.94)

	# Wobbly double-pass hand-sketched baseline
	var segs := 12
	var prev := Vector2(x0, cy)
	for s in range(1, segs + 1):
		var nx := lerpf(x0, x1, float(s) / float(segs))
		var ny := cy + rng.randf_range(-1.4, 1.4)
		canvas.draw_line(prev, Vector2(nx, ny), track_col, 1.6)
		prev = Vector2(nx, ny)

	# Hand-scratched diagonal tally slashes (////////|-----)
	var ticks := 16
	var active_ticks := int(roundf(r * float(ticks)))
	for ti in range(ticks + 1):
		var tx := lerpf(x0, x1, float(ti) / float(ticks)) + rng.randf_range(-0.8, 0.8)
		var lit := ti <= active_ticks
		var h_half := 7.5 if lit else 3.5
		var c := fill_col if lit else Color(0.48, 0.46, 0.42, 0.48)
		canvas.draw_line(Vector2(tx - 2.5, cy + h_half), Vector2(tx + 2.5, cy - h_half), c, 2.1 if lit else 1.2)

	# Bold hand-drawn X-scratch thumb marker
	var thumb_x := lerpf(x0, x1, r)
	var thumb_col := Color(1.0, 0.82, 0.38, 1.0) if is_hot else fill_col
	canvas.draw_line(Vector2(thumb_x - 4.5, cy - 10.0), Vector2(thumb_x + 4.5, cy + 10.0), thumb_col, 2.4)
	canvas.draw_line(Vector2(thumb_x + 4.5, cy - 10.0), Vector2(thumb_x - 4.5, cy + 10.0), thumb_col, 2.4)


static func draw_ink_smudge(canvas: Control, rect: Rect2, boil_frame: int, alpha: float = 0.74) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6151 + boil_frame * 19
	for i in range(4):
		var pad_x := rng.randf_range(-10.0, 8.0)
		var pad_y := float(i - 1) * 3.2
		var r := Rect2(rect.position.x + pad_x, rect.position.y + pad_y, rect.size.x - pad_x * 2.0, rect.size.y * 0.85)
		canvas.draw_rect(r, Color(0.02, 0.02, 0.03, alpha * 0.34), true)
