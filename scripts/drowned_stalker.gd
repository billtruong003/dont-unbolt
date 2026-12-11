class_name DrownedStalker
extends Node3D

const STUN_DURATION: float = 15.0
const FLASHLIGHT_STUN_SEC: float = 1.0
const MIRROR_FLASH_TRIGGER_SEC: float = 0.42
const GRACE_CLUTCH_SEC: float = 1.35

# 8-Waypoint Branch-Aware Hallway Graph:
# 0: Near Door, 1: Mid Hall, 2: T-Junction, 3: West Lobby, 4: Garage Turn, 5: Garage DP1, 6: East Stair, 7: Shrine DP2
const WAYPOINTS: Array[Vector3] = [
	Vector3(0.0, 0.0, -3.2),
	Vector3(0.0, 0.0, -5.6),
	Vector3(0.0, 0.0, -8.0),
	Vector3(-2.1, 0.0, -8.2),
	Vector3(-3.8, 0.0, -10.3),
	Vector3(-3.8, 0.0, -12.1),
	Vector3(2.1, 0.0, -8.0),
	Vector3(3.7, 0.0, -7.8),
]

const ADJACENCY := {
	0: [1],
	1: [0, 2],
	2: [1, 3, 6],
	3: [2, 4],
	4: [3, 5],
	5: [4],
	6: [2, 7],
	7: [6],
}

var active: bool = false
var in_hallway: bool = false
var step_pos: int = 4
var current_wp: int = 0
var stun_timer: float = 0.0
var burn_timer: float = 0.0
var mirror_burn_timer: float = 0.0
var mirror_pause_timer: float = 0.0
var mirror_glare_flash: float = 0.0
var mirror_repel_count: int = 0
var grace_warning_active: bool = false
var step_positions: Array[Vector3] = [
	Vector3(0.0, 0.0, -7.8),
	Vector3(0.0, 0.0, -6.5),
	Vector3(0.0, 0.0, -5.2),
	Vector3(0.0, 0.0, -4.1),
	Vector3(0.0, 0.0, -3.2),
]

var _mirror_viewports: Array[SubViewport] = []
var _tea_ctrl: TeaCigaretteController = null
var _player_ref: Node3D = null
var _anim_player: AnimationPlayer = null
var _burning_vis: bool = false
var _grace_timer: float = 0.0


func _ready() -> void:
	visible = false
	_anim_player = find_child("AnimationPlayer", true, false) as AnimationPlayer
	apply_mirror_only_layer(self)
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.hallway_entered.connect(set_in_hallway)
		eb.tube_light_blinked.connect(_on_tube_blink)


func _process(delta: float) -> void:
	if mirror_glare_flash > 0.0:
		mirror_glare_flash = maxf(0.0, mirror_glare_flash - delta * 2.2)
	if mirror_pause_timer > 0.0:
		mirror_pause_timer = maxf(0.0, mirror_pause_timer - delta)
	if grace_warning_active:
		_grace_timer -= delta
		if _grace_timer <= 0.0:
			grace_warning_active = false
			_trigger_swipe()
	if stun_timer > 0.0:
		stun_timer = maxf(0.0, stun_timer - delta)
		if stun_timer <= 0.0 and in_hallway:
			activate_at_far_end()


func bind_mirror_and_tea(vp: SubViewport, tc: TeaCigaretteController, player: Node3D = null) -> void:
	_mirror_viewports.clear()
	if vp != null:
		_mirror_viewports.append(vp)
	_tea_ctrl = tc
	_player_ref = player


func register_mirror_viewport(vp: SubViewport) -> void:
	if vp != null and not _mirror_viewports.has(vp):
		_mirror_viewports.append(vp)
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if in_hallway else SubViewport.UPDATE_DISABLED


func bind_player(player: Node3D) -> void:
	_player_ref = player


func set_in_hallway(entered: bool) -> void:
	in_hallway = entered
	for vp in _mirror_viewports:
		if is_instance_valid(vp):
			vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if entered else SubViewport.UPDATE_DISABLED
	if entered and stun_timer <= 0.0 and not active:
		activate_at_far_end()
	elif not entered:
		active = false
		visible = false
		grace_warning_active = false
		_set_layer_mask(2)


