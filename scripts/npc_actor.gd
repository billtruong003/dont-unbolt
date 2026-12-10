class_name NpcActor
extends Node3D

var _current_model: Node3D = null


func show_npc(model_path: String) -> void:
	hide_npc()
	var packed := load(model_path) as PackedScene
	if packed == null:
		return
	_current_model = packed.instantiate() as Node3D
	add_child(_current_model)
	var sd := get_node_or_null("/root/ShaderDirector")
	if sd != null:
		sd.apply_psx_to_tree(_current_model)
	visible = true


func hide_npc() -> void:
	if _current_model != null and is_instance_valid(_current_model):
		_current_model.queue_free()
		_current_model = null
	visible = false
