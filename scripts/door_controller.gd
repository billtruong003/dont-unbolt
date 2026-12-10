class_name DoorController
extends Node3D

signal door_opened_changed(is_open: bool)
signal peephole_requested()

@onready var _pivot: Node3D = get_node_or_null("DoorPivot")
@onready var _peephole_interact: Interactable = get_node_or_null("DoorPivot/PeepholeInteract")
@onready var _handle_interact: Interactable = get_node_or_null("DoorPivot/DoorHandleInteract")
@onready var _peephole_anchor: Node3D = get_node_or_null("PeepholeAnchor")
@onready var _npc_spot: Node3D = get_node_or_null("NpcSpot")

var is_open: bool = false
var _target_angle: float = 0.0
var _knocking: bool = false
var _knock_timer: float = 0.0


func _ready() -> void:
	if _peephole_interact != null:
		_peephole_interact.prompt_text = "[E] Soi Lo Nhin Trom"
		_peephole_interact.interacted.connect(_on_peephole_interacted)
	if _handle_interact != null:
		_handle_interact.prompt_text = "[E] Mo Cua Sat"
		_handle_interact.interacted.connect(_on_handle_interacted)


func _process(delta: float) -> void:
	if _pivot != null:
		_pivot.rotation.y = lerpf(_pivot.rotation.y, _target_angle, minf(1.0, delta * 8.0))
	if _knocking:
		_knock_timer += delta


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
	is_open = open_state
	_target_angle = deg_to_rad(85.0) if is_open else 0.0
	if _handle_interact != null:
		_handle_interact.prompt_text = "[E] Dong Cua Sat" if is_open else "[E] Mo Cua Sat"
	door_opened_changed.emit(is_open)


func set_knocking(active: bool) -> void:
	_knocking = active
	_knock_timer = 0.0


func get_peephole_anchor() -> Node3D:
	return _peephole_anchor


func get_npc_spot() -> Node3D:
	return _npc_spot
