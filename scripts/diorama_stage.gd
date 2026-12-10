class_name DioramaStage
extends Node3D

@onready var _sub_viewport: SubViewport = get_node_or_null("SubViewport")
@onready var _cam: Camera3D = get_node_or_null("SubViewport/Cam")

var _channel_markers: Dictionary = {} # int -> Node3D
var _active_channel: int = 1
var _crt_material: ShaderMaterial = null
var _glitch_timer: float = 0.0
var _weeping_swapped: bool = false

var _knob: Node3D = null
var _dial_needle: Node3D = null
var _lock_led: MeshInstance3D = null
var _lock_mat: StandardMaterial3D = null
var _ch_btns: Array[MeshInstance3D] = []
var _btn_mats: Array[StandardMaterial3D] = []


func _ready() -> void:
	if _sub_viewport != null:
		_sub_viewport.size = Vector2i(480, 360)
		_sub_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	if _cam != null:
		_cam.cull_mask = 1
	_bind_tuner_deck()


func _bind_tuner_deck() -> void:
	var deck := get_parent().get_node_or_null("TunerDeck") if get_parent() != null else null
	if deck == null:
		return
	_knob = deck.get_node_or_null("TuningKnob") as Node3D
	_dial_needle = deck.get_node_or_null("DialNeedle") as Node3D
	_lock_led = deck.get_node_or_null("LockLed") as MeshInstance3D
	if _lock_led != null:
		_lock_mat = StandardMaterial3D.new()
		_lock_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_lock_led.set_surface_override_material(0, _lock_mat)
	_ch_btns.clear()
	_btn_mats.clear()
	for i in range(1, 5):
		var b := deck.get_node_or_null("ChBtn%d" % i) as MeshInstance3D
		if b != null:
			var bm := StandardMaterial3D.new()
			bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			b.set_surface_override_material(0, bm)
			_ch_btns.append(b)
			_btn_mats.append(bm)
	update_tuner_hardware(_active_channel, 50.0, 0.0, false)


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
	var static_amt: float = lerpf(0.78, 0.02, clampf(clarity, 0.0, 1.0))
	if glitch_active > 0.0:
		static_amt = maxf(static_amt, 0.58)
	_crt_material.set_shader_parameter("static_amount", static_amt)
	_crt_material.set_shader_parameter("red_tint", 0.85 if (in_neg or glitch_active > 0.0) else 0.0)
	_crt_material.set_shader_parameter("glitch_burst", 0.72 if glitch_active > 0.0 else (0.28 if in_neg else 0.0))


func update_tuner_hardware(ch: int, freq: float, clarity: float, in_neg: bool) -> void:
	var norm_f := clampf(freq / 100.0, 0.0, 1.0)
	if _knob != null:
		_knob.rotation.z = lerpf(PI * 1.4, -PI * 1.4, norm_f)
	if _dial_needle != null:
		_dial_needle.position.x = lerpf(-0.095, 0.115, norm_f)
	if _lock_led != null and _lock_mat != null:
		_lock_led.set_surface_override_material(0, _lock_mat)
		if in_neg:
			_lock_mat.albedo_color = Color(1.0, 0.15, 0.12)
		elif clarity >= 0.85:
			_lock_mat.albedo_color = Color(0.18, 0.96, 0.42)
		else:
			_lock_mat.albedo_color = Color(0.92, 0.64, 0.16)
	for i in range(_ch_btns.size()):
		var btn := _ch_btns[i]
		var active := (i + 1) == ch
		btn.position.z = 0.209 if active else 0.215
		if i < _btn_mats.size():
			btn.set_surface_override_material(0, _btn_mats[i])
			_btn_mats[i].albedo_color = Color(0.22, 0.92, 0.58) if active else Color(0.24, 0.26, 0.28)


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
	var food_box := dioramas_root.get_node_or_null("DioramaCH1/FoodBox") as Node3D
	var ch1_shadow := dioramas_root.get_node_or_null("DioramaCH1/DoppelShadow") as Node3D
	var bottles := dioramas_root.get_node_or_null("DioramaCH3/Bottles") as Node3D
	var crawler := dioramas_root.get_node_or_null("DioramaCH3/CrawlerAnomaly") as Node3D
	var ch4_doppel := dioramas_root.get_node_or_null("DioramaCH4/DiNamDoppel") as Node3D
	if moto != null:
		moto.visible = ev_ok if npc.npc_id == &"anh_hau" else true
	if food_box != null:
		food_box.visible = (ev_ok and not doppel) if npc.npc_id == &"anh_hau" else true
	if ch1_shadow != null:
		ch1_shadow.visible = doppel and npc.npc_id == &"anh_hau"
	if bottles != null:
		bottles.visible = ev_ok if npc.npc_id == &"hoang_gymer" else true
	if crawler != null:
		crawler.visible = doppel and npc.npc_id == &"chi_lan"
	if ch4_doppel != null:
		ch4_doppel.visible = doppel and npc.npc_id == &"di_nam"


func _sync_camera() -> void:
	if _cam == null:
		return
	var marker: Node3D = _channel_markers.get(_active_channel, null)
	if marker != null:
		_cam.global_transform = marker.global_transform
