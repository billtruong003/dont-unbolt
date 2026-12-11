extends SceneTree

const ManagerScript = preload("res://autoload/InputDeviceManager.gd")


func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var device := root.get_node("InputDeviceManager")
	var actions: Array[StringName] = [&"move_forward", &"move_back", &"move_left", &"move_right", &"interact", &"reject_visitor", &"flashlight", &"sprint", &"watch_view", &"stand_toggle", &"channel_next", &"tune_left", &"tune_right", &"manual_open", &"ui_cancel", &"ui_accept"]
	for action: StringName in actions:
		var mapped: bool = InputMap.action_get_events(action).any(func(event: InputEvent) -> bool: return event is InputEventJoypadButton or event is InputEventJoypadMotion)
		t.assert_true(mapped, "%s has a gamepad binding" % action)
	t.assert_eq(ManagerScript.radial_stick(Vector2(0.14, 0.10)), Vector2.ZERO, "Stick noise inside the radial deadzone is ignored")
	var diagonal: Vector2 = ManagerScript.radial_stick(Vector2(0.7, 0.7))
	t.assert_true(is_equal_approx(diagonal.x, diagonal.y) and diagonal.length() < 1.0, "Radial curve preserves direction and clamps magnitude")
	t.assert_true(ManagerScript.radial_stick(Vector2(0.5, 0.0), 1.7).length() < ManagerScript.radial_stick(Vector2(0.5, 0.0)).length(),
		"Exponential aim is less sensitive near center")
	var button := InputEventJoypadButton.new()
	button.device = 1
	button.button_index = JOY_BUTTON_A
	button.pressed = true
	device._input(button)
	t.assert_true(device.is_gamepad and device.gamepad_id == 1, "Joypad input switches the active device")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_E
	key.pressed = true
	device._input(key)
	t.assert_true(not device.is_gamepad, "Keyboard input restores keyboard mode")
	device._rumble(0.5, 0.5, 0.1)
	quit(t.finish("test_p15_gamepad"))
