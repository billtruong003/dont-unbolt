class_name Interactable
extends Area3D

signal interacted(actor: Node)
signal interact_started(actor: Node)
signal interact_progressed(ratio: float)
signal interact_canceled()

@export var prompt_text: String = "[E] Tương tác"
@export var hold_duration: float = 0.0
@export var enabled: bool = true
@export var decay_on_cancel: bool = false
@export var decay_rate: float = 0.30

var banked_ratio: float = 0.0
var _being_held: bool = false
var _precheck: Callable = Callable()


func _ready() -> void:
	collision_layer = 4
	collision_mask = 0
	monitoring = false
	monitorable = true


func _process(delta: float) -> void:
	if not _being_held and decay_on_cancel and banked_ratio > 0.0:
		banked_ratio = maxf(0.0, banked_ratio - decay_rate * delta)
		interact_progressed.emit(banked_ratio)


func set_hold_precheck(fn: Callable) -> void:
	_precheck = fn


func can_interact(_ctx: Dictionary = {}) -> bool:
	return enabled


func on_interact_start(actor: Node) -> void:
	if _precheck.is_valid() and not bool(_precheck.call(actor)):
		_being_held = false
		return
	_being_held = hold_duration > 0.0
	interact_started.emit(actor)
	if hold_duration <= 0.0:
		on_interact_complete(actor)


func on_interact_progress(t: float) -> void:
	if not _being_held and _precheck.is_valid():
		return
	banked_ratio = clampf(t, 0.0, 1.0)
	interact_progressed.emit(banked_ratio)


func on_interact_complete(actor: Node) -> void:
	if hold_duration > 0.0 and not _being_held and _precheck.is_valid():
		return
	_being_held = false
	banked_ratio = 0.0
	interacted.emit(actor)


func on_interact_cancel() -> void:
	_being_held = false
	if not decay_on_cancel:
		banked_ratio = 0.0
	interact_canceled.emit()
