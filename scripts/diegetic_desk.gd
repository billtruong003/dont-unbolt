class_name DiegeticDesk
extends Node3D

@onready var _fan_node: Node3D = get_node_or_null("DeskFan")
@onready var _alarm_node: Node3D = get_node_or_null("AlarmPanel")
@onready var _tea_mug: Node3D = get_node_or_null("CoffeeMug")
@onready var _thermos: Node3D = get_node_or_null("Kettle")
@onready var _cig_root: Node3D = get_node_or_null("CigPack")
@onready var _phone_node: Node3D = get_node_or_null("RotaryPhone")
@onready var _flashlight_prop: Node3D = get_node_or_null("FlashlightProp")
@onready var _coffee_bonus: Node3D = get_node_or_null("BonusCoffeeCup")
@onready var _tea_interact: Interactable = get_node_or_null("TeaInteract")
@onready var _thermos_interact: Interactable = get_node_or_null("ThermosInteract")
@onready var _lamp_interact: Interactable = get_node_or_null("LampInteract")
@onready var _chair_interact: Interactable = get_node_or_null("ChairInteract")
@onready var _desk_lamp_light: SpotLight3D = get_node_or_null("DeskLampLight")
@onready var _cig_interact: Interactable = get_node_or_null("CigInteract")
@onready var _blood_stain: Node3D = get_node_or_null("BloodStain")
@onready var _alarm_glow: OmniLight3D = get_node_or_null("AlarmGlow")
@onready var _phone_glow: OmniLight3D = get_node_or_null("PhoneGlow")

var fan_on: bool = true
var lamp_on: bool = true
var power_available: bool = true
var _last_cups: int = 1
var _last_max_cups: int = 2

var _fan_head: Node3D = null
var _fan_blades: Node3D = null
var _phone_handset: Node3D = null
var _handset_base_pos: Vector3 = Vector3.ZERO
var _tea_liquid: Node3D = null
var _led_dp1: MeshInstance3D = null
var _led_dp2: MeshInstance3D = null
var _cigs: Array[Node3D] = []
var _time: float = 0.0
var _fan_spin_speed: float = 18.0
var _phone_ringing: bool = false
var _phone_off_hook: bool = false
var _dp1_on: bool = true
var _dp2_on: bool = true
var _dp2_prewarn: bool = false
var _led1_mat: StandardMaterial3D = null
var _led2_mat: StandardMaterial3D = null
var _mug_base_pos: Vector3 = Vector3.ZERO
var _drink_anim: float = 0.0


