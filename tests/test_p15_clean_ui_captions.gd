extends SceneTree


func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var gs := root.get_node("GameState")
	var loc := root.get_node("Loc")
	var bus := root.get_node("EventBus")
	var audio := root.get_node("AudioSynth")
	var save_captions: bool = gs.user_sfx_captions
	var save_prompts: bool = gs.user_show_prompts
	var save_size: int = gs.user_subtitle_size
	gs.start_shift(&"standard", 15006)
	gs.user_sfx_captions = true
	var hud := (load("res://scenes/ui/hud.tscn") as PackedScene).instantiate() as HudController
	root.add_child(hud)
	bus.door_choices_changed.emit(true, loc.t(&"DOOR_ACCEPT"), loc.t(&"DOOR_REJECT"))
	var lines: String = hud.voice_box._choice_label.text
	t.assert_true(lines.get_slice_count("\n") == 2 and not lines.contains(">>") and not lines.contains("//"), "Door choices use separate lines without decorative symbols")
	audio.play_sfx(&"door_knock")
	t.assert_true(hud._sound_captions.visible and hud._sound_captions._label.text == loc.t(&"SFX_CAPTION_KNOCK"), "A real sound call reaches the localized caption widget")
	gs.user_show_prompts = false
	hud.set_interact_prompt("PROMPT_FLASHLIGHT", 0.0)
	t.assert_true(not hud._keycap_prompt.visible, "Interaction prompt toggle hides the text")
	gs.user_subtitle_size = 22
	hud._apply_subtitle_style()
	t.assert_eq(hud.voice_box._text_label.get_theme_font_size("normal_font_size"), 22, "Subtitle style tracks the chosen size")
	gs.user_sfx_captions = false
	hud._sound_captions._process(0.1)
	t.assert_true(not hud._sound_captions.visible, "Disabling captions dismisses the displayed sound")
	gs.user_sfx_captions = save_captions
	gs.user_show_prompts = save_prompts
	gs.user_subtitle_size = save_size
	gs.shift_active = false
	hud.queue_free()
	await process_frame
	quit(t.finish("test_p15_clean_ui_captions"))
