class_name DoorController
extends Node3D

signal door_opened_changed(is_open: bool)
signal peephole_requested()

@onready var _pivot: Node3D = get_node_or_null("DoorPivot")
@onready var _peephole_interact: Interactable = get_node_or_null("DoorPivot/PeepholeInteract")
@onready var _handle_interact: Interactable = get_node_or_null("DoorPivot/DoorHandleInteract")
@onready var _peephole_anchor: Node3D = get_node_or_null("PeepholeAnchor")
@onready var _npc_spot: Node3D = get_node_or_null("NpcSpot")

const KNOCK_TIMEOUT_SEC: float = 24.0

var is_open: bool = false
var active_case: Dictionary = {}
var _target_angle: float = 0.0
var _knocking: bool = false
var _knock_timer: float = 0.0
var _next_knock_sfx: float = 5.5
var _npc_actor: NpcActor = null
var _social: SocialDeduction = null
var _dm: DefenseManager = null


func bind_deduction(npc_actor: NpcActor, social: SocialDeduction, dm: DefenseManager) -> void:
	_npc_actor = npc_actor
	_social = social
	_dm = dm


func present_case(case_data: Dictionary) -> void:
	active_case = case_data
	set_knocking(true)
	var npc := case_data.get("npc") as NpcProfile
	if npc != null:
		if _npc_actor != null:
			_npc_actor.show_npc(npc.model_path)
		var eb := get_node_or_null("/root/EventBus")
		if eb != null:
			eb.door_knock_started.emit(case_data)
			eb.subtitle_requested.emit(npc.display_name, npc.dialogue, 6.0)


func reject_active_case() -> void:
	if active_case.is_empty():
		return
	var data := active_case
	active_case = {}
	set_knocking(false)
	if _npc_actor != null:
		_npc_actor.hide_npc()
	if _social != null:
		_social.resolve_decision(data, false, _dm)


func _ready() -> void:
	if _peephole_interact != null:
		_peephole_interact.prompt_text = "[E] Soi Lỗ Nhìn Trộm"
		_peephole_interact.interacted.connect(_on_peephole_interacted)
	if _handle_interact != null:
		_handle_interact.prompt_text = "[E] Mở Cửa Sắt"
		_handle_interact.interacted.connect(_on_handle_interacted)


func _process(delta: float) -> void:
	if _pivot != null:
		_pivot.rotation.y = lerpf(_pivot.rotation.y, _target_angle, minf(1.0, delta * 8.0))
	if _knocking:
		_knock_timer += delta
		var interval: float = 2.6 if bool(active_case.get("fast_knock", false)) else 5.8
		if _knock_timer >= _next_knock_sfx:
			_next_knock_sfx = _knock_timer + interval
			var audio := get_node_or_null("/root/AudioSynth")
			if audio != null:
				audio.play_sfx(&"door_knock")
		if _knock_timer >= KNOCK_TIMEOUT_SEC and not active_case.is_empty():
			reject_active_case()


func _on_peephole_interacted(actor: Node) -> void:
	peephole_requested.emit()
	if actor is PlayerController:
		var pc := actor as PlayerController
		if pc.mode == &"PEEPHOLE":
			pc.set_mode(&"WALKING")
		else:
			pc.set_mode(&"PEEPHOLE")


func _on_handle_interacted(_actor: Node) -> void:
	toggle_door()


func toggle_door() -> void:
	set_door_open(not is_open)


func set_door_open(open_state: bool) -> void:
	var changed := is_open != open_state
	is_open = open_state
	_target_angle = deg_to_rad(85.0) if is_open else 0.0
	if _handle_interact != null:
		_handle_interact.prompt_text = "[E / Click] Đóng Cửa Sắt" if is_open else "[E / Click] Mở Cửa Sắt"
	if changed:
		var audio := get_node_or_null("/root/AudioSynth")
		if audio != null:
			audio.play_sfx(&"iron_door_creak")
	door_opened_changed.emit(is_open)
	if is_open and not active_case.is_empty():
		var data := active_case
		active_case = {}
		set_knocking(false)
		if _npc_actor != null:
			_npc_actor.hide_npc()
		if _social != null:
			_social.resolve_decision(data, true, _dm)


func set_knocking(active: bool) -> void:
	_knocking = active
	_knock_timer = 0.0
	_next_knock_sfx = 3.5 if bool(active_case.get("fast_knock", false)) else 5.5


func get_peephole_anchor() -> Node3D:
	return _peephole_anchor


func get_npc_spot() -> Node3D:
	return _npc_spot


func get_knock_remaining_sec() -> float:
	if not _knocking or active_case.is_empty():
		return 0.0
	return maxf(0.0, KNOCK_TIMEOUT_SEC - _knock_timer)
