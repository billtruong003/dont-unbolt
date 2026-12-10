class_name Interactable
extends Area3D

signal interacted(actor: Node)
signal interact_started(actor: Node)
signal interact_progressed(ratio: float)
signal interact_canceled()

@export var prompt_text: String = "[E] Tuong tac"
@export var hold_duration: float = 0.0
@export var enabled: bool = true


func _ready() -> void:
	collision_layer = 4 # Physics Layer 3 (Interactable)
	collision_mask = 0
	monitoring = false
	monitorable = true


func can_interact(_ctx: Dictionary = {}) -> bool:
	return enabled


func on_interact_start(actor: Node) -> void:
	interact_started.emit(actor)
	if hold_duration <= 0.0:
		on_interact_complete(actor)


func on_interact_progress(t: float) -> void:
	interact_progressed.emit(clampf(t, 0.0, 1.0))


func on_interact_complete(actor: Node) -> void:
	interacted.emit(actor)


func on_interact_cancel() -> void:
	interact_canceled.emit()
