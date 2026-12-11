class_name KeycapPromptUi
extends HBoxContainer

const KeyboardActions := {
	"E": &"interact", "R": &"reject_visitor", "F": &"flashlight", "TAB": &"watch_view",
	"ESC": &"ui_cancel", "H": &"manual_open", "SPACE": &"stand_toggle",
}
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
	var use_pad: bool = devices != null and devices.is_gamepad
	var pad_name: String = Input.get_joy_name(devices.gamepad_id).to_lower() if use_pad and devices.gamepad_id >= 0 else ""
	var family: Dictionary = PlayStation if "dual" in pad_name or "playstation" in pad_name else Xbox
	for binding: InputEvent in InputMap.action_get_events(action):
		if use_pad and binding is InputEventJoypadButton:
			return str(family.get((binding as InputEventJoypadButton).button_index, fallback))
		if not use_pad and binding is InputEventKey:
			var physical: Key = (binding as InputEventKey).physical_keycode
			if physical != 0:
				return OS.get_keycode_string(physical).to_upper()
	return fallback


func _add_label(container: Container, value: String, in_cap: bool) -> void:
	if value.is_empty():
		return
	var label := Label.new()
	label.text = value
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	SketchUi.style_retro_label(label, 14 if in_cap else 15, Color(0.97, 0.91, 0.76), 1 if in_cap else 4)
	container.add_child(label)
