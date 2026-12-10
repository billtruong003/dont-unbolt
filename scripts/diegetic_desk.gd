class_name DiegeticDesk
extends Node3D

@onready var _fan_pivot: Node3D = get_node_or_null("DeskFan")
@onready var _led_dp1: MeshInstance3D = get_node_or_null("LedDP1")
@onready var _led_dp2: MeshInstance3D = get_node_or_null("LedDP2")
@onready var _radar_needle: Node3D = get_node_or_null("RadarNeedle")
@onready var _tea_liquid: Node3D = get_node_or_null("TeaLiquid")
@onready var _tea_mug: Node3D = get_node_or_null("CoffeeMug")
@onready var _tea_interact: Interactable = get_node_or_null("TeaInteract")
@onready var _cig_interact: Interactable = get_node_or_null("CigInteract")
@onready var _blood_stain: Node3D = get_node_or_null("BloodStain")
@onready var _phone_node: Node3D = get_node_or_null("RotaryPhone")
@onready var _alarm_glow: OmniLight3D = get_node_or_null("AlarmGlow")
@onready var _phone_glow: OmniLight3D = get_node_or_null("PhoneGlow")
@onready var _phone_callout: Label3D = get_node_or_null("PhoneCallout")

var _cigs: Array[Node3D] = []
var _time: float = 0.0
var _phone_ringing: bool = false
var _dp1_on: bool = true
var _dp2_on: bool = true
var _led1_mat: StandardMaterial3D = null
var _led2_mat: StandardMaterial3D = null
var _mug_base_pos: Vector3 = Vector3.ZERO
var _drink_anim: float = 0.0


func _ready() -> void:
	for i in range(1, 4):
		var cig := get_node_or_null("Cig%d" % i) as Node3D
		if cig != null:
			_cigs.append(cig)
	if _tea_mug != null:
		_mug_base_pos = _tea_mug.position
	if _blood_stain != null:
		_blood_stain.visible = false
	set_dp_led(1, true)
	set_dp_led(2, true)
	set_tea_cups(1, 2)
	set_cigarettes_left(3)
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.dp_state_changed.connect(func(dp_id: StringName, is_on: bool, _d: float) -> void:
			set_dp_led(1 if dp_id == &"dp1" else 2, is_on)
		)
		eb.radar_tuned.connect(func(_c: int, _f: float, cl: float, _n: bool) -> void:
			set_radar_clarity(cl)
		)
		eb.tea_changed.connect(func(c: int, m: int) -> void: set_tea_cups(c, m))
		eb.cigarette_changed.connect(func(left: int) -> void: set_cigarettes_left(left))
		eb.sleeper_reality_shifted.connect(func(_r: String) -> void: set_blood_stain_visible(true))
		eb.phone_ring_changed.connect(func(r: bool) -> void: set_phone_ringing(r))


func _process(delta: float) -> void:
	_time += delta
	if _fan_pivot != null:
		_fan_pivot.rotation.y = sin(_time * 1.4) * 0.55
	if _phone_ringing and _phone_node != null:
		_phone_node.rotation.z = sin(_time * 42.0) * 0.05
	elif _phone_node != null:
		_phone_node.rotation.z = 0.0
	if _phone_glow != null:
		_phone_glow.visible = _phone_ringing
		if _phone_ringing:
			_phone_glow.light_energy = 1.2 + 0.9 * sin(_time * 8.0)
	if _phone_callout != null:
		_phone_callout.visible = _phone_ringing
		if _phone_ringing:
			_phone_callout.position.y = 1.00 + 0.02 * sin(_time * 6.0)
	var pulse_on := sin(_time * 9.0) > 0.0
	if _led1_mat != null and not _dp1_on:
		_led1_mat.albedo_color = Color(1.0, 0.12, 0.10) if pulse_on else Color(0.28, 0.04, 0.04)
	if _led2_mat != null and not _dp2_on:
		_led2_mat.albedo_color = Color(1.0, 0.12, 0.10) if pulse_on else Color(0.28, 0.04, 0.04)
	if _alarm_glow != null:
		var any_off := (not _dp1_on) or (not _dp2_on)
		_alarm_glow.visible = any_off
		if any_off:
			_alarm_glow.light_energy = 1.55 if pulse_on else 0.15
	if _drink_anim > 0.0 and _tea_mug != null:
		_drink_anim = maxf(0.0, _drink_anim - delta * 1.6)
		var lift := sin(_drink_anim * PI)
		_tea_mug.position = _mug_base_pos + Vector3(0.0, lift * 0.16, lift * 0.12)
		_tea_mug.rotation.x = lift * 0.45
	elif _tea_mug != null:
		_tea_mug.position = _mug_base_pos
		_tea_mug.rotation.x = 0.0


func play_drink_anim() -> void:
	_drink_anim = 1.0


func set_dp_led(dp_idx: int, is_on: bool) -> void:
	if dp_idx == 1:
		_dp1_on = is_on
	else:
		_dp2_on = is_on
	var mesh_node := _led_dp1 if dp_idx == 1 else _led_dp2
	if mesh_node == null:
		return
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.18, 0.92, 0.36) if is_on else Color(1.0, 0.14, 0.12)
	mesh_node.material_override = mat
	if dp_idx == 1:
		_led1_mat = mat
	else:
		_led2_mat = mat


func set_radar_clarity(clarity: float) -> void:
	if _radar_needle != null:
		_radar_needle.rotation.z = lerpf(0.85, -0.85, clampf(clarity, 0.0, 1.0))


func set_tea_cups(cups: int, max_cups: int) -> void:
	if _tea_liquid != null:
		_tea_liquid.visible = cups > 0
		if cups > 0:
			_tea_liquid.position.y = 0.805 + (0.025 if cups >= 2 else 0.012)
	if _tea_interact != null:
		if cups > 0:
			_tea_interact.prompt_text = "[Click / Q] Uống Trà Đá (%d/%d) (+28)" % [cups, max_cups]
		else:
			_tea_interact.prompt_text = "Hết Trà Đá! Ra Máy Nước Sảnh Chờ rót thêm"


func set_cigarettes_left(left: int) -> void:
	for i in range(_cigs.size()):
		_cigs[i].visible = i < left
	if _cig_interact != null:
		if left > 0:
			_cig_interact.prompt_text = "[Click / C] Hút Thuốc Con Ngựa (%d/3) (+45)" % left
		else:
			_cig_interact.prompt_text = "Đã hết thuốc Con Ngựa (0/3)"


func set_blood_stain_visible(vis: bool) -> void:
	if _blood_stain != null:
		_blood_stain.visible = vis


func set_phone_ringing(ringing: bool) -> void:
	_phone_ringing = ringing
