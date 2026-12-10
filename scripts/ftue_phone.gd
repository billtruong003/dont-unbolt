class_name FtuePhone
extends Node

enum Step { INACTIVE, RINGING, STEP_TUNE_CH1, STEP_FIRST_KNOCK, STEP_FIX_BREAKER, DEAD_LINE }

var step: Step = Step.INACTIVE
var completed: bool = false

var _radar: RadarController = null
var _door: DoorController = null
var _social: SocialDeduction = null
var _dm: DefenseManager = null


func bind_refs(radar: RadarController, door: DoorController, social: SocialDeduction, dm: DefenseManager) -> void:
	_radar = radar
	_door = door
	_social = social
	_dm = dm


func start_ftue() -> void:
	completed = false
	step = Step.RINGING
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.phone_ring_changed.emit(true)
		eb.subtitle_requested.emit("Điện Thoại Bàn", "Điện thoại đang reo... Bấm [E] hoặc click để nghe bàn giao ca.", 5.0)


func answer_phone() -> void:
	if step != Step.RINGING:
		return
	step = Step.STEP_TUNE_CH1
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.phone_ring_changed.emit(false)
		eb.subtitle_requested.emit("Anh Bảo Vệ Ca Trước", "Alo em ơi, anh bàn giao ca nè! Bấm phím [1] (hoặc [TAB] zoom CRT) rồi cuộn chuột dò kênh CH-1 cho nét đi.", 6.5)


func notify_radar(ch: int, clarity: float) -> void:
	if step == Step.STEP_TUNE_CH1 and ch == 1 and clarity >= 0.85:
		step = Step.STEP_FIRST_KNOCK
		if _door != null and _social != null:
			var hau := _social.npcs[3]
			_door.present_case({"npc": hau, "is_real": true, "mimic_type": &"", "fast_knock": false, "evidence_ok": true, "doppelganger": false, "rule_violated": false})
		var eb := get_node_or_null("/root/EventBus")
		if eb != null:
			eb.subtitle_requested.emit("Anh Bảo Vệ Ca Trước", "Có shipper gõ cửa kìa! Bấm [SPACE] đứng dậy soi Lỗ Nhìn Trộm rồi mở cửa cho anh Hậu đi.", 6.5)


func notify_door_opened(opened: bool, was_real: bool) -> void:
	if step == Step.STEP_FIRST_KNOCK and opened and was_real:
		step = Step.STEP_FIX_BREAKER
		if _dm != null:
			_dm.trip_dp(&"dp1")
		var eb := get_node_or_null("/root/EventBus")
		if eb != null:
			eb.subtitle_requested.emit("Anh Bảo Vệ Ca Trước", "Giờ ra hành lang quẹo TRÁI xuống nhà xe gạt lại cầu dao DP1 đi em!", 6.5)


func notify_dp_repaired(dp_id: StringName) -> void:
	if step == Step.STEP_FIX_BREAKER and dp_id == &"dp1":
		finish_ftue()


func finish_ftue() -> void:
	if completed:
		return
	step = Step.DEAD_LINE
	completed = true
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.phone_ring_changed.emit(false)
		eb.subtitle_requested.emit("Điện Thoại Bàn", "Thôi em trực bình an nha... *tút... tút... rèèè*", 4.0)
