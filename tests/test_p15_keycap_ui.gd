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
	var hud := (load("res://scenes/ui/hud.tscn") as PackedScene).instantiate() as HudController
	root.add_child(hud)
	hud._on_mode_changed(&"WALKING")
	t.assert_true(hud._micro_hint.text.contains("[E / "), "Keyboard HUD keeps its mouse shortcut")
	devices._set_device(true, 1)
	t.assert_eq(keycaps.label_for(&"interact", "E"), "A", "The same action becomes a gamepad button")
	var glyphs: Array[Node] = keycaps.find_children("*", "Label", true, false)
	t.assert_true(glyphs.any(func(node: Node) -> bool: return (node as Label).text == "A"), "Device switch rebuilds the rendered badge")
	t.assert_eq(keycaps.label_for(&"ui_cancel", "ESC"), "B", "Back resolves to the controller button")
	t.assert_true(hud._micro_hint.text.begins_with("[A]") and hud._micro_hint.text.contains("[LB]"),
		"Device changes swap the walking HUD hints on screen")
	hud._on_mode_changed(&"CRT_FOCUS")
	t.assert_true(hud._micro_hint.text.contains("[RB]") and hud._micro_hint.text.contains("[B]"),
		"CRT hints show the next-channel and back buttons")
	devices._set_device(false, -1)
	hud.queue_free()
	keycaps.queue_free()
	await process_frame
	quit(t.finish("test_p15_keycap_ui"))
