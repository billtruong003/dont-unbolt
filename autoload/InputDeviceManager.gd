extends Node

signal device_changed(is_gamepad: bool)

const STICK_DEADZONE: float = 0.20
const AIM_EXPONENT: float = 1.7
const AIM_RADIANS_PER_SECOND: float = 2.35
const SETTINGS_PATH := "user://settings.cfg"
const REMAPPABLE: Array[StringName] = [&"interact", &"reject_visitor", &"flashlight", &"sprint", &"watch_view", &"manual_open"]

var is_gamepad: bool = false
var gamepad_id: int = -1
var _rumble_at: int = 0
var invert_y: bool = false
var sprint_toggle: bool = false
var watch_toggle: bool = false
var aim_sensitivity: float = 1.0
var _watch_latched: bool = false
var _sprint_latched: bool = false
var _key_overrides: Dictionary = {}
var _shift_scene: Node = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_controls(SETTINGS_PATH)
	get_tree().node_added.connect(_register_gameplay_scene)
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
	if event is InputEventJoypadMotion:
		if absf((event as InputEventJoypadMotion).axis_value) >= STICK_DEADZONE:
			_set_device(true, event.device)
	elif event is InputEventJoypadButton and event.is_pressed():
		_set_device(true, event.device)
	elif event is InputEventKey and event.is_pressed() or event is InputEventMouseButton and event.is_pressed():
		_set_device(false, -1)
	elif event is InputEventMouseMotion and (event as InputEventMouseMotion).relative.length() >= 2.0:
		_set_device(false, -1)
	if is_instance_valid(_shift_scene) and not get_tree().paused and _route_gameplay_action(event):
		get_viewport().set_input_as_handled()


func _set_device(using_gamepad: bool, id: int) -> void:
	var changed: bool = using_gamepad != is_gamepad or id != gamepad_id
	is_gamepad = using_gamepad
	gamepad_id = id
	if changed:
		device_changed.emit(is_gamepad)


func _register_gameplay_scene(node: Node) -> void:
	if node.scene_file_path == "res://scenes/apartment_shift.tscn":
		_shift_scene = node
		node.set_process_input.call_deferred(false)


func _route_gameplay_action(event: InputEvent) -> bool:
	var gs := get_node_or_null("/root/GameState")
	if gs == null or not gs.shift_active:
		return false
	var root_view := _shift_scene.get_node_or_null("SubViewportContainer/SubViewport")
	var player := root_view.get_node_or_null("Player") as PlayerController if root_view != null else null
	if player == null or player.mode in [&"INSPECT", &"JUMPSCARE", &"COLD_OPEN", &"DOOR_BLINK"]:
		return false
	if event.is_action_pressed(&"watch_view"):
		var audio := get_node_or_null("/root/AudioSynth")
		if audio != null:
			audio.play_sfx(&"watch_beep")
		return false
	var ftue := _shift_scene.get_node_or_null("Systems/FtuePhone") as FtuePhone
	var door := root_view.get_node_or_null("SafeRoom/IronDoor") as DoorController
	var desk := root_view.get_node_or_null("SafeRoom/SecurityDesk") as DiegeticDesk
	if event.is_action_pressed(&"manual_open"):
		var note := _shift_scene.get_node_or_null("FxOverlay/NoteOverlay") as NoteOverlay
		if note != null:
			if note.visible and note.current_doc_kind == &"manual":
				note.close_doc()
			else:
				note.open_manual_page(false)
			return true
	if event.is_action_pressed(&"reject_visitor"):
		if door != null and not door.active_case.is_empty():
			door.reject_active_case()
		elif ftue != null and ftue.step == FtuePhone.Step.STEP_TUNE_CH1:
			ftue.skip_ftue(_shift_scene.get_node_or_null("Systems/TeaCigaretteController") as TeaCigaretteController, desk)
		return true
	if event.is_action_pressed(&"interact"):
		if ftue != null and ftue.step == FtuePhone.Step.RINGING:
			if desk != null:
				desk.set_phone_off_hook(true)
			ftue.answer_phone()
			return true
		if player.mode == &"PEEPHOLE" and door != null and not door.active_case.is_empty():
			door.accept_active_case(player)
			return true
	var radar := root_view.get_node_or_null("SafeRoom/CrtRig/RadarController") as RadarController
	return _route_tuner(event, radar) if radar != null else false


