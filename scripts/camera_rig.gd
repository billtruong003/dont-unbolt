class_name CameraRig
extends Node3D

@export var lerp_speed: float = 10.0
@export var bob_freq: float = 9.0
@export var bob_amp: float = 0.045

var camera: Camera3D = null
var seat_anchor: Node3D = null
var walk_head: Node3D = null
var peephole_anchor: Node3D = null
var crt_anchor: Node3D = null

var _target_anchor: Node3D = null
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
	# Exclude Layer 2 (MirrorOnly) from Player Camera
	camera.cull_mask = 1


func setup_anchors(seat: Node3D, walk: Node3D, peephole: Node3D, crt: Node3D = null) -> void:
	seat_anchor = seat
	walk_head = walk
	peephole_anchor = peephole
	crt_anchor = crt
	_target_anchor = seat_anchor


func set_anchor_mode(mode: StringName) -> void:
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


func add_trauma(amount: float) -> void:
	_trauma = clampf(_trauma + amount, 0.0, 1.0)


func update_rig(delta: float, move_speed_ratio: float, look_pitch: float, look_yaw: float) -> void:
	if camera == null:
		return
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
