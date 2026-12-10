class_name DioramaStage
extends Node3D

@onready var _sub_viewport: SubViewport = get_node_or_null("SubViewport")
@onready var _cam: Camera3D = get_node_or_null("SubViewport/Cam")

var _channel_markers: Dictionary = {} # int -> Node3D
var _active_channel: int = 1
var _crt_material: ShaderMaterial = null
var _glitch_timer: float = 0.0
var _weeping_swapped: bool = false


func _ready() -> void:
	if _sub_viewport != null:
		_sub_viewport.size = Vector2i(320, 240)
		_sub_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	if _cam != null:
		_cam.cull_mask = 1


func register_channel_marker(ch: int, marker: Node3D) -> void:
	_channel_markers[ch] = marker
	if ch == _active_channel:
		_sync_camera()


func bind_crt_material(mat: ShaderMaterial) -> void:
	_crt_material = mat


func set_active_channel(ch: int) -> void:
	_active_channel = clampi(ch, 1, 4)
	_sync_camera()


func update_crt_fx(clarity: float, in_neg: bool, glitch_active: float) -> void:
	_glitch_timer = glitch_active
	if _crt_material == null:
		return
	var static_amt: float = lerpf(0.85, 0.06, clampf(clarity, 0.0, 1.0))
	if glitch_active > 0.0:
		static_amt = maxf(static_amt, 0.62)
	_crt_material.set_shader_parameter("static_amount", static_amt)
	_crt_material.set_shader_parameter("red_tint", 0.85 if (in_neg or glitch_active > 0.0) else 0.0)
	_crt_material.set_shader_parameter("glitch_burst", 0.75 if glitch_active > 0.0 else (0.3 if in_neg else 0.0))


func can_weeping_angel_swap() -> bool:
	return _glitch_timer > 0.35 or (_crt_material != null and float(_crt_material.get_shader_parameter("static_amount")) > 0.5)


func mark_weeping_swapped(swapped: bool) -> void:
	_weeping_swapped = swapped


func apply_case_evidence(case_data: Dictionary, dioramas_root: Node3D) -> void:
	if dioramas_root == null or case_data.is_empty():
		return
	var npc := case_data.get("npc") as NpcProfile
	if npc == null:
		return
	var ev_ok := bool(case_data.get("evidence_ok", true))
	var doppel := bool(case_data.get("doppelganger", false))
	var moto := dioramas_root.get_node_or_null("DioramaCH1/Moto") as Node3D
	var bottles := dioramas_root.get_node_or_null("DioramaCH3/Bottles") as Node3D
	var crawler := dioramas_root.get_node_or_null("DioramaCH3/CrawlerAnomaly") as Node3D
	if moto != null:
		moto.visible = ev_ok if npc.npc_id == &"anh_hau" else true
	if bottles != null:
		bottles.visible = ev_ok if npc.npc_id == &"hoang_gymer" else true
	if crawler != null:
		crawler.visible = doppel and npc.npc_id == &"chi_lan"


func _sync_camera() -> void:
	if _cam == null:
		return
	var marker: Node3D = _channel_markers.get(_active_channel, null)
	if marker != null:
		_cam.global_transform = marker.global_transform