func activate_at_far_end() -> void:
	active = true
	visible = true
	burn_timer = 0.0
	mirror_burn_timer = 0.0
	grace_warning_active = false
	_set_layer_mask(2)
	if _player_ref != null and is_instance_valid(_player_ref):
		var p_wp := nearest_waypoint(_player_ref.global_position)
		current_wp = 2 if p_wp <= 1 else 0
		global_position = WAYPOINTS[current_wp]
		_face_target(_player_ref.global_position)
		step_pos = 4
	else:
		set_step(4)
	_play_anim(&"01_Idle_Stalk")


func set_step(new_step: int) -> void:
	step_pos = clampi(new_step, 0, 4)
	global_position = step_positions[step_pos]
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.drowned_step_changed.emit(step_pos)


func advance_step() -> void:
	if not active or stun_timer > 0.0 or mirror_pause_timer > 0.0 or grace_warning_active:
		return
	if _player_ref == null or not is_instance_valid(_player_ref):
		if step_pos > 0:
			set_step(step_pos - 1)
		if step_pos == 0:
			_trigger_swipe()
		return

	var target_wp := nearest_waypoint(_player_ref.global_position)
	var path := _bfs_path(current_wp, target_wp)
	if path.size() > 1:
		current_wp = path[1]
	global_position = WAYPOINTS[current_wp]
	_face_target(_player_ref.global_position)
	_play_anim(&"02_Stalk_Creep")

	var audio := get_node_or_null("/root/AudioSynth")
	if audio != null:
		var clip: StringName = &"wet_footstep" if audio.clips.has(&"wet_footstep") else &"footstep"
		audio.play_sfx_3d(clip, global_position + Vector3(0.0, 0.2, 0.0), 1.0)

	var rem_hops := maxi(0, path.size() - 2)
	var dist_3d := global_position.distance_to(_player_ref.global_position)
	step_pos = 0 if (rem_hops == 0 and dist_3d <= 2.35) else clampi(rem_hops + 1, 1, 4)
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.drowned_step_changed.emit(step_pos)
	if step_pos == 0:
		_start_grace_warning()


func _start_grace_warning() -> void:
	grace_warning_active = true
	_grace_timer = GRACE_CLUTCH_SEC
	var audio := get_node_or_null("/root/AudioSynth")
	if audio != null:
		audio.play_sfx(&"heartbeat", 3.0)
		audio.play_sfx(&"wet_footstep", 2.5)
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.voice_requested.emit("Bảo Vệ", "Đèn pin chập chờn — hơi lạnh sát gáy rồi, QUAY LẠI RỌI ĐÈN NGAY!", VisualVoiceBox.P0_CRITICAL, &"blip_guard", 2.2)


func accumulate_flashlight(delta: float, is_hitting: bool) -> void:
	if not active or stun_timer > 0.0:
		burn_timer = 0.0
		return
	if is_hitting:
		grace_warning_active = false
		burn_timer += delta
		if not _burning_vis:
			_burning_vis = true
			_set_layer_mask(3)
			_play_anim(&"03_Flashlight_Recoil")
		if burn_timer >= FLASHLIGHT_STUN_SEC:
			stun()
	else:
		if _burning_vis and burn_timer <= 0.05:
			_burning_vis = false
			_set_layer_mask(2)
			_play_anim(&"01_Idle_Stalk")
		burn_timer = maxf(0.0, burn_timer - delta * 2.0)


func accumulate_mirror_flash(delta: float, is_hitting_mirror: bool) -> void:
	if not active or stun_timer > 0.0 or mirror_pause_timer > 0.0:
		mirror_burn_timer = 0.0
		return
	if is_hitting_mirror:
		mirror_burn_timer += delta
		mirror_glare_flash = maxf(mirror_glare_flash, 0.25 * clampf(mirror_burn_timer / MIRROR_FLASH_TRIGGER_SEC, 0.0, 1.0))
		if mirror_burn_timer >= MIRROR_FLASH_TRIGGER_SEC:
			recoil_from_mirror_flash()
	else:
		mirror_burn_timer = maxf(0.0, mirror_burn_timer - delta * 2.2)


