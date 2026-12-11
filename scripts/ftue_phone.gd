class_name FtuePhone
extends Node

enum Step { INACTIVE, RINGING, STEP_TUNE_CH1, STEP_FIRST_KNOCK, STEP_FIX_BREAKER, DEAD_LINE }

var step: Step = Step.INACTIVE
var completed: bool = false

var _radar: RadarController = null
var _door: DoorController = null
var _social: SocialDeduction = null
var _dm: DefenseManager = null
var _ring_elapsed: float = 0.0


func bind_refs(radar: RadarController, door: DoorController, social: SocialDeduction, dm: DefenseManager) -> void:
	_radar = radar
	_door = door
	_social = social
	_dm = dm


func _process(delta: float) -> void:
	if step == Step.RINGING:
		_ring_elapsed += delta
		if _ring_elapsed >= 20.0:
			answer_phone()


func _tr(vi_s: String, en_s: String) -> String:
	var loc := get_node_or_null("/root/Loc")
	if loc != null and loc.has_method("tr_pair"):
		return str(loc.tr_pair(vi_s, en_s))
	return vi_s


func start_ftue() -> void:
	completed = false
	_ring_elapsed = 0.0
	step = Step.RINGING
	var gs_s := get_node_or_null("/root/GameState")
	if gs_s != null and "ftue_safety_lock" in gs_s:
		gs_s.ftue_safety_lock = true
	if _door != null:
		_door.ftue_protect_visitor = true
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.phone_ring_changed.emit(true)
		eb.subtitle_requested.emit(
			_tr("Điện Thoại Bàn", "Desk Phone"),
			_tr("Chuông điện thoại bàn reo dồn dập lúc nửa đêm 13/11... Nhìn vào điện thoại bấm [E] nhận bàn giao ca.",
				"The desk phone rings frantically at midnight, Nov 13... Aim at the phone and press [E] for shift handover."),
			5.5
		)


func answer_phone() -> void:
	if step != Step.RINGING:
		return
	step = Step.STEP_TUNE_CH1
	var gs := get_node_or_null("/root/GameState")
	var has_played := gs != null and int(gs.shifts_played) >= 1
	var skip_vi := " (Bấm [R] nếu đã rành việc muốn bỏ qua)" if has_played else ""
	var skip_en := " (Press [R] to skip handover)" if has_played else ""
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.phone_ring_changed.emit(false)
		eb.subtitle_requested.emit(
			_tr("Anh Tuấn Ca Trước", "Tuan (Prev. Guard)"),
			_tr("Alo chú em tới rồi hả? Anh phải về gấp! Nhặt cây Đèn Pin trên bàn, coi tờ Giấy Quy Tắc, rồi bật CRT dò nét kênh CH-1 lẹ đi!" + skip_vi,
				"Hello, new kid? I gotta leave right now! Grab the Flashlight on the desk, read the Rules Note, and tune CRT channel CH-1 clear!" + skip_en),
			7.5
		)
	if _radar != null and _radar.active_channel == 1 and _radar.clarity >= 0.85:
		notify_radar(1, _radar.clarity)


func skip_ftue(tc: TeaCigaretteController = null, desk: DiegeticDesk = null) -> bool:
	if completed or step == Step.INACTIVE or step == Step.DEAD_LINE:
		return false
	if _door != null:
		_door.ftue_protect_visitor = false
		if not _door.active_case.is_empty():
			_door.active_case = {}
			_door.set_knocking(false)
	if tc != null:
		tc.grant_bonus_coffee()
	if desk != null:
		desk.set_bonus_coffee_visible(true)
		desk.set_phone_off_hook(false)
	var gs := get_node_or_null("/root/GameState")
	if gs != null:
		if "ftue_safety_lock" in gs:
			gs.ftue_safety_lock = false
		if float(gs.in_game_hours) < 0.92:
			gs.in_game_hours = 0.92
	step = Step.DEAD_LINE
	completed = true
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.phone_ring_changed.emit(false)
		eb.subtitle_requested.emit(
			_tr("Anh Tuấn Ca Trước", "Tuan (Prev. Guard)"),
			_tr("Rành việc rồi thì anh dọt trước đây! Nhớ đêm 13/11 đừng để nhang cầu thang tắt... *tút... tút...*",
				"You know the drill—I'm out of here! Remember, Nov 13: never let the stairwell incense die... *click...*"),
			4.2
		)
	return true


func notify_radar(ch: int, clarity: float) -> void:
	if step == Step.STEP_TUNE_CH1 and ch == 1 and clarity >= 0.85:
		step = Step.STEP_FIRST_KNOCK
		if _door != null and _social != null and _social.npcs.size() > 3:
			var hau := _social.npcs[3]
			_door.present_case({"npc": hau, "is_real": true, "mimic_type": &"", "fast_knock": false, "evidence_ok": true, "doppelganger": false, "rule_violated": false})
		var eb := get_node_or_null("/root/EventBus")
		if eb != null:
			eb.subtitle_requested.emit(
				_tr("Anh Tuấn Ca Trước", "Tuan (Prev. Guard)"),
				_tr("Đó, thằng Hậu mới dựng chiếc Dream ngoài cổng gõ cửa kìa! Đứng dậy soi Lỗ Nhìn Trộm nhìn mặt nó rồi bấm [E] mở chốt nhận cà phê đi.",
					"There—Hau just parked his Dream bike outside CH-1 and knocked! Check the Peephole, verify his face, and press [E] to unbolt the door."),
				6.8
			)


func notify_door_opened(opened: bool, was_real: bool) -> void:
	if step == Step.STEP_FIRST_KNOCK and opened and was_real:
		step = Step.STEP_FIX_BREAKER
		if _door != null:
			_door.ftue_protect_visitor = false
		if _dm != null:
			_dm.trip_dp(&"dp1")
		var eb := get_node_or_null("/root/EventBus")
		if eb != null:
			eb.subtitle_requested.emit(
				_tr("Anh Tuấn Ca Trước", "Tuan (Prev. Guard)"),
				_tr("Mưa bão làm cầu dao tổng dưới Nhà Xe sập rồi! Cầm Đèn Pin mở Cửa Sắt ra hành lang, quẹo trái xuống cuối Nhà Xe gạt cầu dao lên!",
					"Storm dampness just tripped the Garage breaker! Take your Flashlight out the Iron Door, turn left into the Garage, and pull the lever up!"),
				7.5
			)


func notify_dp_repaired(dp_id: StringName) -> void:
	if step == Step.STEP_FIX_BREAKER and dp_id == &"dp1":
		finish_ftue()


func finish_ftue() -> void:
	if completed:
		return
	if _door != null:
		_door.ftue_protect_visitor = false
	var gs_f := get_node_or_null("/root/GameState")
	if gs_f != null and "ftue_safety_lock" in gs_f:
		gs_f.ftue_safety_lock = false
	step = Step.DEAD_LINE
	completed = true
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.phone_ring_changed.emit(false)
		eb.subtitle_requested.emit(
			_tr("Anh Tuấn Ca Trước", "Tuan (Prev. Guard)"),
			_tr("Ổn rồi! Nghe kỹ lời cuối nè: đêm nay 13/11 giỗ đầu vụ ngập hầm B1... Đừng để nhang cầu thang tắt, và sau 1h sáng dù nghe đúng giọng anh gọi cũng ĐỪNG MỞ— *RÈÈÈ... TÚT...*",
				"Good! Last warning: tonight is Nov 13, anniversary of the Basement B1 flood... Keep the stairwell incense lit, and after 1 AM even if my voice calls you, DO NOT OPEN— *BZZZT...*"),
			6.8
		)
