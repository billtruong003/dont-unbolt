class_name NpcActor
extends Node3D

const PARCEL_PATH := "res://assets/models/props/cardboard_box_small.glb"

var _current_model: Node3D = null
var _prop_extra: Node3D = null
var _base_y: float = 0.0
var _time: float = 0.0


func _process(delta: float) -> void:
	if not visible or _current_model == null:
		return
	_time += delta
	_current_model.position.y = _base_y + sin(_time * 2.1) * 0.012
	_current_model.rotation.y = sin(_time * 0.9) * 0.04


func show_npc(model_path: String) -> void:
	hide_npc()
	var packed := load(model_path) as PackedScene
	if packed == null:
		return
	_current_model = packed.instantiate() as Node3D
	add_child(_current_model)

	var tint := Color(1.0, 1.0, 1.0, 1.0)
	var target_scale := 1.0
	var y_offset := 0.0
	var add_parcel := false

	if model_path.contains("Farmer_Elder"):
		target_scale = 0.88
		y_offset = -0.022
		tint = Color(0.94, 0.90, 0.84, 1.0)
	elif model_path.contains("survivor_a"):
		target_scale = 0.98
		tint = Color(0.68, 0.80, 0.96, 1.0)
	elif model_path.contains("survivor_b"):
		target_scale = 0.96
		tint = Color(1.0, 0.56, 0.56, 1.0)
	elif model_path.contains("cop"):
		target_scale = 0.94
		tint = Color(0.45, 0.86, 0.58, 1.0)
		add_parcel = true

	_current_model.scale = Vector3.ONE * target_scale
	_base_y = y_offset
	_current_model.position = Vector3(0.0, _base_y, 0.0)

	if add_parcel:
		var box_packed := load(PARCEL_PATH) as PackedScene
		if box_packed != null:
			_prop_extra = box_packed.instantiate() as Node3D
			_prop_extra.scale = Vector3.ONE * 0.42
			_prop_extra.position = Vector3(0.0, 1.02, 0.24)
			add_child(_prop_extra)

	var sd := get_node_or_null("/root/ShaderDirector")
	if sd != null:
		sd.apply_psx_to_tree(self)
	_apply_tint(_current_model, tint)
	visible = true


func hide_npc() -> void:
	if _current_model != null and is_instance_valid(_current_model):
		_current_model.queue_free()
		_current_model = null
	if _prop_extra != null and is_instance_valid(_prop_extra):
		_prop_extra.queue_free()
		_prop_extra = null
	visible = false


func is_facing_door() -> bool:
	if not visible or _current_model == null:
		return false
	# Door peephole is in +Z relative to NpcSpot; verify actor forward (+Z) aims toward door
	return global_basis.z.normalized().dot(Vector3(0.0, 0.0, 1.0)) > 0.7


func _apply_tint(node: Node, tint: Color) -> void:
	if tint == Color.WHITE:
		return
	var stk: Array[Node] = [node]
	while not stk.is_empty():
		var cur: Node = stk.pop_back()
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			for i in range(mi.mesh.get_surface_count() if mi.mesh != null else 0):
				var sm := mi.get_surface_override_material(i) as ShaderMaterial
				if sm != null:
					var old_c: Color = sm.get_shader_parameter("albedo_color")
					sm.set_shader_parameter("albedo_color", old_c * tint)
		for c in cur.get_children():
			stk.append(c)
