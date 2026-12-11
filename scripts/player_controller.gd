class_name PlayerController
extends CharacterBody3D

signal interact_prompt_changed(text: String, progress: float)
signal flashlight_missing_hint()

const WALK_SPEED: float = 2.95
const SPRINT_SPEED: float = 4.75
const STAMINA_MAX: float = 100.0
const STAMINA_DRAIN: float = 25.0
const STAMINA_REGEN: float = 16.0
const INTERACT_RANGE_WALK: float = 2.38
const INTERACT_RANGE_SEAT: float = 2.12
const SEATED_YAW_LIMIT: float = deg_to_rad(125.0)
const SEATED_PITCH_LIMIT: float = deg_to_rad(46.0)
const FLASHLIGHT_ENERGY: float = 5.2
const FLASHLIGHT_ANGLE: float = 23.0
const MAP_SAFE_ZONES: Array[Rect2] = [
	Rect2(-1.62, -1.66, 3.24, 3.28),  # 0: SafeRoom
	Rect2(-1.60, -9.64, 3.20, 7.34),  # 1: Main Hallway
	Rect2(-5.60, -9.64, 4.05, 3.30),  # 2: LobbyLeft
	Rect2(-5.60, -13.62, 3.22, 4.05), # 3: GarageDP1
	Rect2(1.55, -9.64, 4.05, 3.30),   # 4: StairLanding DP2
]

@export var mouse_sensitivity: float = 0.0022

var mode: StringName = &"SEATED"
var stamina: float = STAMINA_MAX
var flashlight_on: bool = false
var has_flashlight: bool = true
var require_flashlight_pickup: bool = false
var carrying_thermos: bool = false
var yaw: float = 0.0
var pitch: float = 0.0

var camera_rig: CameraRig = null
var hands: HandViewmodel = null
var seat_anchor: Node3D = null
var walk_head: Node3D = null
var peephole_anchor: Node3D = null
var crt_anchor: Node3D = null
var flashlight_spot: SpotLight3D = null
var flashlight_ray: RayCast3D = null
var interact_ray: RayCast3D = null

var _active_interactable: Interactable = null
var _hold_elapsed: float = 0.0
var _holding: bool = false
var _seat_base_yaw: float = 0.0
var _in_hallway: bool = false
var _drowned_ref: DrownedStalker = null
var _step_timer: float = 0.0
var _look_frame_delta: Vector2 = Vector2.ZERO
var _knockback_vel: Vector3 = Vector3.ZERO
var _sputter_clock: float = 0.0


func bind_drowned(drowned: DrownedStalker) -> void:
	_drowned_ref = drowned


func enable_tactile_flashlight_pickup(start_with_flashlight: bool = false) -> void:
	require_flashlight_pickup = true
	has_flashlight = start_with_flashlight
	if not has_flashlight:
		set_flashlight(false)
	if hands != null:
		hands.set_flashlight_visible(has_flashlight)


func pickup_flashlight() -> void:
	has_flashlight = true
	if hands != null:
		hands.set_flashlight_visible(true)


func set_carrying_thermos(carrying: bool) -> void:
	carrying_thermos = carrying
	if hands != null:
		hands.set_thermos_visible(carrying)


func set_watch_peek(held: bool) -> void:
	if hands != null:
		hands.set_watch_peek(held)


func apply_knockback(impulse_world: Vector3) -> void:
	_knockback_vel = Vector3(impulse_world.x, 0.0, impulse_world.z)


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	var gs := get_node_or_null("/root/GameState")
	if gs != null:
		mouse_sensitivity = float(gs.user_mouse_sens)
	_ensure_nodes()


