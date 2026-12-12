extends SceneTree


func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var output: Array = []
	var audit_path := ProjectSettings.globalize_path("res://tools/audit_loc_keys.py")
	var exit_code := OS.execute("python", PackedStringArray([audit_path, "--check"]), output, true)
	t.assert_eq(exit_code, 0, "All localization definitions have references and a single source: %s" % str(output))

	var loc := root.get_node("Loc")
	var original: StringName = loc.lang
	var hud := (load("res://scenes/ui/hud.tscn") as PackedScene).instantiate() as HudController
	root.add_child(hud)
	var bus := root.get_node("EventBus")
	loc.set_lang(&"vi")
	VisualVoiceBox.testimony_log.clear()
	var minh: NpcProfile = NpcCatalog.get_all_npcs()[5]
	var lore: Array = LocStoryData.POST_OPEN_VOICE[minh.npc_id]
	t.assert_eq(lore[0], &"LORE_MINH", "Minh's admission unlocks his own testimony")
	var vietnamese_lines: String = str(loc.t(&"DOOR_THANK_MINH")) + "
" + str(lore[1])
	hud.voice_box.enqueue_voice(minh.display_name, vietnamese_lines, VisualVoiceBox.P0_CRITICAL)
	bus.door_choices_changed.emit(true, loc.t(&"DOOR_ACCEPT"), loc.t(&"DOOR_REJECT"))
	loc.set_lang(&"en")
	var english_lines: String = str(loc.t(&"DOOR_THANK_MINH")) + "
" + str(lore[2])
	t.assert_eq(hud.voice_box.current_full_text, english_lines, "Live language changes preserve and translate active testimony")
	t.assert_eq(VisualVoiceBox.testimony_log.back()["text"], english_lines, "Stored testimony follows the language")
	t.assert_true(hud.voice_box._choice_label.text.contains(str(loc.t(&"DOOR_ACCEPT"))), "Cached door choice follows the language")
	t.assert_eq(loc.t(&"GUARD_SPEAKER"), loc.t(&"SPEAKER_GUARD"), "GameState's legacy speaker uses the canonical translation")
	t.assert_eq(loc.t(&"PAUSE_MENU"), loc.t(&"ENDING_MENU"), "Both screens use the same menu wording")
	t.assert_eq(hud._localized_prompt("[E] Uống Trà Đá (1/2)"), "[E] Drink iced tea (1/2)", "Legacy prompts preserve their dynamic count")
	hud.queue_free()
	await process_frame
	loc.set_lang(original)
	quit(t.finish("test_p19_loc_keys"))
