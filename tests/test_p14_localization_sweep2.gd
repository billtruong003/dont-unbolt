extends SceneTree

const CHECKED: Array[String] = ["verify_phone", "visitor_slip_ui", "ftue_phone", "hud_controller", "event_director", "radar_controller"]
const PREFIXES: Array[String] = ["VERIFY_PHONE", "VISITOR_SLIP", "FTUE_", "HINT_STUCK", "CCTV_"]


func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var loc := root.get_node("Loc")
	var starting_lang: StringName = loc.lang
	var total: int = 0
	for catalog: Dictionary in [LocData.STRINGS, LocStoryData.STRINGS]:
		for id: StringName in catalog:
			if not _in_scope(String(id)):
				continue
			loc.set_lang(&"vi")
			var text_vi: String = loc.t(id)
			loc.set_lang(&"en")
			var text_en: String = loc.t(id)
			t.assert_true(not text_vi.is_empty() and not text_en.is_empty() and text_vi != text_en and text_en != String(id),
				"Separate VI and EN translations resolve for %s" % id)
			total += 1
	var viet_literal := RegEx.create_from_string('[À-ỹ]')
	for script: String in CHECKED:
		var source: String = FileAccess.get_file_as_string("res://scripts/%s.gd" % script)
		t.assert_true(not source.is_empty() and not source.contains("tr_pair(") and viet_literal.search(source) == null,
			"%s renders player-facing text through localization keys" % script)
	var gs := root.get_node("GameState")
	gs.start_shift(&"standard", 14007)
	gs.play_cold_open = false
	var scene := (load("res://scenes/apartment_shift.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	var player := scene.get_node("SubViewportContainer/SubViewport/Player") as PlayerController
	var visitor_door := scene.get_node("SubViewportContainer/SubViewport/SafeRoom/IronDoor") as DoorController
	var phone := scene.get_node("SubViewportContainer/SubViewport/SafeRoom/SecurityDesk/PhoneInteract") as Interactable
	var ftue := scene.get_node("Systems/FtuePhone") as FtuePhone
	ftue.finish_ftue()
	gs.in_game_hours = 2.25
	var npc: NpcProfile = NpcCatalog.get_all_npcs()[0]
	var claim := {"npc": npc, "is_real": false, "verification_stage": ShiftConfig.VerificationStage.PHONE}
	visitor_door.present_case(claim)
	phone.on_interact_start(player)
	ftue._verify._process(1.4)
	t.assert_true(bool(claim.get("phone_checked", false)), "Interacting with the actual desk phone verifies the current claim")
	var slip := scene.get_node("FxOverlay/HUD/VisitorSlip") as VisitorSlipUi
	slip.refresh()
	t.assert_true(slip._paper.text.contains("VISITOR SLIP") and slip._paper.text.contains("[x] Phone"), "The existing checklist reflects the call in EN")
	loc.set_lang(&"vi")
	slip.refresh()
	t.assert_true(slip._paper.text.contains("PHIẾU KHÁCH") and slip._paper.text.contains("[x] Điện thoại"), "The same checklist switches to VI")
	gs.shift_active = false
	scene.queue_free()
	await process_frame
	loc.set_lang(starting_lang)
	print("LOCALIZATION_SWEEP_2: %d bilingual verification and FTUE entries" % total)
	quit(t.finish("test_p14_localization_sweep2"))


func _in_scope(key: String) -> bool:
	for prefix: String in PREFIXES:
		if key.begins_with(prefix):
			return true
	return false
