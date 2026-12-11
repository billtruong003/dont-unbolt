extends SceneTree

const UI_SCRIPTS: Array[String] = ["keycap_prompt_ui", "sfx_captions_ui", "main_menu", "pause_menu"]
const KEYS_USED_BY_SETTINGS: Array[StringName] = [
	&"SET_CONTROLS", &"SET_INVERT_Y", &"SET_TOGGLE_SPRINT", &"SET_TOGGLE_WATCH",
	&"SET_PAD_SENS", &"SET_PRESS_KEY", &"SET_KEY_BUSY", &"SET_VIDEO", &"SET_FOV",
	&"SET_PSX_STRENGTH", &"SET_REDUCE_FLASH", &"SET_FULLSCREEN", &"SET_VSYNC",
	&"SET_FPS_CAP", &"SET_FPS_UNLIMITED", &"SET_ACCESSIBILITY", &"SET_SHOW_PROMPTS",
	&"SET_SUBTITLE_SIZE", &"SET_SUBTITLE_BG", &"SET_SFX_CAPTIONS",
	&"HUD_STAND", &"HUD_STAND_PAD", &"HUD_MANUAL_SUFFIX",
	&"HUD_HINT_SEATED", &"HUD_HINT_SEATED_PAD", &"HUD_HINT_CRT", &"HUD_HINT_CRT_PAD",
	&"HUD_HINT_WALK", &"HUD_HINT_WALK_PAD", &"HUD_HINT_PEEP", &"HUD_HINT_PEEP_PAD",
]


func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var gs := root.get_node("GameState")
	var loc := root.get_node("Loc")
	var events := root.get_node("AudioSynth")
	var input := root.get_node("InputDeviceManager")
	var original_lang: StringName = loc.lang
	var stored_captions: bool = gs.user_sfx_captions
	var keys: Array[StringName] = KEYS_USED_BY_SETTINGS.duplicate()
	for action: StringName in input.REMAPPABLE:
		keys.append(StringName("SET_CONTROL_%s" % action))
	for key: StringName in SfxCaptionsUi.CAPTIONS.values():
		keys.append(key)
	for key: StringName in keys:
		var translations: Dictionary = LocData.STRINGS.get(key, {})
		var vi: String = translations.get(&"vi", "")
		var en: String = translations.get(&"en", "")
		t.assert_true(not vi.is_empty() and not en.is_empty(),
			"No missing translation for %s" % key)
		if String(key).begins_with("HUD_"):
			var token := RegEx.create_from_string("\\{[a-z]+\\}")
			var vi_tokens := token.search_all(vi).map(func(hit: RegExMatch) -> String: return hit.get_string())
			var en_tokens := token.search_all(en).map(func(hit: RegExMatch) -> String: return hit.get_string())
			vi_tokens.sort()
			en_tokens.sort()
			t.assert_eq(vi_tokens, en_tokens, "VI/EN prompts share input placeholders for %s" % key)
	var viet := RegEx.create_from_string('(?=[À-ỹ])\\p{L}')
	for script: String in UI_SCRIPTS:
		var source: String = FileAccess.get_file_as_string("res://scripts/%s.gd" % script)
		t.assert_true(not source.is_empty() and not source.contains("tr_pair(") and viet.search(source) == null,
			"%s uses translations for player-facing text" % script)
	gs.start_shift(&"standard", 15007)
	gs.user_sfx_captions = true
	var caption := SfxCaptionsUi.new()
	root.add_child(caption)
	loc.set_lang(&"vi")
	events.play_sfx(&"phone_ring")
	t.assert_eq(caption._label.text, "Điện thoại reo", "Sound caption renders in Vietnamese")
	loc.set_lang(&"en")
	t.assert_eq(caption._label.text, "Phone rings", "The active sound caption hot-swaps to English")
	var bus := root.get_node("EventBus")
	var initial_connections: int = bus.locale_changed.get_connections().size()
	var holder := VBoxContainer.new()
	root.add_child(holder)
	MainMenu.mount_controls_button(holder)
	MainMenu.mount_video_button(holder)
	MainMenu.mount_accessibility_button(holder)
	loc.set_lang(&"vi")
	t.assert_eq(holder.get_node("ControlsOptions").text, loc.t(&"SET_CONTROLS"),
		"Mounted settings buttons update when the locale changes")
	holder.free()
	t.assert_eq(bus.locale_changed.get_connections().size(), initial_connections,
		"Leaving settings removes their locale connections")
	gs.user_sfx_captions = stored_captions
	gs.shift_active = false
	loc.set_lang(original_lang)
	caption.queue_free()
	await process_frame
	print("LOCALIZATION_SWEEP_3: %d settings, binding and sound caption keys" % keys.size())
	quit(t.finish("test_p15_localization_sweep3"))
