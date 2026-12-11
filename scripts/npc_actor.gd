@tool
class_name NpcActor
extends Node3D

const DEFAULT_V4_NPC := "res://assets/models_v4/npcs_rigged/NPC_04_AnhHauShipper_Rigged.glb"
const CHARACTER_TEXELS_PER_METER: float = 64.0
const EDITOR_NPC_PATHS: Array[String] = [
	"res://assets/models_v4/npcs_rigged/NPC_01_DiNam_Rigged.glb",
	"res://assets/models_v4/npcs_rigged/NPC_02_HoangGymer_Rigged.glb",
	"res://assets/models_v4/npcs_rigged/NPC_03_ChiLan_Rigged.glb",
	"res://assets/models_v4/npcs_rigged/NPC_04_AnhHauShipper_Rigged.glb",
	"res://assets/models_v4/npcs_rigged/NPC_05_ChuTuXeOm_Rigged.glb",
	"res://assets/models_v4/npcs_rigged/NPC_06_EmMinhSinhVien_Rigged.glb",
	"res://assets/models_v4/npcs_rigged/NPC_07_SinhVienBachKhoa_Rigged.glb",
]

@export_range(-1, 6, 1) var editor_preview_npc_index: int = -1:
	set(value):
		editor_preview_npc_index = value
		if Engine.is_editor_hint():
			_refresh_editor_npc_preview()

var _rig_root: Node3D = null
var _anim_player: AnimationPlayer = null
var _render_layer_mask: int = 1
var _walk_vel: Vector3 = Vector3.ZERO
var _walk_timer: float = 0.0
var _auto_hide_after_walk: bool = false


func _refresh_editor_npc_preview() -> void:
	if editor_preview_npc_index < 0 or editor_preview_npc_index >= EDITOR_NPC_PATHS.size():
		hide_npc()
		return
	show_npc(EDITOR_NPC_PATHS[editor_preview_npc_index])
	if _rig_root != null and DisplayServer.get_name() != "headless":
		var sh := load("res://shaders/psx_surface.gdshader") as Shader
		if sh != null:
			PsxMaterialApplier.apply_recursive(_rig_root, sh)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if _walk_timer > 0.0 and _rig_root != null:
		_walk_timer = maxf(0.0, _walk_timer - delta)
		position += _walk_vel * delta
		if _walk_timer <= 0.0 and _auto_hide_after_walk:
			_auto_hide_after_walk = false
			position = Vector3.ZERO
			rotation = Vector3.ZERO
			hide_npc()


func show_npc(model_path: String, initial_anim: StringName = &"01_Idle_Creepy", layer_mask: int = 1) -> void:
	hide_npc()
	position = Vector3.ZERO
	rotation = Vector3.ZERO
	_walk_timer = 0.0
	_auto_hide_after_walk = false
	_render_layer_mask = layer_mask

	var resolved := _resolve_v4_path(model_path)
	var packed := load(resolved) as PackedScene
	if packed == null:
		packed = load(DEFAULT_V4_NPC) as PackedScene
	if packed == null:
		return

	_rig_root = packed.instantiate() as Node3D
	_rig_root.name = "NpcVisualRoot"
	add_child(_rig_root)

	var sd := get_node_or_null("/root/ShaderDirector")
	if sd != null:
		sd.apply_psx_to_tree(_rig_root)
		_match_character_materials(_rig_root)

	_anim_player = _find_anim_player(_rig_root)
	set_render_layers(_render_layer_mask)
	play_anim(initial_anim)
	visible = true


static func _match_character_materials(rig: Node) -> void:
	for node: Node in rig.find_children("*", "MeshInstance3D", true, false):
		var piece := node as MeshInstance3D
		if piece.mesh == null:
			continue
		for surface: int in range(piece.mesh.get_surface_count()):
			var material := piece.get_active_material(surface) as ShaderMaterial
			if material != null and material.shader != null and material.shader.resource_path == "res://shaders/psx_surface.gdshader":
				piece.set_instance_shader_parameter("texels_per_meter", CHARACTER_TEXELS_PER_METER)
				break


func play_anim(anim_name: StringName, speed: float = 1.0, loop_override: int = -1) -> void:
	if _anim_player == null or not is_instance_valid(_anim_player):
		return
	var target := String(anim_name)
	if not _anim_player.has_animation(target):
		var list := _anim_player.get_animation_list()
		if list.is_empty():
			return
		target = list[0]
	var anim := _anim_player.get_animation(target)
	if anim != null:
		if loop_override == 1 or (loop_override == -1 and not target.contains("Jumpscare")):
			anim.loop_mode = Animation.LOOP_LINEAR
		elif loop_override == 0:
			anim.loop_mode = Animation.LOOP_NONE
	_anim_player.play(target, 0.15, speed)


func walk_away_and_hide(dir_world: Vector3, duration: float = 1.8) -> void:
	if _rig_root == null:
		hide_npc()
		return
	var flat := Vector3(dir_world.x, 0.0, dir_world.z)
	if flat.length_squared() < 0.001:
		flat = Vector3(-1.0, 0.0, 0.0)
	flat = flat.normalized()
	_rig_root.rotation.y = atan2(flat.x, flat.z)
	play_anim(&"02_Walk", 1.05, 1)
	_walk_vel = flat * 1.45
	_walk_timer = duration
	_auto_hide_after_walk = true


func set_render_layers(mask: int) -> void:
	_render_layer_mask = mask
	if _rig_root == null:
		return
	var stk: Array[Node] = [_rig_root]
	while not stk.is_empty():
		var cur: Node = stk.pop_back()
		if cur is MeshInstance3D:
			(cur as MeshInstance3D).layers = mask
		for c in cur.get_children():
			stk.append(c)


func hide_npc() -> void:
	_anim_player = null
	_walk_timer = 0.0
	_auto_hide_after_walk = false
	for child in get_children():
		child.queue_free()
	_rig_root = null
	visible = false


func is_facing_door() -> bool:
	if not visible or _rig_root == null:
		return false
	return global_basis.z.normalized().dot(Vector3(0.0, 0.0, 1.0)) > 0.7


func _find_anim_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for c in node.get_children():
		var found := _find_anim_player(c)
		if found != null:
			return found
	return null


func _resolve_v4_path(model_path: String) -> String:
	if model_path.begins_with("res://assets/models_v4/") and ResourceLoader.exists(model_path):
		return model_path
	if model_path.contains("Farmer_Elder") or model_path.contains("DiNam") or model_path.contains("di_nam"):
		return "res://assets/models_v4/npcs_rigged/NPC_01_DiNam_Rigged.glb"
	if model_path.contains("survivor_a") or model_path.contains("Hoang") or model_path.contains("hoang"):
		return "res://assets/models_v4/npcs_rigged/NPC_02_HoangGymer_Rigged.glb"
	if model_path.contains("survivor_b") or model_path.contains("ChiLan") or model_path.contains("chi_lan"):
		return "res://assets/models_v4/npcs_rigged/NPC_03_ChiLan_Rigged.glb"
	if model_path.contains("ChuTu") or model_path.contains("chu_tu"):
		return "res://assets/models_v4/npcs_rigged/NPC_05_ChuTuXeOm_Rigged.glb"
	if model_path.contains("EmMinh") or model_path.contains("em_minh"):
		return "res://assets/models_v4/npcs_rigged/NPC_06_EmMinhSinhVien_Rigged.glb"
	if model_path.contains("BachKhoa") or model_path.contains("bach_khoa"):
		return "res://assets/models_v4/npcs_rigged/NPC_07_SinhVienBachKhoa_Rigged.glb"
	return DEFAULT_V4_NPC
