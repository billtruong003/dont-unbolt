class_name DoorController
extends Node3D

signal door_opened_changed(is_open: bool)
signal peephole_requested()

const KNOCK_TIMEOUT_SEC: float = 55.0
const GameStateScript = preload("res://autoload/GameState.gd")

@onready var _pivot: Node3D = get_node_or_null("DoorPivot")
@onready var _peephole_interact: Interactable = get_node_or_null("DoorPivot/PeepholeInteract")
@onready var _handle_interact: Interactable = get_node_or_null("DoorPivot/DoorHandleInteract")
@onready var _idle_handle_prompt: String = _handle_interact.prompt_text if _handle_interact != null else ""
@onready var _exterior_interact: Interactable = get_node_or_null("ExteriorReturnInteract")
@onready var _peephole_anchor: Node3D = get_node_or_null("PeepholeAnchor")
@onready var _face_light: OmniLight3D = get_node_or_null("PeepholeFaceLight")
@onready var _npc_spot: Node3D = get_node_or_null("NpcSpot")

var is_open: bool = false
var active_case: Dictionary = {}
var ftue_protect_visitor: bool = false
var last_visitor_model_path: String = "res://assets/models_v4/npcs_rigged/NPC_03_ChiLan_Rigged.glb"

var _v4_leaf_pivot: Node3D = null
var _v4_bolt: Node3D = null
var _bolt_base_x: float = 0.98
var _target_angle: float = 0.0
var _knocking: bool = false
var _knock_timer: float = 0.0
var _next_knock_sfx: float = 5.5
var _npc_actor: NpcActor = null
var _social: SocialDeduction = null
var _dm: DefenseManager = null
var _case_seq_id: int = 0
var _blink_busy: bool = false


func bind_deduction(npc_actor: NpcActor, social: SocialDeduction, dm: DefenseManager) -> void:
	_npc_actor = npc_actor
	_social = social
	_dm = dm


func _ready() -> void:
	var v4_mesh := get_node_or_null("V4DoorMesh")
	if v4_mesh != null:
		_v4_leaf_pivot = v4_mesh.find_child("DoorLeafPivot", true, false) as Node3D
		_v4_bolt = v4_mesh.find_child("DoorBolt", true, false) as Node3D
		if _v4_bolt != null:
			_bolt_base_x = _v4_bolt.position.x

	if _peephole_interact != null:
		_peephole_interact.prompt_text = "[E] Nhìn Qua Lỗ Cửa"
		_peephole_interact.interacted.connect(_on_peephole_interacted)
	if _handle_interact != null:
		_handle_interact.prompt_text = "[E] Ra Ngoài Hành Lang"
		_handle_interact.interacted.connect(_on_handle_interacted)
	if _exterior_interact != null:
		_exterior_interact.prompt_text = "[E] Vào Lại Phòng Trực"
		_exterior_interact.interacted.connect(_on_exterior_interacted)

	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.player_mode_changed.connect(func(m: StringName) -> void:
			var show_choices := (m == &"PEEPHOLE") and not active_case.is_empty()
			var loc_c := get_node_or_null("/root/Loc")
			var acc_s: String = str(loc_c.tr_pair("[E] Mở cửa cho vào", "[E] Unbolt Door")) if loc_c != null else "[E] Mở cửa cho vào"
			var rej_s: String = str(loc_c.tr_pair("[R] Đuổi đi (\"Muộn rồi, không mở!\")", "[R] Turn Away (\"Too late, door stays shut!\")")) if loc_c != null else "[R] Đuổi đi"
			eb.door_choices_changed.emit(show_choices, acc_s, rej_s)
			if show_choices:
				_pin_visitor_claim_at_peephole()
		)


func get_knock_timeout_sec() -> float:
	var gs := get_node_or_null("/root/GameState")
	if gs != null:
		if gs.difficulty == &"easy":
			return 72.0
		if gs.difficulty == &"hard":
			return 40.0
	return KNOCK_TIMEOUT_SEC


func _pin_visitor_claim_at_peephole() -> void:
	var npc := active_case.get("npc") as NpcProfile
	if npc == null:
		return
	var loc := get_node_or_null("/root/Loc")
	var is_en := bool(loc.is_en()) if (loc != null and loc.has_method("is_en")) else false
	var dlg := str(active_case.get("dialogue_override", npc.dialogue))
	var ch_hint := " [CH-%d]" % npc.cam_channel
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.voice_requested.emit(npc.get_name_localized(is_en) + ch_hint, dlg, VisualVoiceBox.P0_CRITICAL, &"", 18.0)


