class_name PlayerController
extends CharacterBody3D

signal interact_prompt_changed(text: String, progress: float)

const WALK_SPEED: float = 3.2
const SPRINT_SPEED: float = 5.1
const STAMINA_MAX: float = 100.0
const STAMINA_DRAIN: float = 25.0
const STAMINA_REGEN: float = 16.0
const INTERACT_RANGE: float = 2.85
const SEATED_YAW_LIMIT: float = deg_to_rad(115.0)
const SEATED_PITCH_LIMIT: float = deg_to_rad(40.0)

@export var mouse_sensitivity: float = 0.0024

var mode: StringName = &"SEATED"
var stamina: float = STAMINA_MAX
var flashlight_on: bool = false
var yaw: float = 0.0
var pitch: float = 0.0

var camera_rig: CameraRig = null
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


func bind_drowned(drowned: DrownedStalker) -> void:
	_drowned_ref = drowned


func _ready() -> void:
	collision_layer = 2 # Player Layer 2
	collision_mask = 1  # World Layer 1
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
		walk_head.position = Vector3(0.0, 1.62, 0.0)
		add_child(walk_head)
	if camera_rig.camera != null:
		flashlight_spot = camera_rig.camera.get_node_or_null("FlashlightSpot") as SpotLight3D
		if flashlight_spot == null:
			flashlight_spot = SpotLight3D.new()
			flashlight_spot.name = "FlashlightSpot"
			flashlight_spot.light_color = Color(1.0, 0.95, 0.84)
			flashlight_spot.light_energy = 2.8
			flashlight_spot.spot_range = 14.0
			flashlight_spot.spot_angle = 32.0
			flashlight_spot.visible = false
			camera_rig.camera.add_child(flashlight_spot)
		interact_ray = camera_rig.camera.get_node_or_null("InteractRay") as RayCast3D
		if interact_ray == null:
			interact_ray = RayCast3D.new()
			interact_ray.name = "InteractRay"
			interact_ray.target_position = Vector3(0.0, 0.0, -INTERACT_RANGE)
			interact_ray.collision_mask = 4
			interact_ray.collide_with_areas = true
			interact_ray.collide_with_bodies = true
			camera_rig.camera.add_child(interact_ray)
		flashlight_ray = camera_rig.camera.get_node_or_null("FlashlightRay") as RayCast3D
		if flashlight_ray == null:
			flashlight_ray = RayCast3D.new()
			flashlight_ray.name = "FlashlightRay"
			flashlight_ray.target_position = Vector3(0.0, 0.0, -9.0)
			flashlight_ray.collision_mask = 8 # Layer 4 DangerTrigger
			flashlight_ray.collide_with_areas = true
			camera_rig.camera.add_child(flashlight_ray)
	camera_rig.setup_anchors(seat_anchor, walk_head, peephole_anchor)


func bind_world_anchors(seat: Node3D, peephole: Node3D, crt: Node3D = null) -> void:
	seat_anchor = seat
	peephole_anchor = peephole
	crt_anchor = crt
	if seat_anchor != null:
		_seat_base_yaw = seat_anchor.rotation.y
	if camera_rig != null:
		camera_rig.setup_anchors(seat_anchor, walk_head, peephole_anchor, crt_anchor)
		camera_rig.set_anchor_mode(mode)


func set_mode(new_mode: StringName) -> void:
	if mode == new_mode:
		return
	_cancel_hold()
	mode = new_mode
	if camera_rig != null:
		camera_rig.set_anchor_mode(mode)
	if mode == &"SEATED" or mode == &"CRT_FOCUS":
		if is_inside_tree() and DisplayServer.get_name() != "headless":
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		yaw = clampf(yaw, _seat_base_yaw - SEATED_YAW_LIMIT, _seat_base_yaw + SEATED_YAW_LIMIT)
		pitch = clampf(pitch, -SEATED_PITCH_LIMIT, SEATED_PITCH_LIMIT)
	elif mode == &"WALKING":
		if is_inside_tree() and DisplayServer.get_name() != "headless":
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif mode == &"PEEPHOLE":
		set_flashlight(false)
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.player_mode_changed.emit(mode)


func toggle_flashlight() -> void:
	set_flashlight(not flashlight_on)


func set_flashlight(on: bool) -> void:
	flashlight_on = on
	if flashlight_spot != null:
		flashlight_spot.visible = on


