class_name WristwatchOverlay
extends Control

var is_held: bool = false
var slide_progress: float = 0.0
var anomaly_nearby: bool = false

var _time_label: Label = null
var _header_label: Label = null
var _ghost_label: Label = null
var _flicker_t: float = 0.0
var _lcd_alpha: float = 1.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(280.0, 220.0)
	size = Vector2(280.0, 220.0)

	_header_label = Label.new()
	_header_label.position = Vector2(68.0, 48.0)
	_header_label.size = Vector2(144.0, 18.0)
	_header_label.add_theme_font_size_override("font_size", 11)
	_header_label.add_theme_color_override("font_color", Color(0.06, 0.16, 0.13, 0.92))
	var loc := get_node_or_null("/root/Loc")
	_header_label.text = str(loc.t(&"WATCH_HEADER")) if loc != null else "NIGHT · FRI     ((•))"
	var eb := get_node_or_null("/root/EventBus")
	if eb != null and eb.has_signal("locale_changed"):
		eb.locale_changed.connect(func(_l: StringName) -> void:
			if is_instance_valid(_header_label) and loc != null:
				_header_label.text = str(loc.t(&"WATCH_HEADER"))
		)
	add_child(_header_label)

	_ghost_label = Label.new()
	_ghost_label.position = Vector2(64.0, 68.0)
	_ghost_label.size = Vector2(152.0, 38.0)
	_ghost_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ghost_label.add_theme_font_size_override("font_size", 25)
	_ghost_label.add_theme_color_override("font_color", Color(0.05, 0.14, 0.11, 0.11))
	_ghost_label.text = "88:88 AM"
	add_child(_ghost_label)

	_time_label = Label.new()
	_time_label.position = Vector2(64.0, 68.0)
	_time_label.size = Vector2(152.0, 38.0)
	_time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_time_label.add_theme_font_size_override("font_size", 25)
	_time_label.add_theme_color_override("font_color", Color(0.04, 0.13, 0.10, 0.96))
	_time_label.text = "12:00 AM"
	add_child(_time_label)
	visible = false


func set_peek_held(held: bool) -> void:
	if is_held == held:
		return
	is_held = held
	if is_held:
		visible = true
		var audio := get_node_or_null("/root/AudioSynth")
		if audio != null and audio.clips.has(&"watch_beep"):
			audio.play_sfx(&"watch_beep", -10.0)


func get_displayed_time() -> String:
	return _time_label.text if _time_label != null else ""


func is_el_flickering() -> bool:
	var gs := get_node_or_null("/root/GameState")
	var late := gs != null and float(gs.in_game_hours) >= 4.0 and float(gs.in_game_hours) < 5.2
	return late or anomaly_nearby


func _process(delta: float) -> void:
	_flicker_t += delta
	var target := 1.0 if is_held else 0.0
	slide_progress = move_toward(slide_progress, target, delta * 6.5)
	if slide_progress <= 0.001 and not is_held:
		visible = false
		return

	visible = true
	var parent_h: float = get_parent_area_size().y if get_parent() is Control else 720.0
	var eased := 1.0 - pow(1.0 - slide_progress, 3.0)
	position = Vector2(44.0, lerpf(parent_h + 24.0, parent_h - 224.0, eased))

	var gs := get_node_or_null("/root/GameState")
	if gs != null and _time_label != null:
		_time_label.text = gs.get_formatted_clock()

	if is_el_flickering():
		var w := sin(_flicker_t * 27.0) + 0.5 * sin(_flicker_t * 53.0)
		_lcd_alpha = 0.54 if w < -0.75 else 0.98
	else:
		_lcd_alpha = 1.0
	queue_redraw()


func _draw() -> void:
	# Guard dark-navy uniform sleeve & wrist
	draw_rect(Rect2(74.0, 148.0, 132.0, 80.0), Color(0.09, 0.13, 0.20, 0.98))
	draw_rect(Rect2(82.0, 132.0, 116.0, 22.0), Color(0.66, 0.54, 0.44, 0.96))

	# Black resin F-91W strap
	draw_rect(Rect2(96.0, 4.0, 88.0, 26.0), Color(0.09, 0.10, 0.12, 0.98))
	draw_rect(Rect2(96.0, 126.0, 88.0, 36.0), Color(0.09, 0.10, 0.12, 0.98))
	for rib in [10.0, 18.0, 136.0, 146.0]:
		draw_line(Vector2(98.0, rib), Vector2(182.0, rib), Color(0.16, 0.18, 0.22), 2.0)

	# Side pushers
	draw_rect(Rect2(36.0, 48.0, 8.0, 14.0), Color(0.55, 0.58, 0.62))
	draw_rect(Rect2(36.0, 92.0, 8.0, 14.0), Color(0.55, 0.58, 0.62))
	draw_rect(Rect2(236.0, 74.0, 8.0, 16.0), Color(0.55, 0.58, 0.62))

	# Outer octagonal Casio resin bezel + classic blue pinstripe
	draw_rect(Rect2(42.0, 22.0, 196.0, 110.0), Color(0.11, 0.12, 0.14, 0.99))
	draw_rect(Rect2(48.0, 28.0, 184.0, 98.0), Color(0.18, 0.42, 0.72, 0.90), false, 2.0)

	# Recessed EL Teal-Green Illuminated LCD
	var el_col := Color(0.36 * _lcd_alpha, 0.88 * _lcd_alpha, 0.70 * _lcd_alpha, 0.96)
	draw_rect(Rect2(58.0, 42.0, 164.0, 70.0), Color(0.06, 0.15, 0.13, 0.98))
	draw_rect(Rect2(60.0, 44.0, 160.0, 66.0), el_col)
	draw_rect(Rect2(58.0, 42.0, 164.0, 70.0), Color(0.05, 0.08, 0.07, 0.95), false, 2.0)