func _process(delta: float) -> void:
	if _pivot != null:
		_pivot.rotation.y = lerpf(_pivot.rotation.y, _target_angle, minf(1.0, delta * 8.5))
	if _v4_leaf_pivot != null:
		_v4_leaf_pivot.rotation.y = lerpf(_v4_leaf_pivot.rotation.y, _target_angle, minf(1.0, delta * 8.5))
	if _v4_bolt != null:
		var bolt_target := (_bolt_base_x - 0.075) if is_open else _bolt_base_x
		_v4_bolt.position.x = lerpf(_v4_bolt.position.x, bolt_target, minf(1.0, delta * 14.0))

	if _knocking:
		var gs_k := get_node_or_null("/root/GameState")
		var t_sc: float = float(gs_k.get_effective_time_scale()) if (gs_k != null and gs_k.has_method("get_effective_time_scale")) else 1.0
		_knock_timer += delta * t_sc
		var interval: float = 2.5 if bool(active_case.get("fast_knock", false)) else 5.8
		if _knock_timer >= _next_knock_sfx:
			_next_knock_sfx = _knock_timer + interval
			var audio := get_node_or_null("/root/AudioSynth")
			if audio != null:
				audio.play_sfx(&"door_knock")
		if _knock_timer >= get_knock_timeout_sec() and not active_case.is_empty() and not ftue_protect_visitor:
			if gs_k != null and gs_k.in_hallway:
				clear_unattended_case(true)
			else:
				reject_active_case()


func present_case(case_data: Dictionary) -> void:
	_case_seq_id += 1
	active_case = case_data
	set_knocking(true)
	if _face_light != null:
		_face_light.visible = true
	if _handle_interact != null:
		_handle_interact.prompt_text = "[E] Kiểm Tra Người Đang Gõ Cửa"
	var npc := case_data.get("npc") as NpcProfile
	if npc != null:
		last_visitor_model_path = npc.model_path
		var fast := bool(case_data.get("fast_knock", false))
		var m_type: StringName = case_data.get("mimic_type", &"") as StringName
		var layer_mask: int = 4 if m_type == &"ch2_phantom" else 1
		var anim: StringName = &"04_Knock_Fast_Fake" if fast else (&"05_Hold_Item_Idle" if npc.npc_id == &"anh_hau" else &"01_Idle_Creepy")
		if _npc_actor != null:
			_npc_actor.show_npc(npc.model_path, anim, layer_mask)
		var dlg := str(case_data.get("dialogue_override", npc.dialogue))
		var loc := get_node_or_null("/root/Loc")
		var is_en := bool(loc.is_en()) if (loc != null and loc.has_method("is_en")) else false
		var sp_name := npc.get_name_localized(is_en)
		var eb := get_node_or_null("/root/EventBus")
		if eb != null:
			eb.door_knock_started.emit(case_data)
			eb.voice_requested.emit(sp_name, dlg, VisualVoiceBox.P0_CRITICAL, &"", 6.5)


func _on_peephole_interacted(actor: Node) -> void:
	peephole_requested.emit()
	var pc := actor as PlayerController
	if pc == null:
		return
	if pc.mode == &"PEEPHOLE":
		if not active_case.is_empty():
			accept_active_case(pc)
		else:
			pc.set_mode(&"WALKING")
	else:
		pc.set_mode(&"PEEPHOLE")
		if not active_case.is_empty():
			if _face_light != null:
				_face_light.visible = true
			var npc_p := active_case.get("npc") as NpcProfile
			if _npc_actor != null and npc_p != null and not _npc_actor.visible:
				var m_type_p: StringName = active_case.get("mimic_type", &"") as StringName
				var lmask_p: int = 4 if m_type_p == &"ch2_phantom" else 1
				_npc_actor.show_npc(npc_p.model_path, &"01_Idle_Creepy", lmask_p)
		if active_case.is_empty():
			var eb := get_node_or_null("/root/EventBus")
			if eb != null:
				eb.voice_requested.emit("Bảo Vệ", "Ngoài hành lang đang vắng tanh, chỉ có ánh đèn tuýp chớp nháy...", VisualVoiceBox.P2_THOUGHT, &"blip_guard", 2.8)