func _ensure_nodes() -> void:
	camera_rig = get_node_or_null("CameraRig") as CameraRig
	if camera_rig == null:
		camera_rig = CameraRig.new()
		camera_rig.name = "CameraRig"
		add_child(camera_rig)
	walk_head = get_node_or_null("WalkHead") as Node3D
	if walk_head == null:
		walk_head = Node3D.new()
		walk_head.name = "WalkHead"
		walk_head.position = Vector3(0.0, 1.64, 0.0)
		add_child(walk_head)
	if camera_rig.camera != null:
		hands = camera_rig.camera.get_node_or_null("HandViewmodel") as HandViewmodel
		if hands == null:
			hands = HandViewmodel.new()
			hands.name = "HandViewmodel"
			camera_rig.camera.add_child(hands)
			hands.set_flashlight_visible(has_flashlight and require_flashlight_pickup)
		flashlight_spot = camera_rig.camera.get_node_or_null("FlashlightSpot") as SpotLight3D
		if flashlight_spot == null:
			flashlight_spot = SpotLight3D.new()
			flashlight_spot.name = "FlashlightSpot"
			flashlight_spot.position = Vector3(0.20, -0.15, -0.46)
			flashlight_spot.light_color = Color(1.0, 0.95, 0.84)
			flashlight_spot.light_energy = FLASHLIGHT_ENERGY
			flashlight_spot.spot_range = 22.0
			flashlight_spot.spot_angle = FLASHLIGHT_ANGLE
			flashlight_spot.spot_attenuation = 1.65
			flashlight_spot.shadow_enabled = true
			flashlight_spot.visible = false
			camera_rig.camera.add_child(flashlight_spot)
		interact_ray = camera_rig.camera.get_node_or_null("InteractRay") as RayCast3D
		if interact_ray == null:
			interact_ray = RayCast3D.new()
			interact_ray.name = "InteractRay"
			interact_ray.target_position = Vector3(0.0, 0.0, -INTERACT_RANGE_WALK)
			interact_ray.collision_mask = 4
			interact_ray.collide_with_areas = true
			interact_ray.collide_with_bodies = true
			camera_rig.camera.add_child(interact_ray)
		flashlight_ray = camera_rig.camera.get_node_or_null("FlashlightRay") as RayCast3D
		if flashlight_ray == null:
			flashlight_ray = RayCast3D.new()
			flashlight_ray.name = "FlashlightRay"
			flashlight_ray.target_position = Vector3(0.0, 0.0, -9.2)
			flashlight_ray.collision_mask = 12
			flashlight_ray.collide_with_areas = true
			camera_rig.camera.add_child(flashlight_ray)
	camera_rig.setup_anchors(seat_anchor, walk_head, peephole_anchor, crt_anchor)


func bind_world_anchors(seat: Node3D, peephole: Node3D, crt: Node3D = null) -> void:
	seat_anchor = seat
	peephole_anchor = peephole
	crt_anchor = crt
	if seat_anchor != null:
		_seat_base_yaw = seat_anchor.rotation.y
	if camera_rig != null:
		camera_rig.setup_anchors(seat_anchor, walk_head, peephole_anchor, crt_anchor)
		camera_rig.set_anchor_mode(mode)
	_sync_mouse_capture()


func set_mode(new_mode: StringName) -> void:
	if mode == new_mode:
		return
	var prev_mode := mode
	_cancel_hold()
	mode = new_mode
	if mode == &"WALKING" and (prev_mode == &"SEATED" or prev_mode == &"CRT_FOCUS") and seat_anchor != null:
		global_position = Vector3(seat_anchor.global_position.x, 0.0, seat_anchor.global_position.z + 0.28)
	if camera_rig != null:
		camera_rig.set_anchor_mode(mode)
	if mode == &"SEATED" or mode == &"CRT_FOCUS":
		yaw = clampf(yaw, _seat_base_yaw - SEATED_YAW_LIMIT, _seat_base_yaw + SEATED_YAW_LIMIT)
		pitch = clampf(pitch, -SEATED_PITCH_LIMIT, SEATED_PITCH_LIMIT)
	elif mode == &"PEEPHOLE":
		set_flashlight(false)
	_sync_mouse_capture()
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.player_mode_changed.emit(mode)


func _sync_mouse_capture() -> void:
	if not is_inside_tree() or DisplayServer.get_name() == "headless":
		return
	var gs := get_node_or_null("/root/GameState")
	if get_tree().paused or (gs != null and bool(gs.shift_ended_flag)):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return
	if mode in [&"SEATED", &"WALKING", &"CRT_FOCUS", &"PEEPHOLE"]:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func toggle_flashlight() -> void:
	if require_flashlight_pickup and not has_flashlight:
		flashlight_missing_hint.emit()
		return
	set_flashlight(not flashlight_on)
	if hands != null:
		hands.trigger_click_recoil()
	var audio := get_node_or_null("/root/AudioSynth")
	if audio != null:
		audio.play_sfx(&"switch_click" if audio.clips.has(&"switch_click") else &"tube_flicker", -6.0)


func set_flashlight(on: bool) -> void:
	flashlight_on = on and (has_flashlight or not require_flashlight_pickup)
	if flashlight_spot != null:
		flashlight_spot.visible = flashlight_on


