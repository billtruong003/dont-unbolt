extends SceneTree

const MIGRATED_SCRIPTS: Array[String] = [
	"door_controller", "evidence_shelf_3d", "main_menu", "event_director",
	"ftue_phone", "ending_screen", "hud_controller", "status_led_panel",
]


func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var loc := root.get_node("Loc")
	var original: StringName = loc.lang
	var keys_checked: int = 0
	for catalog: Dictionary in [LocData.STRINGS, LocStoryData.STRINGS]:
		for key: StringName in catalog:
			var text: Dictionary = catalog[key]
			t.assert_true(not str(text.get(&"vi", "")).strip_edges().is_empty() and not str(text.get(&"en", "")).strip_edges().is_empty(),
				"%s has both VI and EN translations" % key)
			keys_checked += 1
	var localized_call := RegEx.create_from_string('_t\\(&"([A-Z0-9_]+)"\\)')
	var hardcoded_vietnamese := RegEx.create_from_string('[À-ỹ]')
	for script: String in MIGRATED_SCRIPTS:
		var source: String = FileAccess.get_file_as_string("res://scripts/%s.gd" % script)
		t.assert_true(not source.is_empty() and not source.contains("tr_pair(") and hardcoded_vietnamese.search(source) == null,
			"%s uses catalog keys for migrated dialogue and labels" % script)
		for result: RegExMatch in localized_call.search_all(source):
			var key := StringName(result.get_string(1))
			t.assert_true(LocData.STRINGS.has(key) or LocStoryData.STRINGS.has(key), "%s uses known key %s" % [script, key])
	var prefab_prompt := RegEx.create_from_string('prompt_text = "([^"]+)"')
	var prompts_checked: int = 0
	for path: String in ResourceLoader.list_directory("res://scenes/prefabs"):
		if not path.ends_with(".tscn"):
			continue
		var source: String = FileAccess.get_file_as_string("res://scenes/prefabs/" + path)
		for result: RegExMatch in prefab_prompt.search_all(source):
			var key := StringName(result.get_string(1))
			t.assert_true(LocData.STRINGS.has(key), "%s prompt uses catalog key %s" % [path, key])
			prompts_checked += 1
	t.assert_eq(prompts_checked, 20, "All seven prefabs and their 20 prompts are covered")
	var hud := (load("res://scenes/ui/hud.tscn") as PackedScene).instantiate() as HudController
	root.add_child(hud)
	loc.set_lang(&"vi")
	t.assert_true(hud._localized_prompt("PROMPT_BOOTH").contains("phòng trực"), "VI prefab prompt resolves naturally")
	loc.set_lang(&"en")
	t.assert_eq(hud._localized_prompt("PROMPT_BOOTH"), "[E] Return to the guard booth", "EN prefab prompt resolves naturally")
	t.assert_eq(hud._localized_prompt("[E] Uống Trà Đá (1/2)"), "[E] Drink iced tea (1/2)", "Existing dynamic desk prompt preserves its resource count in EN")
	loc.set_lang(original)
	hud.queue_free()
	await process_frame
	print("LOCALIZATION_SWEEP_1: %d bilingual catalog entries, %d localized prefab prompts" % [keys_checked, prompts_checked])
	quit(t.finish("test_p13_localization_sweep1"))
