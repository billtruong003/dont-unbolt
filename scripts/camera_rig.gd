class_name CameraRig
extends Node3D

@export var lerp_speed: float = 11.0
@export var bob_freq: float = 8.8
@export var bob_amp: float = 0.042

var camera: Camera3D = null
var seat_anchor: Node3D = null
var walk_head: Node3D = null
var peephole_anchor: Node3D = null
var crt_anchor: Node3D = null

var _target_anchor: Node3D = null
var _target_fov: float = 72.0
var _in_hallway: bool = false
var _mode: StringName = &"SEATED"
var _bob_time: float = 0.0
var _trauma: float = 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	camera = get_node_or_null("Camera3D") as Camera3D
	if camera == null:
		camera = Camera3D.new()
		camera.name = "Camera3D"
		add_child(camera)
	# Layer 1 (World) + Layer 3 (DirectEyeOnly for CH-2 Phantom), excluding Layer 2 (MirrorOnly)
	camera.cull_mask = 5
	camera.fov = 72.0
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.hallway_entered.connect(func(in_h: bool) -> void:
			_in_hallway = in_h
			_refresh_target_fov()
		)


func setup_anchors(seat: Node3D, walk: Node3D, peephole: Node3D, crt: Node3D = null) -> void:
	seat_anchor = seat
	walk_head = walk
	peephole_anchor = peephole
	crt_anchor = crt
	_target_anchor = seat_anchor


func set_anchor_mode(mode: StringName) -> void:
	_mode = mode
	match mode:
		&"SEATED":
			_target_anchor = seat_anchor
		&"CRT_FOCUS":
			_target_anchor = crt_anchor if crt_anchor != null else seat_anchor
		&"WALKING":
			_target_anchor = walk_head
		&"PEEPHOLE":
			_target_anchor = peephole_anchor
		_:
			_target_anchor = walk_head
	_refresh_target_fov()


func _refresh_target_fov() -> void:
	match _mode:
		&"CRT_FOCUS":
			_target_fov = 54.0
		&"PEEPHOLE":
			_target_fov = 62.0
		&"WALKING":
			_target_fov = 75.0 if _in_hallway else 72.0
		_:
			_target_fov = 72.0


func add_trauma(amount: float) -> void:
	var gs := get_node_or_null("/root/GameState")
	if gs != null and not bool(gs.user_shake_enabled):
		amount *= 0.2
	_trauma = clampf(_trauma + amount, 0.0, 1.0)


func snap_to_target() -> void:
	if _target_anchor != null:
		global_position = _target_anchor.global_position


func update_rig(delta: float, move_speed_ratio: float, look_pitch: float, look_yaw: float) -> void:
	if camera == null:
		return
	camera.fov = lerpf(camera.fov, _target_fov, minf(1.0, delta * 9.0))
	if _target_anchor != null:
		global_position = global_position.lerp(_target_anchor.global_position, minf(1.0, delta * lerp_speed))
		if _target_anchor == peephole_anchor or _target_anchor == crt_anchor:
			global_basis = global_basis.orthonormalized().slerp(_target_anchor.global_basis.orthonormalized(), minf(1.0, delta * lerp_speed))

	var bob_offset := Vector3.ZERO
	if move_speed_ratio > 0.05:
		_bob_time += delta * bob_freq * (0.7 + 0.5 * move_speed_ratio)
		bob_offset.y = sin(_bob_time * 2.0) * bob_amp * move_speed_ratio
		bob_offset.x = cos(_bob_time) * bob_amp * 0.5 * move_speed_ratio
	else:
		_bob_time = 0.0

	var shake := _trauma * _trauma
	_trauma = maxf(0.0, _trauma - delta * 1.8)
	var shake_offset := Vector3(
		_rng.randf_range(-0.08, 0.08) * shake,
		_rng.randf_range(-0.08, 0.08) * shake,
		0.0
	)
	camera.position = bob_offset + shake_offset
	if _target_anchor != peephole_anchor and _target_anchor != crt_anchor:
		rotation = Vector3(look_pitch, look_yaw, _rng.randf_range(-0.06, 0.06) * shake)
