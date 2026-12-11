extends SceneTree

var _failed: int = 0
var _passed: int = 0
var _ended_id: StringName = &""


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("ASSERT FAILED: " + msg)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var gs := root.get_node_or_null("GameState")
	var eb := root.get_node_or_null("EventBus")
	var sd := root.get_node_or_null("ShaderDirector")
	_assert(gs != null and eb != null and sd != null, "Autoloads available")

	if eb != null:
		eb.shift_ended.connect(func(eid: StringName, _st: Dictionary) -> void:
			_ended_id = eid
		)

	# 1. Mount Watch3DController with real H15_DigitalWatch_90s.glb
	var w3d := Watch3DController.new()
	root.add_child(w3d)
	await process_frame
	_assert(w3d.watch_model != null, "3D Watch GLB mounted")
	_assert(w3d.screen_mesh != null, "WatchScreenQuad found inside GLB")
	_assert(w3d.lcd_viewport != null and w3d.lcd_canvas != null, "SubViewport LCD built")
	_assert(w3d.screen_mesh.material_override is StandardMaterial3D, "LCD ViewportTexture bound to WatchScreenQuad")

	# 2. Peek hold animation & clock display
	gs.start_shift(&"standard", 102)
	gs.in_game_hours = 2.25
	w3d.set_peek_held(true)
	for _i in range(25):
		w3d.step_watch(0.05, Vector2.ZERO, true)
	_assert(w3d.visible, "3D Watch visible when TAB held")
	_assert(w3d.get_displayed_time() == "02:15 AM", "3D Watch displays live clock: " + w3d.get_displayed_time())

	# 3. Fear accumulation, Madness Haze VFX & Cigarette relief
	gs.modify_fear(50.0, &"test_scare")
	_assert(is_equal_approx(float(gs.fear), 50.0) and gs.fear_state == &"NERVOUS", "Fear = 50 -> NERVOUS")
	_assert(gs.get_madness_haze() > 0.05, "Madness haze ramps above Fear 45%")
	gs.modify_fear(35.0, &"test_panic")
	_assert(float(gs.fear) >= 85.0 and gs.fear_state == &"PANIC", "Fear = 85 -> PANIC")
	_assert(w3d.is_el_flickering(), "Watch EL flickers at high Fear")

	var tc := TeaCigaretteController.new()
	root.add_child(tc)
	tc.reset_shift()
	tc.step(0.05)
	_assert(float(sd.current_madness_haze) >= 0.75, "ShaderDirector madness_haze driven by Fear: %.2f" % float(sd.current_madness_haze))
	_assert(tc.smoke_cigarette(), "Smoke cigarette succeeds")
	_assert(is_equal_approx(float(gs.fear), 67.0) and tc.get_smoke_density() > 0.0,
		"Cigarette relieves 18 Fear and produces smoke")
	_assert(tc.drink_tea() and is_equal_approx(float(gs.fear), 59.0), "Tea relieves 8 Fear")

	# 4. SafeRoom preserves accumulated Fear.
	gs.in_hallway = false
	gs.advance_time(4.0)
	_assert(is_equal_approx(float(gs.fear), 59.0), "SafeRoom preserves Fear")

	# 5. Fear hitting 100% triggers Ending 4 (&"insane")
	_ended_id = &""
	gs.modify_fear(100.0, &"overload")
	_assert(_ended_id == &"insane", "Fear 100% triggers Ending 4 (&insane), got: " + String(_ended_id))

	w3d.queue_free()
	tc.queue_free()
	if _failed == 0:
		print("PASS: test_p10_watch_fear (%d assertions)" % _passed)
		quit(0)
	else:
		print("FAIL: test_p10_watch_fear (%d failed, %d passed)" % [_failed, _passed])
		quit(1)