func _on_handle_interacted(actor: Node) -> void:
	var pc := actor as PlayerController
	if not active_case.is_empty():
		if pc != null:
			if pc.mode == &"PEEPHOLE":
				accept_active_case(pc)
			else:
				pc.set_mode(&"PEEPHOLE")
		else:
			set_door_open(true)
		return

	if pc != null and not pc.has_flashlight and pc.require_flashlight_pickup:
		var gs_f := get_node_or_null("/root/GameState")
		if gs_f != null and ("ftue_safety_lock" in gs_f) and bool(gs_f.ftue_safety_lock):
			var eb_f := get_node_or_null("/root/EventBus")
			var loc_f := get_node_or_null("/root/Loc")
			if eb_f != null:
				var warn_f: String = str(loc_f.tr_pair(
					"Khoan mở cửa chú em! Cầm cây Đèn Pin sắt trên mặt bàn trực lên tay đã, ngoài hành lang tối đen như mực!",
					"Hold on, kid! Grab the iron Flashlight off the desk first—the corridor outside is pitch black!"
				)) if loc_f != null else "Cầm cây Đèn Pin trên bàn trực lên tay đã!"
				eb_f.voice_requested.emit("Anh Tuấn Ca Trước", warn_f, VisualVoiceBox.P0_CRITICAL, &"blip_male", 5.5)
			return

	if pc != null and is_inside_tree() and DisplayServer.get_name() != "headless":
		_blink_transition(pc, true)
	elif pc != null and is_inside_tree():
		pc.global_position = Vector3(0.0, 0.0, -2.62)
		pc.yaw = 0.0
		pc.set_mode(&"WALKING")
	else:
		toggle_door()


func _on_exterior_interacted(actor: Node) -> void:
	var pc := actor as PlayerController
	if pc == null:
		return
	if is_inside_tree() and DisplayServer.get_name() != "headless":
		_blink_transition(pc, false)
	else:
		pc.global_position = Vector3(0.0, 0.0, -1.28)
		pc.yaw = PI
		pc.set_mode(&"WALKING")


func _blink_transition(pc: PlayerController, outbound: bool) -> void:
	if _blink_busy:
		return
	_blink_busy = true
	pc.set_mode(&"DOOR_BLINK")
	var sd := get_node_or_null("/root/ShaderDirector")
	var audio := get_node_or_null("/root/AudioSynth")
	if audio != null:
		var clip: StringName = &"door_latch_heavy" if audio.clips.has(&"door_latch_heavy") else &"iron_door_creak"
		audio.play_sfx(clip, -2.0)

	var close_t := 0.17 if outbound else 0.10
	var open_t := 0.20 if outbound else 0.14
	var steps := 6
	for i in range(1, steps + 1):
		if sd != null:
			sd.set_drowsy_fx(0.35, float(i) / float(steps), 0.0)
		await get_tree().create_timer(close_t / float(steps)).timeout

	if is_instance_valid(pc):
		if outbound:
			pc.global_position = Vector3(0.0, 0.0, -2.62)
			pc.yaw = 0.0
			pc.pitch = 0.0
		else:
			pc.global_position = Vector3(0.0, 0.0, -1.28)
			pc.yaw = PI
			pc.pitch = 0.0
		if pc.camera_rig != null:
			pc.camera_rig.snap_to_target()

	for i in range(steps - 1, -1, -1):
		if sd != null:
			sd.set_drowsy_fx(0.0, float(i) / float(steps), 0.0)
		await get_tree().create_timer(open_t / float(steps)).timeout

	_blink_busy = false
	if is_instance_valid(pc):
		pc.set_mode(&"WALKING")


func accept_active_case(pc: PlayerController = null) -> void:
	if active_case.is_empty():
		return
	if pc != null and pc.mode == &"PEEPHOLE":
		pc.global_position = Vector3(0.0, 0.0, -1.32)
		pc.yaw = 0.0
		pc.pitch = 0.0
		pc.set_mode(&"WALKING")
	set_door_open(true)


func reject_active_case() -> void:
	if active_case.is_empty():
		return
	var eb := get_node_or_null("/root/EventBus")
	var npc := active_case.get("npc") as NpcProfile
	if ftue_protect_visitor and bool(active_case.get("is_real", false)):
		if eb != null and npc != null:
			eb.voice_requested.emit(npc.display_name, "Ơ anh trai ơi mở chốt giùm em đi! Em Hậu mối quen anh Tuấn bảo lãnh mà!", VisualVoiceBox.P0_CRITICAL, &"blip_male", 4.5)
		return

	var seq := _case_seq_id
	var data := active_case
	var was_real := bool(data.get("is_real", false))
	active_case = {}
	set_knocking(false)
	if _handle_interact != null:
		_handle_interact.prompt_text = "[E] Bước Ra Hành Lang"
	if eb != null:
		eb.door_choices_changed.emit(false, "", "")

	if _social != null:
		_social.resolve_decision(data, false, _dm)

	if not is_inside_tree() or _npc_actor == null or DisplayServer.get_name() == "headless":
		if _npc_actor != null:
			_npc_actor.hide_npc()
		return

	if was_real:
		if eb != null and npc != null:
			var scold := _get_reject_line(npc.npc_id)
			eb.voice_requested.emit(npc.display_name, scold, VisualVoiceBox.P0_CRITICAL, &"", 3.5)
		_npc_actor.walk_away_and_hide(Vector3(1.0, 0.0, -0.35), 1.5)
	else:
		_play_mimic_reject_vanish(seq)


