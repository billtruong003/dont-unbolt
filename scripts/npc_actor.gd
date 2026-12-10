class_name NpcActor
extends Node3D

const MESH_DIR := "res://assets/models/npc_casual/mesh/"
const TEX_DIR := "res://assets/models/npc_casual/tex/"
const PARCEL_PATH := "res://assets/models/props/cardboard_box_small.glb"

var _rig_root: Node3D = null
var _skeletons: Array[Skeleton3D] = []
var _base_y: float = 0.0
var _time: float = 0.0
var _arm_pose_dir: float = 1.0


func _process(delta: float) -> void:
	if not visible or _rig_root == null:
		return
	_time += delta
	_rig_root.position.y = _base_y + sin(_time * 2.0) * 0.009
	_rig_root.rotation.y = sin(_time * 0.85) * 0.035
	var head_yaw := sin(_time * 0.65) * 0.06
	var head_pitch := sin(_time * 1.1) * 0.03
	for sk in _skeletons:
		if not is_instance_valid(sk):
			continue
		var hi := sk.find_bone("Head")
		if hi >= 0:
			var base_q := sk.get_bone_rest(hi).basis.get_rotation_quaternion()
			sk.set_bone_pose_rotation(hi, base_q * Quaternion.from_euler(Vector3(head_pitch, head_yaw, 0.0)))


func show_npc(model_path: String) -> void:
	hide_npc()
	_rig_root = Node3D.new()
	_rig_root.name = "NpcVisualRoot"
	add_child(_rig_root)

	var spec := _resolve_outfit(model_path)
	var target_h: float = float(spec["height"])
	var sc := target_h / 1.82
	_rig_root.scale = Vector3.ONE * sc
	_base_y = 0.0
	_rig_root.position = Vector3(0.0, _base_y, 0.0)

	var sd := get_node_or_null("/root/ShaderDirector")
	var psx_shader := load("res://shaders/psx_surface.gdshader") as Shader

	for part in spec["parts"]:
		var fbx := load(MESH_DIR + str(part["mesh"])) as PackedScene
		if fbx == null:
			continue
		var inst := fbx.instantiate() as Node3D
		_rig_root.add_child(inst)
		var tex := load(TEX_DIR + str(part["tex"])) as Texture2D
		var tint: Color = part.get("tint", Color.WHITE)
		var hide_sub: String = str(part.get("hide", ""))
		var use_uv2: bool = bool(part.get("uv2", false))
		var alpha_cut: float = float(part.get("alpha", 0.0))
		_prepare_part(inst, psx_shader, tex, tint, hide_sub, use_uv2, alpha_cut)

	if bool(spec.get("parcel", false)):
		var box_packed := load(PARCEL_PATH) as PackedScene
		if box_packed != null:
			var parcel := box_packed.instantiate() as Node3D
			parcel.scale = Vector3.ONE * 0.42
			parcel.position = Vector3(0.0, 1.02, 0.24)
			add_child(parcel)
			if sd != null:
				sd.apply_psx_to_tree(parcel)

	_apply_relaxed_pose()
	visible = true


func hide_npc() -> void:
	_skeletons.clear()
	for child in get_children():
		child.queue_free()
	_rig_root = null
	visible = false


func is_facing_door() -> bool:
	if not visible or _rig_root == null:
		return false
	return global_basis.z.normalized().dot(Vector3(0.0, 0.0, 1.0)) > 0.7


func _prepare_part(node: Node, psx_shader: Shader, tex: Texture2D, tint: Color, hide_sub: String, use_uv2: bool, alpha_cut: float) -> void:
	var stk: Array[Node] = [node]
	while not stk.is_empty():
		var cur: Node = stk.pop_back()
		if cur is Skeleton3D:
			_skeletons.append(cur as Skeleton3D)
		elif cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			if not hide_sub.is_empty() and mi.name.contains(hide_sub):
				mi.visible = false
				continue
			if mi.mesh != null and psx_shader != null:
				for i in range(mi.mesh.get_surface_count()):
					var sm := ShaderMaterial.new()
					sm.shader = psx_shader
					if tex != null:
						sm.set_shader_parameter("albedo_tex", tex)
					sm.set_shader_parameter("albedo_color", tint)
					sm.set_shader_parameter("use_uv2", use_uv2)
					sm.set_shader_parameter("alpha_scissor_threshold", alpha_cut)
					sm.set_shader_parameter("texel_snap_size", 256.0)
					mi.set_surface_override_material(i, sm)
		for ch in cur.get_children():
			stk.append(ch)


func _apply_relaxed_pose() -> void:
	# Relax arms downward relative to Skeleton3D rest pose
	for sk in _skeletons:
		for pair in [
			["LeftArm", Vector3(0.0, 0.0, deg_to_rad(-65.0))],
			["RightArm", Vector3(0.0, 0.0, deg_to_rad(-65.0))],
			["LeftForeArm", Vector3(0.0, deg_to_rad(14.0), deg_to_rad(-10.0))],
			["RightForeArm", Vector3(0.0, deg_to_rad(-14.0), deg_to_rad(-10.0))],
		]:
			var idx := sk.find_bone(str(pair[0]))
			if idx >= 0:
				var rq := sk.get_bone_rest(idx).basis.get_rotation_quaternion()
				sk.set_bone_pose_rotation(idx, rq * Quaternion.from_euler(pair[1] as Vector3))