func _input(event: InputEvent) -> void:
	var gs := get_node_or_null("/root/GameState")
	if (gs != null and bool(gs.shift_ended_flag)) or mode in [&"JUMPSCARE", &"COLD_OPEN", &"DOOR_BLINK", &"INSPECT"] or (is_inside_tree() and get_tree().paused):
		return
	var devices := get_node_or_null("/root/InputDeviceManager")
	if event.is_action_pressed(&"sprint") and devices != null:
		devices.toggle_sprint()
	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if mode in [&"WALKING", &"SEATED"]:
			var dy := -mm.relative.x * mouse_sensitivity
			var dp := -mm.relative.y * mouse_sensitivity
			if devices != null and devices.invert_y:
				dp = -dp
			_look_frame_delta += Vector2(dy, dp)
			apply_look_delta(dy, dp)
	elif is_back_input(event) and leave_focus_mode():
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("stand_toggle"):
		# Only stand up from the desk chair; never teleport back through walls from hallway!
		if mode == &"SEATED" or mode == &"CRT_FOCUS":
			set_mode(&"WALKING")
			get_viewport().set_input_as_handled()
		elif mode == &"PEEPHOLE":
			set_mode(&"WALKING")
			get_viewport().set_input_as_handled()
	elif mode == &"SEATED" and (event.is_action_pressed("move_forward") or event.is_action_pressed("move_back")):
		# Players instinctively press W/S to get up from the desk chair — stand up smoothly!
		set_mode(&"WALKING")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("flashlight") and mode in [&"WALKING", &"SEATED"]:
		toggle_flashlight()
		get_viewport().set_input_as_handled()


static func is_back_input(event: InputEvent) -> bool:
	if event.is_action_pressed(&"ui_cancel"):
		return true
	var button := event as InputEventMouseButton
	return button != null and button.pressed and button.button_index == MOUSE_BUTTON_RIGHT


func leave_focus_mode() -> bool:
	match mode:
		&"CRT_FOCUS":
			set_mode(&"SEATED")
		&"PEEPHOLE":
			set_mode(&"WALKING")
		_:
			return false
	return true


func apply_look_delta(dyaw: float, dpitch: float) -> void:
	if mode == &"SEATED" and absf(dyaw) < 1.5:
		var edge_dist := SEATED_YAW_LIMIT - absf(yaw - _seat_base_yaw)
		if edge_dist < deg_to_rad(15.0) and signf(dyaw) == signf(yaw - _seat_base_yaw):
			dyaw *= clampf(edge_dist / deg_to_rad(15.0), 0.15, 1.0)
	yaw += dyaw
	pitch += dpitch
	if mode == &"SEATED":
		yaw = clampf(yaw, _seat_base_yaw - SEATED_YAW_LIMIT, _seat_base_yaw + SEATED_PITCH_LIMIT + deg_to_rad(79.0))
		yaw = clampf(yaw, _seat_base_yaw - SEATED_YAW_LIMIT, _seat_base_yaw + SEATED_YAW_LIMIT)
		pitch = clampf(pitch, -SEATED_PITCH_LIMIT, SEATED_PITCH_LIMIT)
	else:
		pitch = clampf(pitch, deg_to_rad(-80.0), deg_to_rad(80.0))


func step_stamina(delta: float, is_sprinting: bool, is_moving: bool) -> void:
	if is_sprinting and is_moving and stamina > 0.0:
		stamina = maxf(0.0, stamina - STAMINA_DRAIN * delta)
	else:
		stamina = minf(STAMINA_MAX, stamina + STAMINA_REGEN * delta)