func clear_unattended_case(walk_off: bool) -> void:
	if active_case.is_empty():
		return
	var was_real: bool = bool(active_case.get("is_real", false))
	_case_seq_id += 1
	active_case = {}
	set_knocking(false)
	if _face_light != null:
		_face_light.visible = false
	if _handle_interact != null:
		_handle_interact.prompt_text = _idle_handle_prompt
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.door_choices_changed.emit(false, "", "")
	if walk_off and was_real:
		var gs := get_node_or_null("/root/GameState") as GameStateScript
		if gs != null and gs.shift_active:
			gs.missed_residents += 1
			gs.modify_complain(float(gs.get_diff_param("complain_strike", 34.0)) * 0.5)
	if _npc_actor != null:
		if walk_off and was_real and DisplayServer.get_name() != "headless":
			_npc_actor.walk_away_and_hide(Vector3(1.0, 0.0, -0.35), 1.5)
		else:
			_npc_actor.hide_npc()


func _play_mimic_reject_vanish(seq: int) -> void:
	if _npc_actor != null:
		_npc_actor.play_anim(&"06_HeadTwitch_Jumpscare", 0.85, 1)
	await get_tree().create_timer(0.95).timeout
	if _case_seq_id != seq:
		return
	if _face_light != null:
		_face_light.visible = false
	if _npc_actor != null:
		_npc_actor.hide_npc()
	await get_tree().create_timer(0.18).timeout
	if _case_seq_id == seq and _face_light != null:
		_face_light.visible = true
	var eb := get_node_or_null("/root/EventBus")
	if eb != null and _case_seq_id == seq:
		eb.voice_requested.emit("Bảo Vệ", "Lạnh cả sống lưng... Thứ vừa đứng ngoài lỗ cửa chắc chắn không phải người thật.", VisualVoiceBox.P1_STORY, &"blip_guard", 3.2)


func toggle_door() -> void:
	set_door_open(not is_open)


func set_door_open(open_state: bool) -> void:
	var changed := is_open != open_state
	is_open = open_state
	_target_angle = deg_to_rad(38.0) if is_open else 0.0
	if changed:
		var audio := get_node_or_null("/root/AudioSynth")
		if audio != null:
			audio.play_sfx(&"iron_door_creak")
	door_opened_changed.emit(is_open)

	if is_open and not active_case.is_empty():
		var seq := _case_seq_id
		var data := active_case
		var was_real := bool(data.get("is_real", false))
		var npc := data.get("npc") as NpcProfile
		active_case = {}
		set_knocking(false)
		if _handle_interact != null:
			_handle_interact.prompt_text = "[E] Bước Ra Hành Lang"
		var eb := get_node_or_null("/root/EventBus")
		if eb != null:
			eb.door_choices_changed.emit(false, "", "")
		if not was_real:
			_resolve_mimic_entry(data, npc)
		elif _social != null:
			var left_supplies: bool = was_real and npc != null and _receive_resident_supply(npc.reward_id)
			_social.resolve_decision(data, true, null if left_supplies else _dm)
		if was_real and is_inside_tree() and _npc_actor != null and DisplayServer.get_name() != "headless":
			_play_real_visitor_greeting_and_leave(seq, npc)
		elif _npc_actor != null:
			_npc_actor.hide_npc()


func _resolve_mimic_entry(case_data: Dictionary, npc: NpcProfile) -> void:
	var gs := get_node_or_null("/root/GameState") as GameStateScript
	if gs != null and _dm != null:
		gs.last_door_sabotage = _dm.sabotage_from_mimic(StringName(case_data.get("mimic_type", &"")))
	var eb: Node = get_node_or_null("/root/EventBus")
	if eb != null:
		eb.door_decision_made.emit(true, false, npc.npc_id if npc != null else &"")
		eb.jumpscare_requested.emit(&"mimic", false)
	set_door_open(false)


