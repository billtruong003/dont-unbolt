class_name HandViewmodel
extends Node3D

const FLASHLIGHT_PATH := "res://assets/models_v4/props/saferoom/H12_Flashlight_90s.gltf"
const THERMOS_PATH := "res://assets/models_v4/props/saferoom/H02_ThermosRangDong.gltf"
const GLASS_PATH := "res://assets/models_v4/props/saferoom/H03_IcedTeaGlass.gltf"

var right_slot: Node3D = null
var left_slot: Node3D = null
var consume_slot: Node3D = null
var watch_3d: Watch3DController = null
var lighter_flash: OmniLight3D = null

var _flashlight_mesh: Node3D = null
var _thermos_mesh: Node3D = null
var _glass_mesh: Node3D = null
var _sway: Vector2 = Vector2.ZERO
var _bob_phase: float = 0.0
var _tremor_phase: float = 0.0
var _recoil_z: float = 0.0
var _consume_timer: float = 0.0
var _lighter_timer: float = 0.0
var _show_right: bool = false
var _show_left: bool = false


func _ready() -> void:
	right_slot = Node3D.new()
	right_slot.name = "RightHandSlot"
	right_slot.position = Vector3(0.21, -0.18, -0.33)
	add_child(right_slot)

	left_slot = Node3D.new()
	left_slot.name = "LeftHandSlot"
	left_slot.position = Vector3(-0.22, -0.25, -0.35)
	add_child(left_slot)

	consume_slot = Node3D.new()
	consume_slot.name = "ConsumeSlot"
	consume_slot.position = Vector3(0.02, -0.26, -0.28)
	consume_slot.visible = false
	add_child(consume_slot)

	lighter_flash = OmniLight3D.new()
	lighter_flash.name = "LighterFlash"
	lighter_flash.position = Vector3(0.06, -0.10, -0.26)
	lighter_flash.light_color = Color(1.0, 0.58, 0.20)
	lighter_flash.light_energy = 2.2
	lighter_flash.omni_range = 2.2
	lighter_flash.visible = false
	add_child(lighter_flash)

	var fl_ps := load(FLASHLIGHT_PATH) as PackedScene
	if fl_ps != null:
		_flashlight_mesh = fl_ps.instantiate() as Node3D
		_flashlight_mesh.rotation_degrees = Vector3(3.0, 180.0, 0.0)
		_flashlight_mesh.scale = Vector3.ONE * 0.85
		right_slot.add_child(_flashlight_mesh)

	var th_ps := load(THERMOS_PATH) as PackedScene
	if th_ps != null:
		_thermos_mesh = th_ps.instantiate() as Node3D
		_thermos_mesh.scale = Vector3.ONE * 0.62
		_thermos_mesh.rotation_degrees = Vector3(6.0, 22.0, -5.0)
		left_slot.add_child(_thermos_mesh)

	var gl_ps := load(GLASS_PATH) as PackedScene
	if gl_ps != null:
		_glass_mesh = gl_ps.instantiate() as Node3D
		_glass_mesh.scale = Vector3.ONE * 0.85
		consume_slot.add_child(_glass_mesh)

	var sd := get_node_or_null("/root/ShaderDirector")
	if sd != null:
		sd.apply_psx_to_tree(self)
	watch_3d = Watch3DController.new()
	watch_3d.name = "Watch3DController"
	add_child(watch_3d)
	right_slot.visible = false
	left_slot.visible = false


func set_flashlight_visible(vis: bool) -> void:
	_show_right = vis
	if right_slot != null:
		right_slot.visible = vis


func set_thermos_visible(vis: bool) -> void:
	_show_left = vis
	if left_slot != null:
		left_slot.visible = vis


func set_watch_peek(held: bool) -> void:
	if watch_3d != null:
		watch_3d.set_peek_held(held)


func set_watch_anomaly(near: bool) -> void:
	if watch_3d != null:
		watch_3d.anomaly_nearby = near


func trigger_click_recoil() -> void:
	_recoil_z = 0.018


func play_consume_gesture(kind: StringName) -> void:
	if kind == &"cig":
		_lighter_timer = 0.38
		if lighter_flash != null:
			lighter_flash.visible = true
	else:
		_consume_timer = 1.25
		if consume_slot != null:
			consume_slot.visible = true


func update_hands(delta: float, look_delta: Vector2, speed_ratio: float, mode: StringName, panic: float = 0.0) -> void:
	var allow_hands := (mode == &"WALKING" or mode == &"SEATED")
	if right_slot != null:
		right_slot.visible = _show_right and allow_hands
	if left_slot != null:
		left_slot.visible = _show_left and allow_hands

	_sway = _sway.lerp(Vector2.ZERO, minf(1.0, delta * 14.0))
	_sway += Vector2(-look_delta.x, look_delta.y) * 0.25
	_sway.x = clampf(_sway.x, -0.045, 0.045)
	_sway.y = clampf(_sway.y, -0.035, 0.035)
	_recoil_z = move_toward(_recoil_z, 0.0, delta * 0.16)

	if speed_ratio > 0.05:
		_bob_phase += delta * (8.5 + 3.5 * speed_ratio)
	else:
		_bob_phase = move_toward(_bob_phase, 0.0, delta * 4.0)
	var bob_y := sin(_bob_phase * 2.0) * 0.010 * speed_ratio
	var bob_x := cos(_bob_phase) * 0.008 * speed_ratio
	_tremor_phase = fmod(_tremor_phase + delta, 1.0)
	var tremor := Vector2(sin(_tremor_phase * TAU * 9.0), cos(_tremor_phase * TAU * 13.0)) * 0.018 * panic
	var hand_sway: Vector2 = _sway + tremor

	if right_slot != null:
		right_slot.position = Vector3(0.21 + hand_sway.x + bob_x, -0.18 + hand_sway.y + bob_y, -0.33 + _recoil_z)
	if left_slot != null:
		left_slot.position = Vector3(-0.22 + hand_sway.x * 0.7 - bob_x, -0.25 + hand_sway.y * 0.7 + bob_y, -0.35)
	if watch_3d != null:
		watch_3d.step_watch(delta, hand_sway, allow_hands)

	if _consume_timer > 0.0 and consume_slot != null:
		_consume_timer = maxf(0.0, _consume_timer - delta)
		var arc := sin((_consume_timer / 1.25) * PI)
		consume_slot.position = Vector3(0.02 + tremor.x, -0.26 + arc * 0.14 + tremor.y, -0.28 + arc * 0.06)
		consume_slot.rotation.x = arc * 0.55
		if _consume_timer <= 0.0:
			consume_slot.visible = false

	if _lighter_timer > 0.0 and lighter_flash != null:
		_lighter_timer = maxf(0.0, _lighter_timer - delta)
		lighter_flash.light_energy = 1.6 + 0.8 * sin(_lighter_timer * 48.0)
		if _lighter_timer <= 0.0:
			lighter_flash.visible = false
