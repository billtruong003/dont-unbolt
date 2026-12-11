extends SceneTree


func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var devices := root.get_node("InputDeviceManager")
	var old_key: Key = KEY_F
	for event: InputEvent in InputMap.action_get_events(&"flashlight"):
		if event is InputEventKey:
			old_key = (event as InputEventKey).physical_keycode
	var test_file := "user://test_p15_controls_%d.cfg" % OS.get_process_id()
	var old_invert: bool = devices.invert_y
	var old_sprint: bool = devices.sprint_toggle
	var old_watch: bool = devices.watch_toggle
	t.assert_true(devices.remap_key(&"flashlight", KEY_G), "Flashlight may bind to an unused key")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_G
	key.pressed = true
	t.assert_true(key.is_action_pressed(&"flashlight"), "The newly bound key resolves in the real InputMap")
	t.assert_true(not devices.remap_key(&"flashlight", KEY_ESCAPE), "Escape stays available for Back")
	devices.invert_y = true
	devices.sprint_toggle = true
	devices.watch_toggle = true
	t.assert_eq(devices.save_controls(test_file), OK, "Controls persist in a config file")
	devices.invert_y = false
	devices.sprint_toggle = false
	devices.watch_toggle = false
	devices.load_controls(test_file)
	t.assert_true(devices.invert_y and devices.sprint_toggle and devices.watch_toggle, "Reload restores all toggles")
	t.assert_true(devices.request_watch(true) and devices.request_watch(false), "Toggle watch ignores release")
	t.assert_true(not devices.request_watch(true), "A second press lowers the watch")
	devices.toggle_sprint()
	t.assert_true(devices.wants_sprint(false), "Toggle sprint persists after release")
	devices.toggle_sprint()
	devices.remap_key(&"flashlight", old_key)
	devices.invert_y = old_invert
	devices.sprint_toggle = old_sprint
	devices.watch_toggle = old_watch
	DirAccess.remove_absolute(test_file)
	quit(t.finish("test_p15_remap_options"))