func recoil_from_mirror_flash() -> bool:
	if not active or stun_timer > 0.0:
		return false
	mirror_burn_timer = 0.0
	mirror_pause_timer = 5.0
	mirror_glare_flash = 1.0
	mirror_repel_count += 1
	grace_warning_active = false
	_play_anim(&"03_Flashlight_Recoil")
	if _player_ref != null and is_instance_valid(_player_ref):
		var p_wp := nearest_waypoint(_player_ref.global_position)
		current_wp = 0 if p_wp >= 2 else 2
		global_position = WAYPOINTS[current_wp]
		_face_target(_player_ref.global_position)
	step_pos = mini(4, step_pos + 2)
	var audio := get_node_or_null("/root/AudioSynth")
	if audio != null:
		audio.play_sfx(&"tube_flicker", 2.0)
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.drowned_step_changed.emit(step_pos)
		eb.voice_requested.emit("Bảo Vệ", "Chùm đèn pin phản chiếu qua gương cầu lồi làm bóng đen chói mắt lùi tít ra xa rồi!", VisualVoiceBox.P1_STORY, &"blip_guard", 2.8)
	return true


func stun() -> void:
	active = false
	visible = false
	burn_timer = 0.0
	mirror_burn_timer = 0.0
	grace_warning_active = false
	_burning_vis = false
	_set_layer_mask(2)
	stun_timer = STUN_DURATION
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.drowned_stunned.emit()
		eb.voice_requested.emit("Bảo Vệ", "Nó rít lên tan mất rồi! Tranh thủ làm cho xong rồi rút về phòng ngay!", VisualVoiceBox.P1_STORY, &"blip_guard", 2.8)


func _trigger_swipe() -> void:
	active = false
	visible = false
	grace_warning_active = false
	_burning_vis = false
	_set_layer_mask(2)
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


static func nearest_waypoint(pos: Vector3) -> int:
	var best_idx := 0
	var best_d := INF
	for i in range(WAYPOINTS.size()):
		var d := pos.distance_squared_to(WAYPOINTS[i])
		if d < best_d:
			best_d = d
			best_idx = i
	return best_idx


func _bfs_path(start_wp: int, goal_wp: int) -> Array[int]:
	if start_wp == goal_wp:
		return [start_wp]
	var queue: Array[Array] = [[start_wp]]
	var visited: Dictionary = {start_wp: true}
	while not queue.is_empty():
		var path: Array = queue.pop_front()
		var last: int = int(path[path.size() - 1])
		for nxt: int in ADJACENCY.get(last, []):
			if not visited.has(nxt):
				visited[nxt] = true
				var next_path := path.duplicate()
				next_path.append(nxt)
				if nxt == goal_wp:
					var typed: Array[int] = []
					for v in next_path:
						typed.append(int(v))
					return typed
				queue.append(next_path)
	return [start_wp]


func _face_target(tpos: Vector3) -> void:
	var dir := Vector3(tpos.x - global_position.x, 0.0, tpos.z - global_position.z)
	if dir.length_squared() > 0.01:
		rotation.y = atan2(dir.x, dir.z)


func _play_anim(anim_name: StringName) -> void:
	if _anim_player == null:
		return
	var s := String(anim_name)
	if _anim_player.has_animation(s):
		var a := _anim_player.get_animation(s)
		if a != null:
			a.loop_mode = Animation.LOOP_LINEAR
		_anim_player.play(s, 0.15)


func _set_layer_mask(mask: int) -> void:
	var stack: Array[Node] = [self]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is MeshInstance3D:
			(cur as MeshInstance3D).layers = mask
		for c in cur.get_children():
			stack.append(c)


static func apply_mirror_only_layer(node: Node) -> void:
	var stack: Array[Node] = [node]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			mi.layers = 2
		for c in cur.get_children():
			stack.append(c)