func _input(event: InputEvent) -> void:
	if mode == &"JUMPSCARE" or (is_inside_tree() and get_tree().paused):
		return
	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if mode == &"WALKING" or (mode == &"SEATED" and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)):
			apply_look_delta(-mm.relative.x * mouse_sensitivity, -mm.relative.y * mouse_sensitivity)
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT and mode == &"CRT_FOCUS":
		set_mode(&"SEATED")
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo and (event as InputEventKey).physical_keycode == KEY_TAB:
		if mode == &"SEATED":
			set_mode(&"CRT_FOCUS")
		elif mode == &"CRT_FOCUS":
			set_mode(&"SEATED")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("stand_toggle"):
		if mode == &"SEATED" or mode == &"CRT_FOCUS":
			set_mode(&"WALKING")
		elif mode == &"WALKING" or mode == &"PEEPHOLE":
			set_mode(&"SEATED")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("flashlight") and mode == &"WALKING":
		toggle_flashlight()
		get_viewport().set_input_as_handled()


func apply_look_delta(dyaw: float, dpitch: float) -> void:
	yaw += dyaw
	pitch += dpitch
	if mode == &"SEATED":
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
	if mode == &"JUMPSCARE":
		return
	var speed_ratio: float = 0.0
	if mode == &"WALKING":
		var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		var basis_yaw := Basis(Vector3.UP, yaw)
		var move_dir := (basis_yaw * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()
		var want_sprint := Input.is_action_pressed("sprint") and stamina > 1.0 and move_dir.length() > 0.1
		step_stamina(delta, want_sprint, move_dir.length() > 0.1)
		var spd := SPRINT_SPEED if want_sprint else WALK_SPEED
		velocity.x = move_dir.x * spd
		velocity.z = move_dir.z * spd
		if not is_on_floor():
			velocity.y -= 9.8 * delta
		move_and_slide()
		var horiz_spd := Vector2(velocity.x, velocity.z).length()
		speed_ratio = clampf(horiz_spd / SPRINT_SPEED, 0.0, 1.0)
		if horiz_spd > 0.6 and is_on_floor():
			_step_timer += delta * (1.45 if want_sprint else 1.0)
			if _step_timer >= 0.48:
				_step_timer = 0.0
				var audio := get_node_or_null("/root/AudioSynth")
				if audio != null:
					audio.play_sfx(&"footstep")
		else:
			_step_timer = 0.25
	else:
		step_stamina(delta, false, false)

	var now_hallway := global_position.z < -2.1
	if now_hallway != _in_hallway:
		_in_hallway = now_hallway
		var eb := get_node_or_null("/root/EventBus")
		if eb != null:
			eb.hallway_entered.emit(_in_hallway)

	if _drowned_ref != null:
		var hit_drowned := false
		if flashlight_on and flashlight_ray != null:
			flashlight_ray.force_raycast_update()
			if flashlight_ray.is_colliding():
				var col := flashlight_ray.get_collider()
				if col != null and col.get_parent() == _drowned_ref:
					hit_drowned = true
		_drowned_ref.accumulate_flashlight(delta, hit_drowned)

	_process_interaction(delta)
	if camera_rig != null:
		camera_rig.update_rig(delta, speed_ratio, pitch, yaw)


func _process_interaction(delta: float) -> void:
	var hit := _raycast_interactable()
	if hit != _active_interactable:
		_cancel_hold()
		_active_interactable = hit
	if _active_interactable == null or not _active_interactable.can_interact({"mode": mode}):
		interact_prompt_changed.emit("", 0.0)
		return

	if Input.is_action_just_pressed("interact"):
		_holding = true
		_hold_elapsed = 0.0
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

	interact_prompt_changed.emit(_active_interactable.prompt_text, 0.0)


func _raycast_interactable() -> Interactable:
	if mode == &"JUMPSCARE":
		return null
	if mode == &"SEATED" and camera_rig != null and camera_rig.camera != null and is_inside_tree():
		var cam := camera_rig.camera
		var vp := get_viewport()
		if vp != null and DisplayServer.get_name() != "headless":
			var mpos := vp.get_mouse_position()
			var from := cam.project_ray_origin(mpos)
			var to := from + cam.project_ray_normal(mpos) * 3.2
			var query := PhysicsRayQueryParameters3D.create(from, to, 4)
			query.collide_with_areas = true
			query.collide_with_bodies = false
			var res := get_world_3d().direct_space_state.intersect_ray(query)
			if res.has("collider") and res["collider"] is Interactable:
				return res["collider"] as Interactable
	if interact_ray == null:
		return null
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
