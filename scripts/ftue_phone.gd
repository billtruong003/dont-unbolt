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


func start_ftue() -> void:
	completed = false
	_ring_elapsed = 0.0
	step = Step.RINGING
	if _door != null:
		_door.ftue_protect_visitor = true
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.phone_ring_changed.emit(true)
		eb.subtitle_requested.emit("Điện Thoại Bàn", "Chuông điện thoại bàn đang reo dồn dập... Nhìn vào điện thoại bấm [E] để nhận bàn giao ca.", 5.5)


func answer_phone() -> void:
	if step != Step.RINGING:
		return
	step = Step.STEP_TUNE_CH1
	var gs := get_node_or_null("/root/GameState")
	var skip_hint := " (Bấm [R] nếu đã quen việc muốn bỏ qua bàn giao)" if (gs != null and int(gs.shifts_played) >= 1) else ""
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.phone_ring_changed.emit(false)
		eb.subtitle_requested.emit("Anh Tuấn Ca Trước", "Alo chú em mới tới hả? Nhặt cây Đèn Pin trên bàn, liếc qua tờ Giấy Ghi Chú, rồi mở màn hình CRT dò nét kênh CH-1 thử coi!" + skip_hint, 7.5)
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
	if gs != null and float(gs.in_game_hours) < 0.92:
		gs.in_game_hours = 0.92
	step = Step.DEAD_LINE
	completed = true
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.phone_ring_changed.emit(false)
		eb.subtitle_requested.emit("Anh Tuấn Ca Trước", "Ừ rành việc rồi thì anh về nghỉ sớm đây! Cà phê thằng Hậu gửi anh để sẵn trên bàn đó nha... *tút... tút...*", 4.0)
	return true


func notify_radar(ch: int, clarity: float) -> void:
	if step == Step.STEP_TUNE_CH1 and ch == 1 and clarity >= 0.85:
		step = Step.STEP_FIRST_KNOCK
		if _door != null and _social != null and _social.npcs.size() > 3:
			var hau := _social.npcs[3]
			_door.present_case({"npc": hau, "is_real": true, "mimic_type": &"", "fast_knock": false, "evidence_ok": true, "doppelganger": false, "rule_violated": false})
		var eb := get_node_or_null("/root/EventBus")
		if eb != null:
			eb.subtitle_requested.emit("Anh Tuấn Ca Trước", "Đó, thằng Hậu mối quen mới dựng chiếc Dream ngoài cổng gõ cửa kìa! Đứng dậy lại Lỗ Nhìn Trộm nhìn mặt nó rồi bấm [E] mở chốt nhận cà phê đi.", 6.8)


func notify_door_opened(opened: bool, was_real: bool) -> void:
	if step == Step.STEP_FIRST_KNOCK and opened and was_real:
		step = Step.STEP_FIX_BREAKER
		if _door != null:
			_door.ftue_protect_visitor = false
		if _dm != null:
			_dm.trip_dp(&"dp1")
		var eb := get_node_or_null("/root/EventBus")
		if eb != null:
			eb.subtitle_requested.emit("Anh Tuấn Ca Trước", "Ấy chà, mưa ẩm làm cầu dao dưới Nhà Xe nhảy sập rồi! Nhớ cầm Đèn Pin trên bàn, bấm vào Cửa Sắt bước ra hành lang, quẹo trái xuống cuối Nhà Xe kéo cần gạt lên!", 7.5)


func notify_dp_repaired(dp_id: StringName) -> void:
	if step == Step.STEP_FIX_BREAKER and dp_id == &"dp1":
		finish_ftue()


func finish_ftue() -> void:
	if completed:
		return
	if _door != null:
		_door.ftue_protect_visitor = false
	step = Step.DEAD_LINE
	completed = true
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.phone_ring_changed.emit(false)
		eb.subtitle_requested.emit("Anh Tuấn Ca Trước", "Ngon lành rồi! À quên dặn chú mày, ngoài sảnh có tấm gương cầu lồi, nửa đêm thấy bóng đen trong gương thì phải quay lại rọi— *RÈÈÈ... TÚT... TÚT...*", 5.5)