func _receive_resident_supply(reward: StringName) -> bool:
	var gs := get_node_or_null("/root/GameState") as GameStateScript
	if gs == null or not gs.shift_active:
		return false
	match reward:
		&"refill_dp2", &"tuner_grounding":
			gs.receive_incense_bundle()
		&"refill_dp1", &"ginger_tea_dp1":
			gs.receive_spare_fuse()
		_:
			return false
	return true


func _play_real_visitor_greeting_and_leave(seq: int, npc: NpcProfile) -> void:
	var eb := get_node_or_null("/root/EventBus")
	var loc := get_node_or_null("/root/Loc")
	var is_en := bool(loc.is_en()) if (loc != null and loc.has_method("is_en")) else false
	if eb != null and npc != null:
		var line_txt := _get_thank_line(npc.npc_id)
		if LocStoryData.POST_OPEN_VOICE.has(npc.npc_id):
			var lore_arr: Array = LocStoryData.POST_OPEN_VOICE[npc.npc_id]
			if lore_arr.size() >= 3:
				line_txt = str(lore_arr[2] if is_en else lore_arr[1])
		eb.voice_requested.emit(npc.get_name_localized(is_en), line_txt, VisualVoiceBox.P0_CRITICAL, &"", 5.2)
	await get_tree().create_timer(1.35).timeout
	if _case_seq_id != seq:
		return
	if _npc_actor != null:
		var walk_dir := Vector3(1.0, 0.0, -0.3) if (npc != null and npc.cam_channel == 4) else Vector3(-1.0, 0.0, -0.3)
		_npc_actor.walk_away_and_hide(walk_dir, 1.65)
	await get_tree().create_timer(0.95).timeout
	if _case_seq_id == seq:
		set_door_open(false)


func _get_thank_line(npc_id: StringName) -> String:
	match npc_id:
		&"di_nam":
			return "Cảm ơn chú nhiều nghen! Chú cứ ngồi trực đi, để dì ra gầm cầu thang thắp lại bát nhang cho ấm cúng!"
		&"hoang_gymer":
			return "Đa tạ ông anh! Để em tiện chân chạy xuống nhà xe đóng chặt lại cầu dao tổng phụ anh luôn!"
		&"chi_lan":
			return "May quá chú còn thức, cảm ơn chú bảo vệ nha! Để sáng mai chị nói đỡ với ban quản lý cho chú!"
		&"anh_hau":
			return "Quá đã anh ruột! Ly cà phê sữa đá em đặt sẵn lên bàn biếu anh uống trực đêm cho tỉnh ngủ đó!"
		&"chu_tu":
			return "Cảm ơn chú em! Chú Tư gửi lại gói trà gừng nóng với kiểm tra hộ dây cầu dao ngoài cổng luôn rồi nghen!"
		&"em_minh":
			return "Em cảm ơn anh bảo vệ! Em có châm phụ đầy lại bình nước trà cho anh luôn rồi đó ạ!"
		&"sv_bach_khoa":
			return "Cảm ơn anh nhiều! Em vừa chỉnh lại giùm mối tiếp đất ăng-ten camera đỡ bị nhiễu cho anh luôn rồi!"
		_:
			return "Cảm ơn chú bảo vệ nhiều nghen!"


func _get_reject_line(npc_id: StringName) -> String:
	match npc_id:
		&"di_nam":
			return "Ủa cái chú mới tới này ngộ ghê, người lớn ở tầng trệt mấy chục năm mà không mở! Mai dì méc tổ trưởng!"
		&"hoang_gymer":
			return "Cứng nhắc vừa thôi ông anh! Có cái bình nước cũng không cho lấy, sáng mai tôi viết giấy phản ánh!"
		&"chi_lan":
			return "Người ta sợ ma muốn xỉu mà đóng sập cửa bỏ mặc vậy đó hả?! Đồ vô trách nhiệm!"
		_:
			return "Người sống sờ sờ đây mà không mở cửa! Sáng mai tôi gọi thẳng lên ban quản lý đó!"


func set_knocking(active: bool) -> void:
	_knocking = active
	_knock_timer = 0.0
	_next_knock_sfx = 3.2 if bool(active_case.get("fast_knock", false)) else 5.4


func get_peephole_anchor() -> Node3D:
	return _peephole_anchor


func get_npc_spot() -> Node3D:
	return _npc_spot


func get_knock_remaining_sec() -> float:
	if not _knocking or active_case.is_empty():
		return 0.0
	return maxf(0.0, get_knock_timeout_sec() - _knock_timer)