func _resolve_outfit(model_path: String) -> Dictionary:
	if model_path.contains("Farmer_Elder") or model_path.contains("di_nam"):
		return {
			"height": 1.62,
			"parcel": false,
			"parts": [
				{"mesh": "npc_body_01f_lod2.fbx", "tex": "npc_body_01f_01_01_c_uv1.png", "tint": Color(0.95, 0.90, 0.86), "uv2": true},
				{"mesh": "npc_csl_coat_01_lod2.fbx", "tex": "npc_csl_coat_01_01_02_c.png", "tint": Color(0.76, 0.68, 0.56)},
				{"mesh": "npc_csl_pants_01f_lod2.fbx", "tex": "npc_csl_pants_01f_01_01_c.png", "tint": Color(0.32, 0.30, 0.28)},
				{"mesh": "npc_csl_shoe_01_lod2.fbx", "tex": "npc_csl_shoe_01_02_01_c.png", "tint": Color(0.38, 0.32, 0.28)},
				{"mesh": "npc_haircut_d_01_lod2.fbx", "tex": "npc_hair_01_c.png", "tint": Color(0.48, 0.48, 0.50), "alpha": 0.35},
			],
		}
	if model_path.contains("survivor_a") or model_path.contains("hoang"):
		return {
			"height": 1.82,
			"parcel": false,
			"parts": [
				{"mesh": "npc_body_01m_lod2.fbx", "tex": "npc_body_01m_01_01_c_uv1.png", "tint": Color(0.96, 0.90, 0.86), "uv2": true},
				{"mesh": "npc_csl_tshirt_01m_lod2.fbx", "tex": "npc_csl_tshirt_01m_01_02_c.png", "tint": Color(0.38, 0.52, 0.72)},
				{"mesh": "npc_csl_pants_01_lod2.fbx", "tex": "npc_csl_pants_01_01_01_c.png", "tint": Color(0.24, 0.26, 0.30)},
				{"mesh": "npc_csl_shoe_02_lod2.fbx", "tex": "npc_csl_shoe_02_01_01_c.png", "tint": Color(0.85, 0.85, 0.85)},
				{"mesh": "npc_haircut_a_01_lod2.fbx", "tex": "npc_hair_01_c.png", "tint": Color(0.14, 0.13, 0.12), "alpha": 0.35},
			],
		}
	if model_path.contains("survivor_b") or model_path.contains("chi_lan"):
		return {
			"height": 1.67,
			"parcel": false,
			"parts": [
				{"mesh": "npc_body_01f_lod2.fbx", "tex": "npc_body_01f_01_01_c_uv1.png", "tint": Color(0.98, 0.92, 0.88), "uv2": true},
				{"mesh": "npc_csl_raglanrolled_01f_lod2.fbx", "tex": "npc_csl_raglan_01f_01_01bw_c.png", "tint": Color(0.88, 0.16, 0.16)},
				{"mesh": "npc_csl_skirt_01_lod2.fbx", "tex": "npc_csl_skirt_01_01_01bw_c.png", "tint": Color(0.24, 0.22, 0.26)},
				{"mesh": "npc_csl_shoe_01_lod2.fbx", "tex": "npc_csl_shoe_01_02_01_c.png", "tint": Color(0.26, 0.14, 0.14)},
				{"mesh": "npc_haircut_c_01_lod2.fbx", "tex": "npc_hair_01_c.png", "tint": Color(0.12, 0.10, 0.10), "alpha": 0.35},
			],
		}
	# Default: Anh Hau Shipper (green hoodie + cap + delivery backpack + parcel)
	return {
		"height": 1.76,
		"parcel": true,
		"parts": [
			{"mesh": "npc_body_01m_lod2.fbx", "tex": "npc_body_01m_01_01_c_uv1.png", "tint": Color(0.94, 0.88, 0.84), "uv2": true},
			{"mesh": "npc_csl_hoodie_01_lod2.fbx", "tex": "npc_csl_hoodie_01_01_01bw_c.png", "tint": Color(0.16, 0.66, 0.34), "hide": "cape_02"},
			{"mesh": "npc_csl_cap_01_lod2.fbx", "tex": "npc_csl_cap_01_01_01bw_c.png", "tint": Color(0.14, 0.56, 0.28)},
			{"mesh": "npc_csl_backpack_01_lod2.fbx", "tex": "npc_csl_backpack_01_01_01_c.png", "tint": Color(0.22, 0.52, 0.30)},
			{"mesh": "npc_csl_pants_02_lod2.fbx", "tex": "npc_csl_pants_02_01_01bw_c.png", "tint": Color(0.26, 0.28, 0.32)},
			{"mesh": "npc_csl_shoe_02_lod2.fbx", "tex": "npc_csl_shoe_02_01_01_c.png", "tint": Color(0.4, 0.4, 0.42)},
			{"mesh": "npc_haircut_a_02h_lod2.fbx", "tex": "npc_hair_01_c.png", "tint": Color(0.14, 0.13, 0.12), "alpha": 0.35},
		],
	}