func _ready() -> void:
	if _fan_node != null:
		_fan_head = _fan_node.find_child("FanHead", true, false) as Node3D
		_fan_blades = _fan_node.find_child("FanBlades", true, false) as Node3D
	if _phone_node != null:
		_phone_handset = _phone_node.find_child("PhoneHandset", true, false) as Node3D
		if _phone_handset != null:
			_handset_base_pos = _phone_handset.position
	if _tea_mug != null:
		_mug_base_pos = _tea_mug.position
		_tea_liquid = _tea_mug.find_child("TeaLiquid", true, false) as Node3D
	if _tea_liquid == null:
		_tea_liquid = get_node_or_null("TeaLiquid")
	if _alarm_node != null:
		_led_dp1 = _alarm_node.find_child("Led_DP1", true, false) as MeshInstance3D
		_led_dp2 = _alarm_node.find_child("Led_DP2", true, false) as MeshInstance3D
	if _led_dp1 == null:
		_led_dp1 = get_node_or_null("LedDP1") as MeshInstance3D
	if _led_dp2 == null:
		_led_dp2 = get_node_or_null("LedDP2") as MeshInstance3D
	if _cig_root != null:
		for i in range(1, 4):
			var c := _cig_root.find_child("Cig_%d" % i, true, false) as Node3D
			if c != null:
				_cigs.append(c)
	if _cigs.is_empty():
		for i in range(1, 4):
			var c_old := get_node_or_null("Cig%d" % i) as Node3D
			if c_old != null:
				_cigs.append(c_old)
	if _blood_stain != null:
		_blood_stain.visible = false
	if _coffee_bonus != null:
		_coffee_bonus.visible = false
	var ci0 := get_node_or_null("CoffeeInteract") as Interactable
	if ci0 != null:
		ci0.enabled = false
	if _chair_interact != null:
		_chair_interact.enabled = false

	set_dp_led(1, true)
	set_dp_led(2, true)
	set_tea_cups(1, 2)
	set_cigarettes_left(3)
	_sync_lamp_light()
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.dp_state_changed.connect(func(dp_id: StringName, is_on: bool, _d: float) -> void:
			if dp_id == &"dp1":
				power_available = is_on
				set_dp_led(1, is_on)
				_sync_lamp_light()
			else:
				_dp2_prewarn = false
				set_dp_led(2, is_on)
		)
		if eb.has_signal("dp2_prewarning"):
			eb.dp2_prewarning.connect(func(_sec: float) -> void:
				if _dp2_on:
					_dp2_prewarn = true
			)
		eb.player_mode_changed.connect(func(m: StringName) -> void:
			if _chair_interact != null:
				_chair_interact.enabled = (m == &"WALKING")
		)
		eb.tea_changed.connect(func(c: int, m: int) -> void: set_tea_cups(c, m))
		eb.cigarette_changed.connect(func(left: int) -> void: set_cigarettes_left(left))
		eb.sleeper_reality_shifted.connect(func(_r: String) -> void: set_blood_stain_visible(true))
		eb.phone_ring_changed.connect(func(r: bool) -> void: set_phone_ringing(r))


func _process(delta: float) -> void:
	_time += delta
	var target_spin: float = 22.0 if (fan_on and power_available) else 0.0
	_fan_spin_speed = move_toward(_fan_spin_speed, target_spin, delta * 18.0)
	if _fan_blades != null and _fan_spin_speed > 0.01:
		_fan_blades.rotation.z += delta * _fan_spin_speed
	if _fan_head != null and _fan_spin_speed > 2.0:
		_fan_head.rotation.y = sin(_time * 1.15) * 0.42
	elif _fan_node != null and _fan_head == null and _fan_spin_speed > 2.0:
		_fan_node.rotation.y = sin(_time * 1.15) * 0.42

	if _phone_handset != null:
		if _phone_off_hook:
			_phone_handset.position = _handset_base_pos + Vector3(0.0, 0.08, 0.05)
			_phone_handset.rotation.z = 0.28
		elif _phone_ringing:
			_phone_handset.position = _handset_base_pos + Vector3(0.0, absf(sin(_time * 38.0)) * 0.012, 0.0)
			_phone_handset.rotation.z = sin(_time * 44.0) * 0.08
		else:
			_phone_handset.position = _handset_base_pos
			_phone_handset.rotation.z = 0.0

	if _phone_glow != null:
		_phone_glow.visible = _phone_ringing
		if _phone_ringing:
			_phone_glow.light_energy = 1.2 + 0.9 * sin(_time * 8.0)

	var pulse_on := sin(_time * 9.0) > 0.0
	if _led1_mat != null and not _dp1_on:
		_led1_mat.albedo_color = Color(1.0, 0.12, 0.10) if pulse_on else Color(0.28, 0.04, 0.04)
	if _led2_mat != null and not _dp2_on:
		_led2_mat.albedo_color = Color(1.0, 0.12, 0.10) if pulse_on else Color(0.28, 0.04, 0.04)
	elif _led2_mat != null and _dp2_prewarn:
		_led2_mat.albedo_color = Color(1.0, 0.72, 0.14) if pulse_on else Color(0.32, 0.22, 0.04)
	if _alarm_glow != null:
		var any_off := (not _dp1_on) or (not _dp2_on)
		_alarm_glow.visible = any_off
		if any_off:
			_alarm_glow.light_energy = 1.45 if pulse_on else 0.15

	if _drink_anim > 0.0 and _tea_mug != null:
		_drink_anim = maxf(0.0, _drink_anim - delta * 1.6)
		var lift := sin(_drink_anim * PI)
		_tea_mug.position = _mug_base_pos + Vector3(0.0, lift * 0.15, lift * 0.10)
		_tea_mug.rotation.x = lift * 0.42
	elif _tea_mug != null:
		_tea_mug.position = _mug_base_pos
		_tea_mug.rotation.x = 0.0


