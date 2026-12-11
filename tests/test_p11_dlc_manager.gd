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
	var dm := root.get_node_or_null("DlcManager")
	_assert(dm != null, "DlcManager autoload available")
	dm.loaded_dlcs.clear()

	# 1. Free/local DLC manifest registers cleanly
	var ok_free: bool = dm.register_manifest({
		"id": "dlc_b1_1997",
		"title_vi": "DLC 1: Đêm 13/11/1997 — Tầng Hầm B1",
		"title_en": "DLC 1: Nov 13, 1997 — Basement B1",
		"steam_dlc_app_id": 0,
		"entry_scene": "res://scenes/apartment_shift.tscn",
	})
	_assert(ok_free and dm.loaded_dlcs.size() == 1, "Local DLC manifest registers cleanly")

	# 2. Paid Steam DLC blocked when Steam offline
	var ok_paid: bool = dm.register_manifest({
		"id": "dlc_paid_test",
		"title_vi": "Paid DLC",
		"steam_dlc_app_id": 777777,
		"entry_scene": "res://scenes/apartment_shift.tscn",
	})
	_assert(not ok_paid and dm.loaded_dlcs.size() == 1, "Unowned paid Steam DLC rejected offline")

	# 3. MainMenu DLC drawer renders registered DLC count & overlay
	var mm := (load("res://scenes/main_menu.tscn") as PackedScene).instantiate() as MainMenu
	root.add_child(mm)
	await process_frame
	var dlc_btn_txt: String = (mm.get_node("%BtnDlc") as Button).text
	_assert(dlc_btn_txt.contains("[ 1 ]"), "MainMenu shows [ 1 ] loaded DLC: " + dlc_btn_txt)
	mm.open_dlc_drawer(true)
	_assert(mm.dlc_open and mm.get_node_or_null("DlcOverlay") != null, "DLC Drawer overlay opens")
	mm.open_dlc_drawer(false)
	_assert(not mm.dlc_open, "DLC Drawer overlay closes cleanly")

	dm.loaded_dlcs.clear()
	mm.queue_free()
	if _failed == 0:
		print("PASS: test_p11_dlc_manager (%d assertions)" % _passed)
		quit(0)
	else:
		print("FAIL: test_p11_dlc_manager (%d failed, %d passed)" % [_failed, _passed])
		quit(1)
