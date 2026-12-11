extends Node

signal device_changed(is_gamepad: bool)

const EMULATED_DEVICE: int = -77
const STICK_DEADZONE: float = 0.20
const AIM_EXPONENT: float = 1.7
const AIM_RADIANS_PER_SECOND: float = 2.35

var is_gamepad: bool = false
var gamepad_id: int = -1
var _rumble_at: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.joy_connection_changed.connect(func(id: int, connected: bool) -> void:
		if id == gamepad_id and not connected:
			_set_device(false, -1)
	)
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.fear_changed.connect(func(value: float, _state: StringName) -> void:
			if value >= 75.0 and Time.get_ticks_msec() >= _rumble_at:
				_rumble_at = Time.get_ticks_msec() + 1750
				_rumble(0.16, clampf((value - 60.0) / 100.0, 0.12, 0.4), 0.28)
		)
		eb.jumpscare_requested.connect(func(_id: StringName, _fatal: bool) -> void: _rumble(0.58, 0.90, 0.38))


func _input(event: InputEvent) -> void:
	if event.device == EMULATED_DEVICE:
		return
	if event is InputEventJoypadMotion:
		if absf((event as InputEventJoypadMotion).axis_value) >= STICK_DEADZONE:
			_set_device(true, event.device)
	elif event is InputEventJoypadButton and event.is_pressed():
		_set_device(true, event.device)
	elif event is InputEventKey and event.is_pressed() or event is InputEventMouseButton and event.is_pressed():
		_set_device(false, -1)
	elif event is InputEventMouseMotion and (event as InputEventMouseMotion).relative.length() >= 2.0:
		_set_device(false, -1)
	if event is InputEventJoypadButton:
		_handle_gamepad_action(event)


func _set_device(using_gamepad: bool, id: int) -> void:
	var changed: bool = using_gamepad != is_gamepad or id != gamepad_id
	is_gamepad = using_gamepad
	gamepad_id = id
	if changed:
		device_changed.emit(is_gamepad)


func _handle_gamepad_action(event: InputEvent) -> void:
	if get_tree().paused:
		return
	var scene: Node = get_tree().current_scene
	if scene == null:
		return
	var player := scene.get_node_or_null("SubViewportContainer/SubViewport/Player") as PlayerController
	if player == null:
		return
	var ftue := scene.get_node_or_null("Systems/FtuePhone") as FtuePhone
	if event.is_action_pressed(&"interact") and (player.mode == &"PEEPHOLE" or (ftue != null and ftue.step == FtuePhone.Step.RINGING)):
		_send_key(KEY_E, true)
	elif event.is_action_pressed(&"reject_visitor"):
		_send_key(KEY_R, true)
	elif event.is_action_pressed(&"manual_open"):
		_send_key(KEY_H, true)
	elif event.is_action_pressed(&"watch_view") or event.is_action_released(&"watch_view"):
		_send_key(KEY_TAB, event.is_pressed())
	elif player.mode == &"CRT_FOCUS" and event.is_pressed():
		var radar := scene.get_node_or_null("SubViewportContainer/SubViewport/SafeRoom/CrtRig/RadarController") as RadarController
		if radar != null:
			if event.is_action_pressed(&"channel_next"):
				radar.set_channel(radar.active_channel % 4 + 1)
			elif event.is_action_pressed(&"tune_left") or event.is_action_pressed(&"tune_right"):
				radar.tune_frequency(-1.8 if event.is_action_pressed(&"tune_left") else 1.8)


func _send_key(code: Key, pressed: bool) -> void:
	var key := InputEventKey.new()
	key.device = EMULATED_DEVICE
	key.physical_keycode = code
	key.pressed = pressed
	Input.parse_input_event.call_deferred(key)


static func radial_stick(raw: Vector2, exponent: float = 1.0) -> Vector2:
	var length: float = raw.length()
	if length <= STICK_DEADZONE:
		return Vector2.ZERO
	var value: float = clampf((length - STICK_DEADZONE) / (1.0 - STICK_DEADZONE), 0.0, 1.0)
	return raw / length * pow(value, exponent)


func move_axis() -> Vector2:
	return radial_stick(_read_stick(JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y))


func aim_axis() -> Vector2:
	return radial_stick(_read_stick(JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y), AIM_EXPONENT)


func _read_stick(x: JoyAxis, y: JoyAxis) -> Vector2:
	if gamepad_id < 0:
		return Vector2.ZERO
	return Vector2(Input.get_joy_axis(gamepad_id, x), Input.get_joy_axis(gamepad_id, y))


func _rumble(weak: float, strong: float, duration: float) -> void:
	if is_gamepad and Input.get_connected_joypads().has(gamepad_id):
		Input.start_joy_vibration(gamepad_id, weak, strong, duration)
