class_name KeycapPromptUi
extends HBoxContainer

const KeyboardActions := {
	"E": &"interact", "R": &"reject_visitor", "F": &"flashlight", "TAB": &"watch_view",
	"ESC": &"ui_cancel", "H": &"manual_open", "SPACE": &"stand_toggle",
}
const INPUT_FALLBACKS := {
	&"interact": "E", &"reject_visitor": "R", &"flashlight": "F", &"manual_open": "H",
	&"ui_cancel": "Esc", &"notebook_flip": "Q", &"tune_left": "A", &"tune_right": "D",
}
static var _input_fields := RegEx.create_from_string(r"\{([a-z_]+)\}")

const Xbox := {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_LEFT_STICK: "LS", JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_DPAD_UP: "↑", JOY_BUTTON_DPAD_DOWN: "↓", JOY_BUTTON_DPAD_LEFT: "←", JOY_BUTTON_DPAD_RIGHT: "→",
}
const PlayStation := {
	JOY_BUTTON_A: "×", JOY_BUTTON_B: "○", JOY_BUTTON_X: "□", JOY_BUTTON_Y: "△",
	JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_LEFT_SHOULDER: "L1", JOY_BUTTON_RIGHT_SHOULDER: "R1",
	JOY_BUTTON_DPAD_UP: "↑", JOY_BUTTON_DPAD_DOWN: "↓", JOY_BUTTON_DPAD_LEFT: "←", JOY_BUTTON_DPAD_RIGHT: "→",
}

var _prompt: String = ""
var _tokens := RegEx.create_from_string('\\[([^\\]]+)\\]')


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 6)
	var devices := get_node_or_null("/root/InputDeviceManager")
	if devices != null:
		devices.device_changed.connect(func(_using_gamepad: bool) -> void: _rebuild())


func set_prompt(text: String) -> void:
	if text != _prompt:
		_prompt = text
		_rebuild()


func _rebuild() -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	var cursor: int = 0
	for match_token: RegExMatch in _tokens.search_all(_prompt):
		_add_label(self, _prompt.substr(cursor, match_token.get_start() - cursor), false)
		var original: String = match_token.get_string(1)
		var key: String = original.get_slice(" ", original.get_slice_count(" ") - 1).to_upper()
		var action: StringName = KeyboardActions.get(key, &"")
		if action.is_empty():
			_add_label(self, match_token.get_string(), false)
		else:
			var panel := PanelContainer.new()
			var style := StyleBoxFlat.new()
			style.bg_color = Color(0.085, 0.081, 0.068, 0.92)
			style.border_color = Color(0.88, 0.77, 0.56, 0.86)
			style.set_border_width_all(1)
			style.set_content_margin_all(4.0)
			panel.add_theme_stylebox_override("panel", style)
			add_child(panel)
			var prefix: String = original.left(original.length() - key.length())
			_add_label(panel, prefix + label_for(action, key), true)
		cursor = match_token.get_end()
	_add_label(self, _prompt.substr(cursor), false)


func label_for(action: StringName, fallback: String) -> String:
	var devices := get_node_or_null("/root/InputDeviceManager")
	var using_pad: bool = devices != null and devices.is_gamepad
	return _binding_label(action, fallback, using_pad, int(devices.gamepad_id) if using_pad else -1)


static func resolve_bindings(text: String, context: Node) -> String:
	var devices := context.get_node_or_null("/root/InputDeviceManager")
	var using_pad: bool = devices != null and devices.is_gamepad
	var joy_id: int = devices.gamepad_id if using_pad else -1
	var result: String = text
	for field: RegExMatch in _input_fields.search_all(text):
		var action := StringName(field.get_string(1))
		if action == &"camera_channels":
			var keys: PackedStringArray = []
			for channel: int in range(1, 5):
				keys.append(_binding_label(StringName("channel_%d" % channel), str(channel), false, -1))
			var channels: String = "/".join(keys)
			if keys == PackedStringArray(["1", "2", "3", "4"]):
				channels = "1–4"
			if using_pad:
				channels = _binding_label(&"channel_next", "RB", true, joy_id)
			result = result.replace(field.get_string(), channels)
		elif INPUT_FALLBACKS.has(action) or InputMap.has_action(action):
			result = result.replace(field.get_string(), _binding_label(action, str(INPUT_FALLBACKS.get(action, action)), using_pad, joy_id))
	return result


static func _binding_label(action: StringName, fallback: String, using_pad: bool, joy_id: int) -> String:
	if not using_pad:
		if action == &"tune_left":
			action = &"move_left"
		elif action == &"tune_right":
			action = &"move_right"
	if not InputMap.has_action(action):
		return fallback
	var pad_name: String = Input.get_joy_name(joy_id).to_lower() if using_pad and joy_id >= 0 else ""
	var family: Dictionary = PlayStation if "dual" in pad_name or "playstation" in pad_name else Xbox
	for binding: InputEvent in InputMap.action_get_events(action):
		if using_pad and binding is InputEventJoypadButton:
			return str(family.get((binding as InputEventJoypadButton).button_index, fallback))
		if not using_pad and binding is InputEventKey:
			var key := binding as InputEventKey
			var code: Key = key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
			if code != KEY_NONE:
				return OS.get_keycode_string(code).to_upper()
	return fallback


func _add_label(container: Container, value: String, in_cap: bool) -> void:
	if value.is_empty():
		return
	var label := Label.new()
	label.text = value
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	SketchUi.style_retro_label(label, 14 if in_cap else 15, Color(0.97, 0.91, 0.76), 1 if in_cap else 4)
	container.add_child(label)
