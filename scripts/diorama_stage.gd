class_name DioramaStage
extends Node3D

@onready var _sub_viewport: SubViewport = get_node_or_null("SubViewport")
@onready var _cam: Camera3D = get_node_or_null("SubViewport/Cam")

var _channel_markers: Dictionary = {}
var _active_channel: int = 1
var _crt_material: ShaderMaterial = null
var _glitch_timer: float = 0.0
var _weeping_swapped: bool = false

var _knob: Node3D = null
var _dial_needle: Node3D = null
var _lock_led: MeshInstance3D = null
var _neg_led: MeshInstance3D = null
var _lock_mat: StandardMaterial3D = null
var _neg_mat: StandardMaterial3D = null
var _ch_btns: Array[MeshInstance3D] = []
var _btn_mats: Array[StandardMaterial3D] = []
var _btn_base_z: Array[float] = []
var _ch3_flicker_active: bool = false
var _ch3_light: Light3D = null
var _anim_t: float = 0.0


func _ready() -> void:
	if _sub_viewport != null:
		_sub_viewport.size = Vector2i(480, 360)
		_sub_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	if _cam != null:
		_cam.cull_mask = 1
	_bind_tuner_deck()


func _process(delta: float) -> void:
	_anim_t += delta
	if _ch3_light != null and is_instance_valid(_ch3_light):
		if _ch3_flicker_active:
			var wave := sin(_anim_t * 23.0) + 0.6 * sin(_anim_t * 41.0)
			_ch3_light.light_energy = 2.1 if wave > 0.15 else 0.12
		else:
			_ch3_light.light_energy = 1.65


func _bind_tuner_deck() -> void:
	var rig_root := get_parent()
	if rig_root == null:
		return
	var v4_rig := rig_root.find_child("H01_CrtTunerRig", true, false)
	var search_root: Node = v4_rig if v4_rig != null else rig_root.get_node_or_null("TunerDeck")
	if search_root == null:
		return
	_knob = search_root.find_child("TuningKnob", true, false) as Node3D
	_dial_needle = search_root.find_child("DialNeedle", true, false) as Node3D
	_lock_led = search_root.find_child("Led_Lock", true, false) as MeshInstance3D
	if _lock_led == null:
		_lock_led = search_root.find_child("LockLed", true, false) as MeshInstance3D
	_neg_led = search_root.find_child("Led_Neg", true, false) as MeshInstance3D
	if _lock_led != null:
		_lock_mat = StandardMaterial3D.new()
		_lock_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_lock_led.set_surface_override_material(0, _lock_mat)
	if _neg_led != null:
		_neg_mat = StandardMaterial3D.new()
		_neg_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_neg_led.set_surface_override_material(0, _neg_mat)
	_ch_btns.clear()
	_btn_mats.clear()
	_btn_base_z.clear()
	for i in range(1, 5):
		var b := search_root.find_child("Btn_CH%d" % i, true, false) as MeshInstance3D
		if b == null:
			b = search_root.find_child("ChBtn%d" % i, true, false) as MeshInstance3D
		if b != null:
			var bm := StandardMaterial3D.new()
			bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			b.set_surface_override_material(0, bm)
			_ch_btns.append(b)
			_btn_mats.append(bm)
			_btn_base_z.append(b.position.z)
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
		_knob.rotation.z = lerpf(PI * 1.35, -PI * 1.35, norm_f)
	if _dial_needle != null:
		_dial_needle.position.x = lerpf(-0.18, 0.01, norm_f)
	if _lock_led != null and _lock_mat != null:
		_lock_led.set_surface_override_material(0, _lock_mat)
		if clarity >= 0.85 and not in_neg:
			_lock_mat.albedo_color = Color(0.18, 0.96, 0.42)
		else:
			_lock_mat.albedo_color = Color(0.32, 0.28, 0.14)
	if _neg_led != null and _neg_mat != null:
		_neg_led.set_surface_override_material(0, _neg_mat)
		_neg_mat.albedo_color = Color(1.0, 0.14, 0.10) if in_neg else Color(0.24, 0.08, 0.08)
	for i in range(_ch_btns.size()):
		var btn := _ch_btns[i]
		var active := (i + 1) == ch
		var bz: float = _btn_base_z[i] if i < _btn_base_z.size() else 0.222
		btn.position.z = (bz - 0.007) if active else bz
		if i < _btn_mats.size():
			btn.set_surface_override_material(0, _btn_mats[i])
			_btn_mats[i].albedo_color = Color(0.95, 0.68, 0.22) if active else Color(0.24, 0.26, 0.28)