func toggle_fan() -> bool:
	fan_on = not fan_on
	return fan_on


func toggle_lamp() -> bool:
	lamp_on = not lamp_on
	_sync_lamp_light()
	return lamp_on


func _sync_lamp_light() -> void:
	if _desk_lamp_light != null:
		_desk_lamp_light.visible = lamp_on and power_available
	if _lamp_interact != null:
		_lamp_interact.prompt_text = _t(&"PROMPT_LAMP_OFF") if (lamp_on and power_available) else _t(&"PROMPT_LAMP_ON")


func set_phone_off_hook(off_hook: bool) -> void:
	_phone_off_hook = off_hook


func set_flashlight_on_desk(on_desk: bool) -> void:
	if _flashlight_prop != null:
		_flashlight_prop.visible = on_desk


func set_thermos_on_desk(on_desk: bool) -> void:
	if _thermos != null:
		_thermos.visible = on_desk
	_refresh_thermos_prompt()


func _refresh_thermos_prompt() -> void:
	if _thermos_interact == null:
		return
	var on_desk := _thermos == null or _thermos.visible
	if not on_desk:
		_thermos_interact.prompt_text = _count_prompt(&"PROMPT_FLASK_DOWN", _last_cups, _last_max_cups)
	elif _last_cups < _last_max_cups:
		_thermos_interact.prompt_text = _count_prompt(&"PROMPT_FLASK_TAKE", _last_cups, _last_max_cups)
	else:
		_thermos_interact.prompt_text = _count_prompt(&"PROMPT_FLASK_DRINK", _last_cups, _last_max_cups)


func set_bonus_coffee_visible(vis: bool) -> void:
	if _coffee_bonus != null:
		_coffee_bonus.visible = vis
	var ci := get_node_or_null("CoffeeInteract") as Interactable
	if ci != null:
		ci.enabled = vis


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
	mesh_node.set_surface_override_material(0, mat)
	if dp_idx == 1:
		_led1_mat = mat
	else:
		_led2_mat = mat


func set_tea_cups(cups: int, max_cups: int) -> void:
	_last_cups = cups
	_last_max_cups = max_cups
	if _tea_liquid != null:
		_tea_liquid.visible = cups > 0
		if cups > 0:
			_tea_liquid.scale.y = 1.0 if cups >= 2 else 0.55
	if _tea_interact != null:
		if cups > 0:
			_tea_interact.prompt_text = _count_prompt(&"PROMPT_TEA", cups, max_cups)
		else:
			_tea_interact.prompt_text = _t(&"PROMPT_FLASK_TAKE")
	_refresh_thermos_prompt()


func set_cigarettes_left(left: int) -> void:
	for i in range(_cigs.size()):
		_cigs[i].visible = i < left
	if _cig_interact != null:
		if left > 0:
			_cig_interact.prompt_text = _count_prompt(&"PROMPT_CIG_LIGHT", left, 3)
		else:
			_cig_interact.prompt_text = _count_prompt(&"PROMPT_CIG_EMPTY", 0, 3)


func _count_prompt(key: StringName, remaining: int, capacity: int) -> String:
	return "%s (%d/%d)" % [_t(key), remaining, capacity]


func _t(key: StringName) -> String:
	var loc := get_node_or_null("/root/Loc")
	return str(loc.t(key)) if loc != null else String(key)


func set_blood_stain_visible(vis: bool) -> void:
	if _blood_stain != null:
		_blood_stain.visible = vis


func set_phone_ringing(ringing: bool) -> void:
	_phone_ringing = ringing
