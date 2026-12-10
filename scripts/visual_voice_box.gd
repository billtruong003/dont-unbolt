class_name VisualVoiceBox
extends VBoxContainer

const P0_CRITICAL: int = 0
const P1_STORY: int = 1
const P2_THOUGHT: int = 2
const CHAR_INTERVAL: float = 0.031

var current_speaker: String = ""
var current_full_text: String = ""
var current_priority: int = 99
var is_typing: bool = false
var choices_visible: bool = false

var _choice_bar: PanelContainer = null
var _choice_label: Label = null
var _voice_panel: PanelContainer = null
var _text_label: RichTextLabel = null

var _queue: Array[Dictionary] = []
var _visible_chars: int = 0
var _char_timer: float = 0.0
var _hold_timer: float = 0.0
var _blip_counter: int = 0
var _current_blip: StringName = &"blip_guard"
var _last_thought_text: String = ""
var _last_thought_ms: int = 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_END
	add_theme_constant_override("separation", 6)
	_build_ui()
	visible = false


func _build_ui() -> void:
	_choice_bar = PanelContainer.new()
	_choice_bar.name = "ChoiceBar"
	_choice_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cb_style := StyleBoxFlat.new()
	cb_style.bg_color = Color(0.05, 0.06, 0.08, 0.88)
	cb_style.border_width_top = 1
	cb_style.border_width_bottom = 1
	cb_style.border_color = Color(0.92, 0.74, 0.34, 0.65)
	cb_style.content_margin_left = 18.0
	cb_style.content_margin_right = 18.0
	cb_style.content_margin_top = 7.0
	cb_style.content_margin_bottom = 7.0
	_choice_bar.add_theme_stylebox_override("panel", cb_style)

	_choice_label = Label.new()
	_choice_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_choice_label.add_theme_font_size_override("font_size", 15)
	_choice_label.add_theme_color_override("font_color", Color(0.96, 0.84, 0.44))
	_choice_label.text = "▶ [E] Mở chốt cửa tiếp nhận          ▶ [R] Từ chối (\"Giờ này không mở cửa!\")"
	_choice_bar.add_child(_choice_label)
	_choice_bar.visible = false
	add_child(_choice_bar)

	_voice_panel = PanelContainer.new()
	_voice_panel.name = "VoicePanel"
	_voice_panel.custom_minimum_size = Vector2(760.0, 68.0)
	_voice_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vp_style := StyleBoxFlat.new()
	vp_style.bg_color = Color(0.025, 0.028, 0.038, 0.84)
	vp_style.border_width_top = 1
	vp_style.border_width_bottom = 1
	vp_style.border_color = Color(1.0, 1.0, 1.0, 0.14)
	vp_style.content_margin_left = 22.0
	vp_style.content_margin_right = 22.0
	vp_style.content_margin_top = 12.0
	vp_style.content_margin_bottom = 12.0
	_voice_panel.add_theme_stylebox_override("panel", vp_style)

	_text_label = RichTextLabel.new()
	_text_label.bbcode_enabled = true
	_text_label.fit_content = true
	_text_label.scroll_active = false
	_text_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text_label.add_theme_font_size_override("normal_font_size", 17)
	_text_label.add_theme_color_override("default_color", Color(0.93, 0.90, 0.84))
	_voice_panel.add_child(_text_label)
	add_child(_voice_panel)


func set_door_choices(show_flag: bool, accept_txt: String = "", reject_txt: String = "") -> void:
	choices_visible = show_flag
	if _choice_bar == null:
		return
	if show_flag:
		var a := accept_txt if not accept_txt.is_empty() else "[E] Mở chốt tiếp nhận"
		var r := reject_txt if not reject_txt.is_empty() else "[R] Từ chối (\"Giờ này không mở được!\")"
		_choice_label.text = "▶ %s          |          ▶ %s" % [a, r]
	_choice_bar.visible = show_flag
	if show_flag:
		visible = true