func can_weeping_angel_swap() -> bool:
	return _glitch_timer > 0.35 or (_crt_material != null and float(_crt_material.get_shader_parameter("static_amount")) > 0.5)


func mark_weeping_swapped(swapped: bool) -> void:
	_weeping_swapped = swapped


func apply_case_evidence(case_data: Dictionary, dioramas_root: Node3D) -> void:
	if dioramas_root == null or case_data.is_empty():
		_ch3_flicker_active = false
		return
	var npc := case_data.get("npc") as NpcProfile
	if npc == null:
		return
	var ev_ok := bool(case_data.get("evidence_ok", true))
	var doppel := bool(case_data.get("doppelganger", false))

	var moto := dioramas_root.find_child("CH1_ShipperDreamMoto", true, false) as Node3D
	if moto == null:
		moto = dioramas_root.get_node_or_null("DioramaCH1/Moto") as Node3D
	var food_box := dioramas_root.find_child("CH1_ShipperDreamMoto_FoodBox", true, false) as Node3D
	if food_box == null:
		food_box = dioramas_root.get_node_or_null("DioramaCH1/FoodBox") as Node3D
	var ch1_shadow := dioramas_root.get_node_or_null("DoppelShadowCH1") as Node3D
	var shaker := dioramas_root.find_child("C05_NeonGymShaker", true, false) as Node3D
	if shaker == null:
		shaker = dioramas_root.get_node_or_null("DioramaCH3/Bottles") as Node3D
	var crawler := dioramas_root.get_node_or_null("CrawlerAnomalyCH3") as Node3D
	var ch4_doppel := dioramas_root.get_node_or_null("DiNamDoppelCH4") as Node3D
	var ember_ch4 := dioramas_root.get_node_or_null("EmberCH4") as Node3D
	_ch3_light = dioramas_root.get_node_or_null("Light3") as Light3D

	if moto != null:
		moto.visible = ev_ok if (npc.npc_id == &"anh_hau" or npc.npc_id == &"chu_tu") else true
	if food_box != null:
		food_box.visible = (ev_ok and not doppel) if npc.npc_id == &"anh_hau" else true
	if ch1_shadow != null:
		ch1_shadow.visible = doppel and (npc.npc_id == &"anh_hau" or npc.npc_id == &"chu_tu")
	if shaker != null:
		shaker.visible = ev_ok if (npc.npc_id == &"hoang_gymer" or npc.npc_id == &"em_minh") else true
	if crawler != null:
		crawler.visible = doppel and (npc.npc_id == &"chi_lan" or npc.npc_id == &"hoang_gymer" or npc.npc_id == &"em_minh")
	if ch4_doppel != null:
		ch4_doppel.visible = doppel and (npc.npc_id == &"di_nam" or npc.npc_id == &"sv_bach_khoa")
	if ember_ch4 != null and npc.npc_id == &"di_nam":
		ember_ch4.visible = not ev_ok
	_ch3_flicker_active = (npc.npc_id == &"chi_lan" and ev_ok)


func _sync_camera() -> void:
	if _cam == null:
		return
	var marker: Node3D = _channel_markers.get(_active_channel, null)
	if marker != null:
		_cam.global_transform = marker.global_transform
