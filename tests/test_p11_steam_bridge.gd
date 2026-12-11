extends SceneTree

var _failed: int = 0
var _passed: int = 0


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("ASSERT FAILED: " + msg)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var sb := root.get_node_or_null("SteamBridge")
	var gs := root.get_node_or_null("GameState")
	var eb := root.get_node_or_null("EventBus")
	_assert(sb != null and gs != null and eb != null, "SteamBridge & autoloads registered")
	_assert(sb.ACHIEVEMENTS.size() == 12, "12 Steam Achievements defined")
	_assert(not sb.steam_active, "Graceful offline fallback when Steam runtime absent")
	_assert(sb.is_dlc_owned(0), "Free/local DLC (app_id=0) allowed offline")
	_assert(not sb.is_dlc_owned(999999), "Paid Steam DLC denied when Steam offline")

	sb.unlocked_achievements.clear()
	eb.drowned_stunned.emit()
	_assert(sb.unlocked_achievements.has(&"ACH_BANISH_DROWNED"), "drowned_stunned unlocks ACH_BANISH_DROWNED")

	eb.evidence_collected.emit(&"EV_12", 12, 5)
	_assert(sb.unlocked_achievements.has(&"ACH_ALL_EVIDENCE"), "12/12 evidence unlocks ACH_ALL_EVIDENCE")

	gs.start_shift(&"standard", 112)
	gs.difficulty = &"hard"
	gs.complain = 0.0
	gs.muddy_log_found = true
	gs.end_shift(&"dawn_6am")
	_assert(sb.unlocked_achievements.has(&"ACH_END_1C"), "Ending 1C unlocks ACH_END_1C")
	_assert(sb.unlocked_achievements.has(&"ACH_HARD_CLEAR"), "Hard mode clear unlocks ACH_HARD_CLEAR")
	_assert(sb.unlocked_achievements.has(&"ACH_ZERO_COMPLAIN"), "0% Complain unlocks ACH_ZERO_COMPLAIN")

	gs.start_shift(&"endless", 112)
	eb.hour_changed.emit(12)
	_assert(sb.unlocked_achievements.has(&"ACH_ENDLESS_12H"), "Endless 12h unlocks ACH_ENDLESS_12H")

	if _failed == 0:
		print("PASS: test_p11_steam_bridge (%d assertions)" % _passed)
		quit(0)
	else:
		print("FAIL: test_p11_steam_bridge (%d failed, %d passed)" % [_failed, _passed])
		quit(1)
