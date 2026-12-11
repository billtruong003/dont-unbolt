extends SceneTree


func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var gs := root.get_node("GameState")
	var loc := root.get_node("Loc")
	var eb := root.get_node("EventBus")

	# 1. Artist WYSIWYG Default Night Environment & EditorNightPreview check
	var def_env_path := str(ProjectSettings.get_setting("rendering/environment/defaults/default_environment", ""))
	t.assert_eq(def_env_path, "res://environments/night_psx_env.tres", "Project default_environment is night_psx_env.tres for Artist WYSIWYG")
	var env_res := load(def_env_path) as Environment
	t.assert_true(env_res != null and env_res.fog_enabled, "night_psx_env.tres loads cleanly with dark night fog")

	var dummy_root := Node3D.new()
	var fake_hlight := OmniLight3D.new()
	fake_hlight.name = "HLight_BlenderPreview01"
	dummy_root.add_child(fake_hlight)
	var ed_prev := EditorNightPreview.new()
	dummy_root.add_child(ed_prev)
	var touched := ed_prev.refresh_editor_wysiwyg(dummy_root)
	t.assert_true(touched >= 1 and not fake_hlight.visible, "EditorNightPreview hides duplicate Blender HLight_* preview lights")
	dummy_root.free()

	# 2. Live VI <-> EN Localization Hot-Swap
	var locale_events: Array[StringName] = []
	eb.locale_changed.connect(func(l: StringName) -> void: locale_events.append(l))
	loc.set_lang(&"vi")
	t.assert_eq(loc.t(&"GAME_TITLE"), "ĐỪNG MỞ CỬA CHO CHÚNG", "VI title matches")
	loc.set_lang(&"en")
	t.assert_eq(loc.t(&"GAME_TITLE"), "DON'T UNBOLT", "EN title live hot-swaps")
	t.assert_true(loc.t(&"RULE_CH2_SHADOW").contains("PHANTOM"), "Story rules localized in EN")
	t.assert_true(locale_events.has(&"en"), "EventBus.locale_changed emitted on language switch")

	# 3. 3-Tier Difficulty Curve (Easy / Normal / Hard) & Sawtooth Hourly Tension
	gs.set_difficulty(&"easy")
	gs.start_shift(&"standard", 2026)
	gs.advance_time(60.0)
	var wake_easy: float = gs.wakefulness

	gs.set_difficulty(&"hard")
	gs.start_shift(&"standard", 2026)
	gs.advance_time(60.0)
	var wake_hard: float = gs.wakefulness
	t.assert_true(wake_easy > wake_hard + 4.5, "Easy difficulty drains significantly less wakefulness than Hard")

	# Easy mode prevents simultaneous DP1 + DP2 double-fault!
	gs.set_difficulty(&"easy")
	var dm := DefenseManager.new()
	root.add_child(dm)
	dm.init_seed(42)
	dm.trip_dp(&"dp1")
	dm.step(500.0)
	t.assert_true(dm.dp2_on and dm.dp2_durability >= 0.09, "Easy mode prevents simultaneous DP2 burnout while DP1 is already down")
	dm.free()

	# Sawtooth Hourly Tension Curve: 3:30 AM eerie trough < 2:30 AM and < 5:00 AM climax!
	var t_230: float = gs.get_hourly_tension_mult(2.5)
	var t_330: float = gs.get_hourly_tension_mult(3.33)
	var t_500: float = gs.get_hourly_tension_mult(5.0)
	t.assert_true(t_330 < t_230 and t_500 > t_230, "Sawtooth tension dips at 3:33 AM eerie trough and peaks at 5:00 AM")

	# Restore clean defaults in user://toadoam_save.cfg
	gs.shift_active = false
	gs.set_difficulty(&"normal")
	loc.set_lang(&"vi")

	quit(t.finish("test_p8_loc_diff"))
