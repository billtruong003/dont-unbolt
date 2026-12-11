extends SceneTree

const BadgeScript = preload("res://scripts/keycap_prompt_ui.gd")


func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var devices := root.get_node("InputDeviceManager")
	var keycaps := BadgeScript.new()
	root.add_child(keycaps)
	keycaps.set_prompt("[E] Inspect")
	t.assert_eq(keycaps.label_for(&"interact", "E"), "E", "Keyboard interaction shows its current key")
	devices._set_device(true, 1)
	t.assert_eq(keycaps.label_for(&"interact", "E"), "A", "The same action becomes a gamepad button")
	var glyphs: Array[Node] = keycaps.find_children("*", "Label", true, false)
	t.assert_true(glyphs.any(func(node: Node) -> bool: return (node as Label).text == "A"), "Device switch rebuilds the rendered badge")
	t.assert_eq(keycaps.label_for(&"ui_cancel", "ESC"), "B", "Back resolves to the controller button")
	devices._set_device(false, -1)
	keycaps.queue_free()
	await process_frame
	quit(t.finish("test_p15_keycap_ui"))
