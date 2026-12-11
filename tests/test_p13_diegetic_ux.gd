extends SceneTree

const GameStateScript = preload("res://autoload/GameState.gd")
const EventBusScript = preload("res://autoload/EventBus.gd")


func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var gs := root.get_node("GameState") as GameStateScript
	var eb := root.get_node("EventBus") as EventBusScript
	var loc := root.get_node("Loc")
	var original_lang: StringName = loc.lang
	var original_endings: Array[StringName] = gs.unlocked_endings.duplicate()
	gs.unlocked_endings.clear()
	gs.start_shift(&"standard", 13006)
	gs.play_cold_open = false
	var scene := (load("res://scenes/apartment_shift.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	var panel := scene.get_node("SubViewportContainer/SubViewport/SafeRoom/StatusLedPanel") as StatusLedPanel
	var door := scene.get_node("SubViewportContainer/SubViewport/SafeRoom/IronDoor") as DoorController
	var defense := scene.get_node("Systems/DefenseManager") as DefenseManager
	var end_screen := scene.get_node("FxOverlay/EndingScreen") as EndingScreen
	var hud := scene.get_node("FxOverlay/HUD") as HudController
	t.assert_eq(panel.get_state(0), StatusLedPanel.State.READY, "Breaker light starts green")
	defense.trip_dp(&"dp1")
	t.assert_eq(panel.get_state(0), StatusLedPanel.State.FAILED, "Tripped breaker light turns red")
	defense.dp2_prewarn_emitted = true
	eb.dp2_prewarning.emit(5.0)
	t.assert_eq(panel.get_state(1), StatusLedPanel.State.WARNING, "Fading incense light turns amber")
	door.set_door_open(true)
	t.assert_eq(panel.get_state(2), StatusLedPanel.State.FAILED, "Open bolt lights the door indicator red")
	loc.set_lang(&"en")
	t.assert_eq(panel.get_label(0), "BREAKER", "Seated panel uses the selected language")
	gs.last_door_sabotage = &"dp1"
	eb.door_decision_made.emit(true, false, &"anh_hau")
	t.assert_true(hud.voice_box.visible, "Opening for a mimic queues a consequence voice line")
	eb.door_decision_made.emit(false, false, &"chi_lan")
	gs.end_shift(&"madman")
	eb.door_decision_made.emit(false, true, &"chi_lan")
	await process_frame
	end_screen.set_page(3, true)
	t.assert_eq(end_screen.total_pages, 3, "A completed shift adds a report to the existing story pages")
	t.assert_true(end_screen.report_text.contains("Correct calls: 1") and end_screen.report_text.contains("Wrong calls: 2"),
		"The final wrongful rejection appears in the end-of-shift report")
	t.assert_true(end_screen.report_text.contains("Lan") and end_screen.report_text.contains("complaints"), "The report names the resident and cause")
	t.assert_true(end_screen._unlock_banner.visible and end_screen._unlock_banner.text.ends_with("(1/6)"), "The first unlock displays the collection count")
	loc.set_lang(&"vi")
	t.assert_true(end_screen.report_text.contains("BIÊN BẢN CUỐI CA") and panel.get_label(0) == "CẦU DAO", "The report and panel update live in Vietnamese")
	gs.start_shift(&"standard", 13007)
	gs.end_shift(&"madman")
	await process_frame
	t.assert_true(not end_screen._unlock_banner.visible, "A repeated ending hides the unlock banner")
	gs.unlocked_endings.assign(original_endings)
	loc.set_lang(original_lang)
	gs.save_settings()
	scene.queue_free()
	await process_frame
	quit(t.finish("test_p13_diegetic_ux"))