func enqueue_voice(speaker: String, text: String, priority: int = P2_THOUGHT, blip_kind: StringName = &"", hold_sec: float = 3.2) -> void:
	if text.strip_edges().is_empty():
		return
	var now_ms := Time.get_ticks_msec()
	if priority == P2_THOUGHT:
		if (_voice_panel != null and _voice_panel.visible) and current_priority < P2_THOUGHT:
			return
		if text == _last_thought_text and (now_ms - _last_thought_ms) < 2000:
			return
		_last_thought_text = text
		_last_thought_ms = now_ms

	var resolved_blip := blip_kind if not blip_kind.is_empty() else _infer_blip(speaker)
	var item := {
		"speaker": speaker,
		"text": text,
		"priority": priority,
		"blip": resolved_blip,
		"hold": maxf(1.2, hold_sec),
	}

	if not _voice_panel.visible or current_priority == 99 or priority < current_priority or (priority == P0_CRITICAL):
		if priority == P0_CRITICAL:
			_queue.clear()
		_start_item(item)
	elif priority <= P1_STORY:
		_queue.append(item)
	else:
		_start_item(item)


func advance_or_skip() -> bool:
	if not visible or not _voice_panel.visible:
		return false
	if is_typing:
		_visible_chars = _text_label.get_total_character_count()
		_text_label.visible_characters = -1
		is_typing = false
		return true
	if not _queue.is_empty():
		var nxt: Dictionary = _queue.pop_front()
		_start_item(nxt)
		return true
	if not choices_visible:
		_close_voice()
		return true
	return false


func _start_item(item: Dictionary) -> void:
	current_speaker = str(item["speaker"])
	current_full_text = str(item["text"])
	current_priority = int(item["priority"])
	_current_blip = item["blip"] as StringName
	_hold_timer = float(item["hold"])

	var bb := _format_bbcode(current_speaker, current_full_text)
	_text_label.text = bb
	_visible_chars = 0
	_text_label.visible_characters = 0
	_char_timer = 0.0
	_blip_counter = 0
	is_typing = true
	_voice_panel.visible = true
	visible = true


func _process(delta: float) -> void:
	if not visible or not _voice_panel.visible:
		return
	if is_typing:
		_char_timer -= delta
		while _char_timer <= 0.0 and is_typing:
			var total := _text_label.get_total_character_count()
			if _visible_chars >= total:
				_text_label.visible_characters = -1
				is_typing = false
				break
			_visible_chars += 1
			_text_label.visible_characters = _visible_chars
			var ch := current_full_text[mini(_visible_chars - 1, current_full_text.length() - 1)] if not current_full_text.is_empty() else " "
			if ch == "," or ch == ";":
				_char_timer += 0.12
			elif ch == "." or ch == "!" or ch == "?" or ch == "…":
				_char_timer += 0.24
			else:
				_char_timer += CHAR_INTERVAL
				if ch != " " and ch != "\n":
					_blip_counter += 1
					if _blip_counter % 2 == 1:
						_play_voice_blip()
	else:
		_hold_timer -= delta
		if _hold_timer <= 0.0:
			if not _queue.is_empty():
				var nxt: Dictionary = _queue.pop_front()
				_start_item(nxt)
			elif not choices_visible:
				_close_voice()


func _close_voice() -> void:
	is_typing = false
	current_priority = 99
	_voice_panel.visible = false
	if not choices_visible:
		visible = false


func _play_voice_blip() -> void:
	var audio := get_node_or_null("/root/AudioSynth")
	if audio == null:
		return
	if audio.clips.has(_current_blip):
		audio.play_sfx(_current_blip, -6.0)
	elif audio.clips.has(&"blip_guard"):
		audio.play_sfx(&"blip_guard", -6.0)


func _infer_blip(speaker: String) -> StringName:
	var s := speaker.to_lower()
	if s.is_empty() or s.contains("bảo vệ"):
		return &"blip_guard"
	if s.contains("dì năm") or s.contains("chị lan"):
		return &"blip_female"
	if s.contains("lạ") or s.contains("???") or s.contains("âm"):
		return &"blip_anomaly"
	return &"blip_male"


func _format_bbcode(speaker: String, text: String) -> String:
	if speaker.is_empty() or speaker == "Bảo Vệ":
		return "[color=#ECE6D8]%s[/color]" % text
	if speaker.contains("???") or speaker.contains("Giọng Lạ"):
		return "[color=#E07676]%s: \"%s\"[/color]" % [speaker, text]
	return "[color=#F2C15E]%s:[/color] [color=#F5F2EA]\"%s\"[/color]" % [speaker, text]
