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
var seal_mode_enabled: bool = false
var seal_protected: bool = true
var puddle_trap_active: bool = false
var puddle_submerged_timer: float = 0.0
var puddle_banish_progress: float = 0.0
var puddle_banish_count: int = 0
var door_seep_active: bool = false
var dp2_down_elapsed: float = 0.0
var puddle_world_pos: Vector3 = Vector3(0.45, 0.0, -7.85)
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
		eb.hallway_entered.connect(_on_hallway_entered_signal)
		eb.tube_light_blinked.connect(_on_tube_blink)
		eb.dp_state_changed.connect(_on_dp_seal_changed)


func enable_incense_seal_mode(dp2_currently_on: bool = true) -> void:
	seal_mode_enabled = true
	seal_protected = dp2_currently_on
	_sync_seal_state(dp2_currently_on, true)


func _on_hallway_entered_signal(entered: bool) -> void:
	if seal_mode_enabled and seal_protected:
		in_hallway = entered
		for vp in _mirror_viewports:
			if is_instance_valid(vp):
				vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if entered else SubViewport.UPDATE_DISABLED
		active = false
		visible = false
		grace_warning_active = false
		return
	set_in_hallway(entered)


func _on_dp_seal_changed(dp_id: StringName, is_on: bool, _dur: float) -> void:
	if dp_id != &"dp2" or not seal_mode_enabled:
		return
	_sync_seal_state(is_on, false)


func _sync_seal_state(dp2_is_on: bool, silent: bool) -> void:
	seal_protected = dp2_is_on
	var eb := get_node_or_null("/root/EventBus")
	var loc := get_node_or_null("/root/Loc")
	if dp2_is_on:
		puddle_trap_active = false
		puddle_submerged_timer = 0.0
		puddle_banish_progress = 0.0
		door_seep_active = false
		dp2_down_elapsed = 0.0
		active = false
		visible = false
		grace_warning_active = false
		var gs := get_node_or_null("/root/GameState")
		if gs != null and ("drowned_strikes" in gs):
			gs.drowned_strikes = 0
		if eb != null:
			eb.drowned_puddle_state_changed.emit(false, false, false)
	else:
		puddle_trap_active = true
		puddle_submerged_timer = 0.0
		puddle_banish_progress = 0.0
		dp2_down_elapsed = 0.0
		door_seep_active = false
		if eb != null:
			eb.drowned_puddle_state_changed.emit(true, false, false)
			if not silent:
				var msg := "Bát hương cầu thang tắt lạnh rồi... Nước đen dưới hầm B1 đang trào lên giữa hành lang, nhớ rọi đèn pin ép nó lặn xuống!"
				if loc != null:
					msg = loc.tr_pair(msg, "The stairwell incense died... Black Basement B1 water is bubbling up in the hallway—shine your flashlight on the puddle to force it down!")
				eb.voice_requested.emit("Bảo Vệ", msg, VisualVoiceBox.P0_CRITICAL, &"blip_guard", 3.6)


func is_puddle_submerged() -> bool:
	return puddle_submerged_timer > 0.0


func accumulate_puddle_flashlight(delta: float, is_hitting_puddle: bool) -> bool:
	if not puddle_trap_active or is_puddle_submerged():
		puddle_banish_progress = 0.0
		return false
	if is_hitting_puddle:
		puddle_banish_progress += delta
		var gs := get_node_or_null("/root/GameState")
		var req_sec: float = float(gs.get_diff_param("puddle_banish_sec", 0.75)) if (gs != null and gs.has_method("get_diff_param")) else 0.75
		if puddle_banish_progress >= req_sec:
			return banish_rising_puddle()
	else:
		puddle_banish_progress = maxf(0.0, puddle_banish_progress - delta * 1.8)
	return false


