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

var _cigs: Array[Node3D] = []
var _time: float = 0.0
var _phone_ringing: bool = false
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
		_phone_node.rotation.z = sin(_time * 42.0) * 0.04
	elif _phone_node != null:
		_phone_node.rotation.z = 0.0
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
	var mesh_node := _led_dp1 if dp_idx == 1 else _led_dp2
	if mesh_node == null:
		return
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.18, 0.92, 0.36) if is_on else Color(0.95, 0.14, 0.14)
	mesh_node.material_override = mat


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
			_tea_interact.prompt_text = "[Click / Q] Uong Tra Da (%d/%d) (+28)" % [cups, max_cups]
		else:
			_tea_interact.prompt_text = "Het Tra Da! Ra May Nuoc Sanh Cho rot them"


func set_cigarettes_left(left: int) -> void:
	for i in range(_cigs.size()):
		_cigs[i].visible = i < left
	if _cig_interact != null:
		if left > 0:
			_cig_interact.prompt_text = "[Click / C] Hut Thuoc Con Ngua (%d/3) (+45)" % left
		else:
			_cig_interact.prompt_text = "Da het thuoc Con Ngua (0/3)"


func set_blood_stain_visible(vis: bool) -> void:
	if _blood_stain != null:
		_blood_stain.visible = vis


func set_phone_ringing(ringing: bool) -> void:
	_phone_ringing = ringing