func _physics_process(delta: float) -> void:
	if mode in [&"JUMPSCARE", &"COLD_OPEN", &"DOOR_BLINK"]:
		return
	var speed_ratio: float = 0.0
	var input_device := get_node_or_null("/root/InputDeviceManager")
	if input_device != null and input_device.is_gamepad and mode in [&"WALKING", &"SEATED"]:
		var aim: Vector2 = -input_device.aim_axis() * float(input_device.AIM_RADIANS_PER_SECOND) * delta
		if input_device.invert_y:
			aim.y = -aim.y
		_look_frame_delta += aim
		apply_look_delta(aim.x, aim.y)
	if mode == &"WALKING":
		var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		if input_device != null and input_device.is_gamepad:
			input_dir = input_device.move_axis()
		var move_dir := (Basis(Vector3.UP, yaw) * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()
		var sprint_pressed: bool = Input.is_action_pressed("sprint")
		if input_device != null:
			sprint_pressed = input_device.wants_sprint(sprint_pressed)
		var want_sprint := sprint_pressed and stamina > 1.0 and move_dir.length() > 0.1
		step_stamina(delta, want_sprint, move_dir.length() > 0.1)
		var sprint_taper := clampf(stamina / 20.0, 0.15, 1.0) if want_sprint else 0.0
		var spd := lerpf(WALK_SPEED, SPRINT_SPEED, sprint_taper)
		_knockback_vel = _knockback_vel.move_toward(Vector3.ZERO, delta * 11.0)
		var throttle: float = minf(input_dir.length(), 1.0)
		velocity.x = move_dir.x * spd * throttle + _knockback_vel.x
		velocity.z = move_dir.z * spd * throttle + _knockback_vel.z
		velocity.y = 0.0 if is_on_floor() else (velocity.y - 9.8 * delta)
		move_and_slide()
		global_position = clamp_to_valid_map_bounds(global_position, global_position.z < -2.02)
		var horiz_spd := Vector2(velocity.x, velocity.z).length()
		speed_ratio = clampf(horiz_spd / SPRINT_SPEED, 0.0, 1.0)
		if horiz_spd > 0.55 and is_on_floor():
			_step_timer += delta * (1.45 if want_sprint else 1.0)
			if _step_timer >= 0.48:
				_step_timer = 0.0
				var audio := get_node_or_null("/root/AudioSynth")
				if audio != null:
					var db_off := -3.0 if global_position.z > -2.0 else (1.5 if global_position.z < -10.0 else 0.0)
					audio.play_sfx(&"footstep", db_off)
		else:
			_step_timer = 0.25
	else:
		step_stamina(delta, false, false)

	var now_hallway := global_position.z < -2.1
	if now_hallway != _in_hallway:
		_in_hallway = now_hallway
		var gs_h := get_node_or_null("/root/GameState")
		if gs_h != null:
			gs_h.in_hallway = _in_hallway
		var eb := get_node_or_null("/root/EventBus")
		if eb != null:
			eb.hallway_entered.emit(_in_hallway)

	var gs := get_node_or_null("/root/GameState")
	var panic: float = gs.get_panic_intensity() if gs != null else 0.0
	_update_flashlight_output(delta, panic)
	if _drowned_ref != null:
		var hit_drowned := false
		var hit_mirror := false
		if _is_flashlight_shining() and flashlight_ray != null:
			flashlight_ray.force_raycast_update()
			if flashlight_ray.is_colliding():
				var col := flashlight_ray.get_collider()
				if col != null:
					if col.get_parent() == _drowned_ref:
						hit_drowned = true
					elif col.has_meta("is_convex_mirror"):
						hit_mirror = true
		_drowned_ref.accumulate_flashlight(delta, hit_drowned)
		_drowned_ref.accumulate_mirror_flash(delta, hit_mirror)
		if _drowned_ref.puddle_trap_active and camera_rig != null and camera_rig.camera != null:
			var hit_puddle := hit_mirror
			if _is_flashlight_shining() and not hit_puddle:
				var cam_pos := camera_rig.camera.global_position
				var cam_fwd := -camera_rig.camera.global_basis.z.normalized()
				var to_pud := (_drowned_ref.puddle_world_pos + Vector3(0.0, 0.25, 0.0)) - cam_pos
				var dist_pud := to_pud.length()
				if dist_pud <= 7.8 and dist_pud > 0.1 and cam_fwd.dot(to_pud / dist_pud) >= 0.84:
					hit_puddle = true
			_drowned_ref.accumulate_puddle_flashlight(delta, hit_puddle)

	_process_interaction(delta)
	if camera_rig != null:
		if gs != null:
			var base_fov: float = {&"CRT_FOCUS": 54.0, &"PEEPHOLE": 62.0}.get(mode, 75.0 if _in_hallway else 72.0)
			camera_rig._target_fov = gs.get_gameplay_fov(base_fov)
		camera_rig.update_rig(delta, speed_ratio, pitch, yaw)
	if hands != null:
		hands.update_hands(delta, _look_frame_delta, speed_ratio, mode, panic)
	_look_frame_delta = Vector2.ZERO


func _update_flashlight_output(delta: float, panic: float) -> void:
	if flashlight_spot == null or not flashlight_on:
		return
	_sputter_clock = fmod(_sputter_clock + delta, 60.0)
	var grace_warning: bool = _drowned_ref != null and _drowned_ref.grace_warning_active
	var gs := get_node_or_null("/root/GameState")
	if gs != null and gs.user_reduce_flashing:
		flashlight_spot.light_energy = FLASHLIGHT_ENERGY * (1.0 - 0.24 * maxf(panic, 0.75 if grace_warning else 0.0))
		return
	var fear_dip: bool = panic > 0.0 and fmod(_sputter_clock * 2.5, 1.0) < 0.25 * panic
	var warning_dip: bool = grace_warning and int(_sputter_clock * 24.0) % 2 == 0
	flashlight_spot.light_energy = 0.35 if fear_dip or warning_dip else FLASHLIGHT_ENERGY


func _is_flashlight_shining() -> bool:
	return flashlight_on and (flashlight_spot == null or flashlight_spot.light_energy > 1.0)


func _process_interaction(delta: float) -> void:
	if mode == &"INSPECT":
		if _active_interactable != null and is_instance_valid(_active_interactable):
			_active_interactable.set_hovered(false)
			_active_interactable = null
		interact_prompt_changed.emit("", 0.0)
		return
	var hit := _raycast_interactable()
	if hit != _active_interactable:
		if _active_interactable != null and is_instance_valid(_active_interactable):
			_active_interactable.set_hovered(false)
		_cancel_hold()
		_active_interactable = hit
	if _active_interactable == null or not _active_interactable.can_interact({"mode": mode}):
		if _active_interactable != null and is_instance_valid(_active_interactable):
			_active_interactable.set_hovered(false)
		interact_prompt_changed.emit("", 0.0)
		return
	_active_interactable.set_hovered(true)

	var base_ratio: float = _active_interactable.get("banked_ratio") if "banked_ratio" in _active_interactable else 0.0
	if Input.is_action_just_pressed("interact"):
		_holding = true
		_hold_elapsed = base_ratio * _active_interactable.hold_duration
		_active_interactable.on_interact_start(self)
		if _active_interactable.hold_duration <= 0.0:
			_holding = false
	elif _holding and Input.is_action_pressed("interact") and _active_interactable.hold_duration > 0.0:
		_hold_elapsed += delta
		var ratio := clampf(_hold_elapsed / _active_interactable.hold_duration, 0.0, 1.0)
		_active_interactable.on_interact_progress(ratio)
		interact_prompt_changed.emit(_active_interactable.prompt_text, ratio)
		if _hold_elapsed >= _active_interactable.hold_duration:
			_active_interactable.on_interact_complete(self)
			_holding = false
			_hold_elapsed = 0.0
		return
	elif _holding and not Input.is_action_pressed("interact"):
		_cancel_hold()

	interact_prompt_changed.emit(_active_interactable.prompt_text, base_ratio if base_ratio > 0.02 else 0.0)


func _raycast_interactable() -> Interactable:
	if interact_ray == null or mode in [&"JUMPSCARE", &"COLD_OPEN", &"DOOR_BLINK"]:
		return null
	interact_ray.target_position = Vector3(0.0, 0.0, -(INTERACT_RANGE_SEAT if mode == &"SEATED" else INTERACT_RANGE_WALK))
	interact_ray.force_raycast_update()
	if interact_ray.is_colliding():
		var col := interact_ray.get_collider()
		if col is Interactable:
			return col as Interactable
	return null


func _cancel_hold() -> void:
	if _holding and _active_interactable != null and _active_interactable.hold_duration > 0.0:
		_active_interactable.on_interact_cancel()
	_holding = false
	_hold_elapsed = 0.0


static func clamp_to_valid_map_bounds(pos: Vector3, in_hallway_zone: bool) -> Vector3:
	var p2 := Vector2(pos.x, pos.z)
	var start_idx := 1 if in_hallway_zone else 0
	var end_idx := MAP_SAFE_ZONES.size() if in_hallway_zone else 1
	for idx in range(start_idx, end_idx):
		if MAP_SAFE_ZONES[idx].has_point(p2) and pos.y >= -0.08 and pos.y <= 0.25:
			return Vector3(pos.x, clampf(pos.y, 0.0, 0.15), pos.z)
	var best_pt := p2
	var best_d2 := INF
	for idx in range(start_idx, end_idx):
		var r := MAP_SAFE_ZONES[idx]
		var cand := Vector2(clampf(p2.x, r.position.x, r.end.x), clampf(p2.y, r.position.y, r.end.y))
		var d2 := p2.distance_squared_to(cand)
		if d2 < best_d2:
			best_d2 = d2
			best_pt = cand
	return Vector3(best_pt.x, 0.0, best_pt.y)
