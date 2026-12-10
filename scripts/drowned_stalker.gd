class_name DrownedStalker
extends Node3D

const STUN_DURATION: float = 15.0
const FLASHLIGHT_STUN_SEC: float = 1.0

var active: bool = false
var in_hallway: bool = false
var step_pos: int = 4
var stun_timer: float = 0.0
var burn_timer: float = 0.0
var step_positions: Array[Vector3] = [
	Vector3(0.0, 0.0, -6.2), # step 0: swipe range
	Vector3(0.0, 0.0, -5.2), # step 1
	Vector3(0.0, 0.0, -4.2), # step 2
	Vector3(0.0, 0.0, -3.2), # step 3
	Vector3(0.0, 0.0, -2.2), # step 4: far end
]

var _mirror_viewport: SubViewport = null
var _tea_ctrl: TeaCigaretteController = null


func _ready() -> void:
	visible = false
	apply_mirror_only_layer(self)
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.hallway_entered.connect(set_in_hallway)
		eb.tube_light_blinked.connect(_on_tube_blink)


func _process(delta: float) -> void:
	if stun_timer > 0.0:
		stun_timer = maxf(0.0, stun_timer - delta)
		if stun_timer <= 0.0 and in_hallway:
			activate_at_far_end()


func bind_mirror_and_tea(vp: SubViewport, tc: TeaCigaretteController) -> void:
	_mirror_viewport = vp
	_tea_ctrl = tc


func set_in_hallway(entered: bool) -> void:
	in_hallway = entered
	if _mirror_viewport != null:
		_mirror_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if entered else SubViewport.UPDATE_DISABLED
	if entered and stun_timer <= 0.0 and not active:
		activate_at_far_end()
	elif not entered:
		active = false
		visible = false


func activate_at_far_end() -> void:
	active = true
	visible = true
	burn_timer = 0.0
	set_step(4)


func set_step(new_step: int) -> void:
	step_pos = clampi(new_step, 0, 4)
	global_position = step_positions[step_pos]
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.drowned_step_changed.emit(step_pos)


func advance_step() -> void:
	if not active or stun_timer > 0.0:
		return
	if step_pos > 0:
		set_step(step_pos - 1)
	if step_pos == 0:
		_trigger_swipe()


func accumulate_flashlight(delta: float, is_hitting: bool) -> void:
	if not active or stun_timer > 0.0:
		burn_timer = 0.0
		return
	if is_hitting:
		burn_timer += delta
		if burn_timer >= FLASHLIGHT_STUN_SEC:
			stun()
	else:
		burn_timer = maxf(0.0, burn_timer - delta * 2.0)


func stun() -> void:
	active = false
	visible = false
	burn_timer = 0.0
	stun_timer = STUN_DURATION
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.drowned_stunned.emit()


func _trigger_swipe() -> void:
	active = false
	visible = false
	stun_timer = 12.0
	var gs := get_node_or_null("/root/GameState")
	if gs != null:
		gs.modify_wakefulness(-35.0, &"drowned")
	if _tea_ctrl != null:
		_tea_ctrl.lose_tea()
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.jumpscare_requested.emit(&"drowned", false)


func _on_tube_blink(is_off: bool) -> void:
	if is_off and active and in_hallway:
		advance_step()


static func apply_mirror_only_layer(node: Node) -> void:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.02, 0.02, 0.03, 1.0)
	var stack: Array[Node] = [node]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			mi.layers = 2 # Render Layer 2 (MirrorOnly)
			mi.material_override = mat
		for c in cur.get_children():
			stack.append(c)
