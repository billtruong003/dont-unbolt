class_name VisualVoiceBox
extends VBoxContainer

const P0_CRITICAL: int = 0
const P1_STORY: int = 1
const P2_THOUGHT: int = 2
const CHAR_INTERVAL: float = 0.029
const TESTIMONY_LOG_MAX: int = 12

static var testimony_log: Array[Dictionary] = []
static var _voice_translations: Dictionary = {&"vi": {}, &"en": {}}

var current_speaker: String = ""
var current_full_text: String = ""
var current_priority: int = 99
var is_typing: bool = false
var choices_visible: bool = false

var _choice_bar: Control = null
var _choice_label: Label = null
var _voice_panel: Control = null
var _text_label: RichTextLabel = null

var _queue: Array[Dictionary] = []
var _voice_language: StringName = &"vi"
var _visible_chars: int = 0
var _char_timer: float = 0.0
var _hold_timer: float = 0.0
var _blip_counter: int = 0
var _current_blip: StringName = &"blip_guard"
var _last_thought_text: String = ""
var _last_thought_ms: int = 0
var _boil_tick: float = 0.0
var _boil_frame: int = 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_END
	add_theme_constant_override("separation", 6)
	_build_ui()
	var loc := get_node_or_null("/root/Loc")
	if loc != null:
		_voice_language = loc.lang
	if _voice_translations[&"en"].is_empty():
		_build_voice_translations()
	visible = false
	var eb_s := get_node_or_null("/root/EventBus")
	if eb_s != null and eb_s.has_signal("shift_started"):
		eb_s.shift_started.connect(func(_m: StringName, _seed: int) -> void: testimony_log.clear())
		eb_s.locale_changed.connect(_refresh_voice_language)


func _build_ui() -> void:
	var f := SketchUi.get_retro_font()
	_choice_bar = Control.new()
	_choice_bar.name = "ChoiceBar"
	_choice_bar.custom_minimum_size = Vector2(760.0, 34.0)
	_choice_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_choice_bar.draw.connect(func() -> void:
		SketchUi.draw_ink_smudge(_choice_bar, Rect2(24, 2, _choice_bar.size.x - 48, 30), _boil_frame, 0.85)
		SketchUi.draw_boiling_underline(_choice_bar, Rect2(80, 4, _choice_bar.size.x - 160, 26), _boil_frame, Color(0.92, 0.28, 0.20, 0.78))
	)
	_choice_label = Label.new()
	_choice_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_choice_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_choice_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	SketchUi.style_retro_label(_choice_label, 15, Color(0.96, 0.84, 0.44), 5)
	_choice_bar.add_child(_choice_label)
	_choice_bar.visible = false
	add_child(_choice_bar)

	_voice_panel = MarginContainer.new()
	_voice_panel.name = "VoicePanel"
	_voice_panel.custom_minimum_size = Vector2(760.0, 64.0)
	_voice_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(_voice_panel as MarginContainer).add_theme_constant_override("margin_left", 24)
	(_voice_panel as MarginContainer).add_theme_constant_override("margin_right", 24)
	(_voice_panel as MarginContainer).add_theme_constant_override("margin_top", 10)
	(_voice_panel as MarginContainer).add_theme_constant_override("margin_bottom", 10)
	_voice_panel.draw.connect(func() -> void:
		SketchUi.draw_ink_smudge(_voice_panel, Rect2(8, 2, _voice_panel.size.x - 16, _voice_panel.size.y - 4), _boil_frame, 0.88)
	)

	_text_label = RichTextLabel.new()
	_text_label.bbcode_enabled = true
	_text_label.fit_content = true
	_text_label.scroll_active = false
	_text_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if f != null:
		_text_label.add_theme_font_override("normal_font", f)
	_text_label.add_theme_font_size_override("normal_font_size", 16)
	_text_label.add_theme_color_override("default_color", Color(0.93, 0.90, 0.82))
	_text_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.96))
	_text_label.add_theme_constant_override("outline_size", 5)
	_voice_panel.add_child(_text_label)
	add_child(_voice_panel)


func set_door_choices(show_flag: bool, accept_txt: String = "", reject_txt: String = "") -> void:
	choices_visible = show_flag
	if _choice_bar == null:
		return
	if show_flag:
		var a: String = accept_txt if not accept_txt.is_empty() else _t(&"DOOR_ACCEPT")
		var r: String = reject_txt if not reject_txt.is_empty() else _t(&"DOOR_REJECT")
		_choice_label.text = ">> %s        //        >> %s" % [a, r]
	_choice_bar.visible = show_flag
	if show_flag:
		visible = true


func enqueue_voice(speaker: String, text: String, priority: int = P2_THOUGHT, blip_kind: StringName = &"", hold_sec: float = 3.2) -> void:
	if text.strip_edges().is_empty():
		return
	speaker = _translate_voice(speaker)
	text = _translate_voice(text)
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
		"hold": maxf(4.2, hold_sec * 1.45),
	}
	if priority == P0_CRITICAL and _is_testimony(speaker):
		_record_testimony(speaker, text)

	if not _voice_panel.visible or current_priority == 99 or priority < current_priority or (priority == P0_CRITICAL):
		if priority == P0_CRITICAL:
			_keep_only_testimony_in_queue()
			_requeue_interrupted_testimony(text)
		_start_item(item)
	elif priority <= P1_STORY:
		_queue.append(item)
	else:
		_start_item(item)