func banish_rising_puddle() -> bool:
	if not puddle_trap_active:
		return false
	var gs := get_node_or_null("/root/GameState")
	var sub_dur: float = float(gs.get_diff_param("puddle_submerge_sec", 12.0)) if (gs != null and gs.has_method("get_diff_param")) else 12.0
	puddle_banish_progress = 0.0
	puddle_submerged_timer = sub_dur
	puddle_banish_count += 1
	var audio := get_node_or_null("/root/AudioSynth")
	if audio != null:
		audio.play_sfx_3d(&"drowned_hiss", puddle_world_pos + Vector3(0.0, 0.3, 0.0), 1.5)
	var eb := get_node_or_null("/root/EventBus")
	var loc := get_node_or_null("/root/Loc")
	if eb != null:
		eb.drowned_puddle_state_changed.emit(true, true, door_seep_active)
		var msg := "Chùm đèn pin đốt làm đôi tay dưới vũng nước đen thụt xuống gạch rồi — tranh thủ chạy qua thắp lại nhang!"
		if loc != null:
			msg = loc.tr_pair(msg, "The flashlight beam forced those pale hands back beneath the tiles—sprint past and relight the incense now!")
		eb.voice_requested.emit("Bảo Vệ", msg, VisualVoiceBox.P1_STORY, &"blip_guard", 2.9)
	return true


func check_player_puddle_step(player_pos: Vector3) -> bool:
	if not puddle_trap_active or is_puddle_submerged() or not in_hallway:
		return false
	var flat_d := Vector2(player_pos.x - puddle_world_pos.x, player_pos.z - puddle_world_pos.z).length()
	if flat_d <= 1.18:
		puddle_submerged_timer = 10.0
		var audio := get_node_or_null("/root/AudioSynth")
		if audio != null:
			audio.play_sfx(&"puddle_splash", 2.5)
		var gs := get_node_or_null("/root/GameState")
		var fatal_drown := false
		if gs != null and ("drowned_strikes" in gs):
			gs.drowned_strikes += 1
			fatal_drown = (gs.drowned_strikes >= 2)
		if fatal_drown:
			var eb_f := get_node_or_null("/root/EventBus")
			if eb_f != null:
				eb_f.jumpscare_requested.emit(&"drowned", true)
		else:
			_trigger_swipe()
		return true
	return false


func _process(delta: float) -> void:
	if mirror_glare_flash > 0.0:
		mirror_glare_flash = maxf(0.0, mirror_glare_flash - delta * 2.2)
	if mirror_pause_timer > 0.0:
		mirror_pause_timer = maxf(0.0, mirror_pause_timer - delta)
	if puddle_trap_active:
		if puddle_submerged_timer > 0.0:
			puddle_submerged_timer = maxf(0.0, puddle_submerged_timer - delta)
			if puddle_submerged_timer <= 0.0:
				var eb_r := get_node_or_null("/root/EventBus")
				if eb_r != null:
					eb_r.drowned_puddle_state_changed.emit(true, false, door_seep_active)
		dp2_down_elapsed += delta
		if not door_seep_active and dp2_down_elapsed >= 20.0:
			door_seep_active = true
			var audio := get_node_or_null("/root/AudioSynth")
			if audio != null:
				audio.play_sfx_3d(&"puddle_bubble", Vector3(0.0, 0.05, -1.65), 2.0)
				audio.play_sfx(&"ghost_whisper", -4.0)
			var eb_s := get_node_or_null("/root/EventBus")
			var loc := get_node_or_null("/root/Loc")
			if eb_s != null:
				eb_s.drowned_puddle_state_changed.emit(true, is_puddle_submerged(), true)
				var smsg := "Nước đen từ tầng hầm đã rỉ tràn qua gầm cửa sắt vào phòng trực rồi! Phải ra châm lại bát hương cầu thang ngay!"
				if loc != null:
					smsg = loc.tr_pair(smsg, "Black basement water is oozing right under the iron door into the booth! Take your flashlight and relight the stairwell incense now!")
				eb_s.voice_requested.emit("Bảo Vệ", smsg, VisualVoiceBox.P0_CRITICAL, &"blip_guard", 3.8)
		if _player_ref != null and is_instance_valid(_player_ref):
			check_player_puddle_step(_player_ref.global_position)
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
	if puddle_trap_active and not is_puddle_submerged():
		mirror_glare_flash = 1.0
		mirror_repel_count += 1
		banish_rising_puddle()
		return true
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