func _route_tuner(event: InputEvent, radar: RadarController) -> bool:
	for channel: int in range(1, 5):
		if event.is_action_pressed(StringName("channel_%d" % channel)):
			radar.set_channel(channel)
			return true
	if event.is_action_pressed(&"channel_next"):
		radar.set_channel(radar.active_channel % 4 + 1)
		return true
	var wheel := event as InputEventMouseButton
	if wheel != null and wheel.pressed:
		if wheel.button_index == MOUSE_BUTTON_WHEEL_UP or wheel.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			radar.tune_frequency(1.8 if wheel.button_index == MOUSE_BUTTON_WHEEL_UP else -1.8)
			return true
	var left: bool = event.is_action_pressed(&"tune_left") or event.is_action_pressed(&"ui_left") or event.is_action_pressed(&"move_left")
	var right: bool = event.is_action_pressed(&"tune_right") or event.is_action_pressed(&"ui_right") or event.is_action_pressed(&"move_right")
	if left != right:
		var player := _shift_scene.get_node_or_null("SubViewportContainer/SubViewport/Player") as PlayerController
		if player != null and player.mode == &"CRT_FOCUS":
			radar.tune_frequency(-1.8 if left else 1.8)
			return true
	return false


static func radial_stick(raw: Vector2, exponent: float = 1.0) -> Vector2:
	var length: float = raw.length()
	if length <= STICK_DEADZONE:
		return Vector2.ZERO
	var value: float = clampf((length - STICK_DEADZONE) / (1.0 - STICK_DEADZONE), 0.0, 1.0)
	return raw / length * pow(value, exponent)


func request_watch(pressed: bool) -> bool:
	if not watch_toggle:
		_watch_latched = pressed
	elif pressed:
		_watch_latched = not _watch_latched
	return _watch_latched


func toggle_sprint() -> void:
	if sprint_toggle:
		_sprint_latched = not _sprint_latched


func wants_sprint(held: bool) -> bool:
	return _sprint_latched if sprint_toggle else held


func remap_key(action: StringName, key: Key) -> bool:
	if not REMAPPABLE.has(action) or key in [KEY_NONE, KEY_ESCAPE]:
		return false
	var binding := InputEventKey.new()
	binding.physical_keycode = key
	for existing: StringName in REMAPPABLE:
		if existing != action and InputMap.action_has_event(existing, binding):
			return false
	for old: InputEvent in InputMap.action_get_events(action):
		if old is InputEventKey:
			InputMap.action_erase_event(action, old)
	InputMap.action_add_event(action, binding)
	_key_overrides[action] = int(key)
	device_changed.emit(is_gamepad)
	return true


func save_controls(path: String = SETTINGS_PATH) -> Error:
	var settings := ConfigFile.new()
	settings.load(path)
	settings.set_value("controls", "keys", _key_overrides)
	settings.set_value("controls", "invert_y", invert_y)
	settings.set_value("controls", "sprint_toggle", sprint_toggle)
	settings.set_value("controls", "watch_toggle", watch_toggle)
	settings.set_value("controls", "aim_sensitivity", aim_sensitivity)
	return settings.save(path)


func load_controls(path: String = SETTINGS_PATH) -> void:
	var settings := ConfigFile.new()
	if settings.load(path) != OK:
		return
	invert_y = bool(settings.get_value("controls", "invert_y", false))
	sprint_toggle = bool(settings.get_value("controls", "sprint_toggle", false))
	watch_toggle = bool(settings.get_value("controls", "watch_toggle", false))
	aim_sensitivity = clampf(float(settings.get_value("controls", "aim_sensitivity", 1.0)), 0.35, 2.5)
	var bindings: Variant = settings.get_value("controls", "keys", {})
	if bindings is Dictionary:
		for action: StringName in REMAPPABLE:
			if bindings.has(action):
				remap_key(action, int(bindings[action]) as Key)


func move_axis() -> Vector2:
	return radial_stick(_read_stick(JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y))


func aim_axis() -> Vector2:
	return radial_stick(_read_stick(JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y), AIM_EXPONENT) * aim_sensitivity


func _read_stick(x: JoyAxis, y: JoyAxis) -> Vector2:
	if gamepad_id < 0:
		return Vector2.ZERO
	return Vector2(Input.get_joy_axis(gamepad_id, x), Input.get_joy_axis(gamepad_id, y))


func _rumble(weak: float, strong: float, duration: float) -> void:
	if is_gamepad and Input.get_connected_joypads().has(gamepad_id):
		Input.start_joy_vibration(gamepad_id, weak, strong, duration)