func _build_voice_translations() -> void:
	for catalog: Dictionary in [LocData.STRINGS, LocStoryData.STRINGS]:
		for pair: Dictionary in catalog.values():
			_register_voice_pair(str(pair[&"vi"]), str(pair[&"en"]))
	for lines: Array in LocStoryData.POST_OPEN_VOICE.values():
		_register_voice_pair(str(lines[1]), str(lines[2]))
	for npc: NpcProfile in NpcCatalog.get_all_npcs():
		_register_voice_pair(npc.display_name, npc.display_name_en)
		for index: int in range(mini(npc.dialogue_variants.size(), npc.dialogue_variants_en.size())):
			_register_voice_pair(npc.dialogue_variants[index], npc.dialogue_variants_en[index])


func _register_voice_pair(vi_text: String, en_text: String) -> void:
	_voice_translations[&"en"].set(vi_text, en_text)
	_voice_translations[&"vi"].set(en_text, vi_text)


func _translate_voice(text: String) -> String:
	var translations: Dictionary = _voice_translations[_voice_language]
	if translations.has(text) or not text.contains("\n"):
		return str(translations.get(text, text))
	var lines := text.split("\n")
	for index: int in range(lines.size()):
		lines[index] = str(translations.get(lines[index], lines[index]))
	return "\n".join(lines)


func _refresh_voice_language(language: StringName) -> void:
	_voice_language = language
	for entries: Array[Dictionary] in [testimony_log, _queue]:
		for entry: Dictionary in entries:
			entry["speaker"] = _translate_voice(str(entry["speaker"]))
			entry["text"] = _translate_voice(str(entry["text"]))
	if _voice_panel.visible:
		current_speaker = _translate_voice(current_speaker)
		current_full_text = _translate_voice(current_full_text)
		_text_label.text = "[center]%s[/center]" % _format_bbcode(current_speaker, current_full_text)
		_text_label.visible_characters = _visible_chars if is_typing else -1


func _is_testimony(speaker: String) -> bool:
	var s := speaker.strip_edges().to_lower()
	return not (s.is_empty() or s == "bảo vệ" or s == "guard")


func _record_testimony(speaker: String, text: String) -> void:
	testimony_log.append({"speaker": speaker, "text": text})
	while testimony_log.size() > TESTIMONY_LOG_MAX:
		testimony_log.pop_front()


func _keep_only_testimony_in_queue() -> void:
	var kept: Array[Dictionary] = []
	for queued: Dictionary in _queue:
		if _is_testimony(str(queued["speaker"])):
			kept.append(queued)
	_queue = kept


func _requeue_interrupted_testimony(incoming_text: String) -> void:
	if not _voice_panel.visible or current_priority != P0_CRITICAL:
		return
	if not _is_testimony(current_speaker) or current_full_text == incoming_text:
		return
	_queue.push_front({
		"speaker": current_speaker,
		"text": current_full_text,
		"priority": P0_CRITICAL,
		"blip": _current_blip,
		"hold": maxf(_hold_timer, 4.2),
	})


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

	_text_label.text = "[center]%s[/center]" % _format_bbcode(current_speaker, current_full_text)
	_visible_chars = 0
	_text_label.visible_characters = 0
	_char_timer = 0.0
	_blip_counter = 0
	is_typing = true
	_voice_panel.visible = true
	visible = true


func _process(delta: float) -> void:
	if not visible:
		return
	_boil_tick += delta
	if _boil_tick >= 0.166:
		_boil_tick = 0.0
		_boil_frame = (_boil_frame + 1) % 32
		if _voice_panel != null and _voice_panel.visible:
			_voice_panel.queue_redraw()
		if _choice_bar != null and _choice_bar.visible:
			_choice_bar.queue_redraw()
	if not _voice_panel.visible:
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
				_char_timer += 0.11
			elif ch == "." or ch == "!" or ch == "?" or ch == "…":
				_char_timer += 0.22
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
	var clip: StringName = _current_blip if audio.clips.has(_current_blip) else &"blip_guard"
	audio.play_sfx_varied(clip, -1.5, 0.94, 1.06)


func _infer_blip(speaker: String) -> StringName:
	var s := speaker.to_lower()
	if s.is_empty() or s.contains("bảo vệ") or s.contains("guard"):
		return &"blip_guard"
	if s.contains("dì năm") or s.contains("auntie") or s == "chị lan" or s == "lan" or s == "ms. lan":
		return &"blip_female"
	if s.contains("lạ") or s.contains("???") or s.contains("âm") or s.contains("ch-0") or s.contains("dead") or s.contains("nghẹt"):
		return &"blip_anomaly"
	return &"blip_male"


func _t(key: StringName) -> String:
	var loc := get_node_or_null("/root/Loc")
	return str(loc.t(key)) if loc != null else String(key)


func _format_bbcode(speaker: String, text: String) -> String:
	if speaker.is_empty() or speaker == "Bảo Vệ" or speaker == "Guard":
		return "[color=#EBE4D3]%s[/color]" % text
	var s_low := speaker.to_lower()
	if s_low.contains("???") or s_low.contains("ch-0") or s_low.contains("dead") or s_low.contains("chết") or s_low.contains("nghẹt") or s_low.contains("waterlogged"):
		return "[color=#E86862]%s // \"%s\"[/color]" % [speaker, text]
	return "[color=#F2BE58]%s:[/color] [color=#F4EFE4]\"%s\"[/color]" % [speaker, text]
