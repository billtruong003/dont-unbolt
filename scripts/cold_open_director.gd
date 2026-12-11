class_name ColdOpenDirector
extends Control

signal cold_open_finished()

const SHOT_1_DUR: float = 6.6
const SHOT_2_DUR: float = 7.0
const SHOT_3_DUR: float = 6.8

var is_playing: bool = false
var fast_mode: bool = false
var current_shot: int = 0
var shots_visited: Array[int] = []

var _player: PlayerController = null
var _door: DoorController = null
var _hud: HudController = null
var _ftue: FtuePhone = null
var _caption_lbl: Label = null
var _skip_lbl: Label = null
var _fade_rect: ColorRect = null
var _boil_frame: int = 0
var _boil_tick: float = 0.0
var _skip_hold: float = 0.0
var _skip_requested: bool = false
var _full_caption: String = ""
var _typed_chars: int = 0
var _type_accum: float = 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	draw.connect(_draw_letterbox_and_vhs)

	_caption_lbl = Label.new()
	_caption_lbl.name = "IntroCaption"
	_caption_lbl.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_caption_lbl.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_caption_lbl.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_caption_lbl.offset_left = -460.0
	_caption_lbl.offset_right = 460.0
	_caption_lbl.offset_top = -132.0
	_caption_lbl.offset_bottom = -52.0
	_caption_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caption_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	SketchUi.style_retro_label(_caption_lbl, 16, Color(0.93, 0.90, 0.80, 0.98), 5)
	add_child(_caption_lbl)

	_skip_lbl = Label.new()
	_skip_lbl.name = "SkipHint"
	_skip_lbl.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_skip_lbl.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_skip_lbl.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_skip_lbl.offset_left = -420.0
	_skip_lbl.offset_right = -26.0
	_skip_lbl.offset_top = -36.0
	_skip_lbl.offset_bottom = -12.0
	_skip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	SketchUi.style_retro_label(_skip_lbl, 12, Color(0.78, 0.75, 0.66, 0.62), 3)
	add_child(_skip_lbl)

	_fade_rect = ColorRect.new()
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.color = Color(0.01, 0.01, 0.015, 1.0)
	add_child(_fade_rect)


func _t(k: StringName) -> String:
	var loc := get_node_or_null("/root/Loc")
	return str(loc.t(k)) if loc != null else String(k)


func request_skip() -> void:
	_skip_requested = true


func play_sequence(player: PlayerController, door: DoorController, hud: HudController, ftue: FtuePhone) -> void:
	_player = player
	_door = door
	_hud = hud
	_ftue = ftue
	is_playing = true
	_skip_requested = false
	_skip_hold = 0.0
	shots_visited.clear()

	var gs := get_node_or_null("/root/GameState")
	var sd := get_node_or_null("/root/ShaderDirector")
	if sd != null and sd.fast_test_mode:
		fast_mode = true

	if gs != null:
		gs.shift_active = false
	if _hud != null:
		_hud.cold_open_active = true
		_hud._refresh_vhs_objective()
	if _player != null:
		_player.mode = &"COLD_OPEN"
		if _player.hands != null:
			_player.hands.visible = false
	_skip_lbl.text = _t(&"INTRO_SKIP")

	var audio := get_node_or_null("/root/AudioSynth")
	if audio != null:
		audio.play_sfx_varied(&"radio_static", -6.0, 0.85, 0.95)

	# SHOT 1: Rainy Night Front Gate & Parked Motorbike (CH-1)
	await _run_dolly_shot(
		1,
		Vector3(-10.48, -8.52, -0.45),
		Vector3(-9.68, -8.42, -0.88),
		Vector3(-10.0, -9.22, -2.55),
		56.0,
		SHOT_1_DUR,
		_t(&"INTRO_SHOT_1"),
		true
	)

	# SHOT 2: Sealed Concrete Basement B1 Slab & 3 Glowing Incense Sticks Under Stairs (DP2)
	if not _skip_requested and is_inside_tree():
		if audio != null:
			audio.play_sfx_varied(&"wooden_moktak", -7.0, 0.82, 0.92)
		await _run_dolly_shot(
			2,
			Vector3(3.15, 0.66, -8.45),
			Vector3(4.18, 0.86, -8.08),
			Vector3(5.46, 0.72, -7.85),
			54.0,
			SHOT_2_DUR,
			_t(&"INTRO_SHOT_2"),
			true
		)

	# SHOT 3: Slow Glide Through SafeRoom Threshold Straight Into Guard's Seated Eyes (0 Cut!)
	if not _skip_requested and is_inside_tree():
		if _door != null:
			_door.set_door_open(true)
		var seat_pos := Vector3(-0.10, 1.24, -0.22)
		var seat_look := Vector3(-0.04, 1.02, -1.45)
		if _player != null and _player.seat_anchor != null:
			seat_pos = _player.seat_anchor.global_position
			var end_basis := Basis(Vector3.UP, _player._seat_base_yaw) * Basis(Vector3.RIGHT, deg_to_rad(-10.0))
			seat_look = seat_pos - end_basis.z * 1.5
		await _run_dolly_shot(
			3,
			Vector3(0.0, 1.48, -2.32),
			seat_pos,
			seat_look,
			72.0,
			SHOT_3_DUR,
			_t(&"INTRO_SHOT_3"),
			false
		)

	_finish_into_gameplay()


func _run_dolly_shot(shot_idx: int, p_from: Vector3, p_to: Vector3, look_target: Vector3, fov_to: float, dur: float, caption: String, fade_end: bool) -> void:
	current_shot = shot_idx
	if not shots_visited.has(shot_idx):
		shots_visited.append(shot_idx)
	_full_caption = caption
	_caption_lbl.text = caption
	_caption_lbl.visible_characters = 0
	_typed_chars = 0
	_type_accum = 0.0

	var eff_dur := 0.08 if fast_mode else dur
	var elapsed := 0.0
	var fov_from := 58.0 if shot_idx < 3 else 62.0
	while elapsed < eff_dur and not _skip_requested and is_inside_tree():
		var step_dt := 0.025 if fast_mode else get_process_delta_time()
		if step_dt <= 0.0:
			step_dt = 0.016
		elapsed += step_dt
		var r := clampf(elapsed / maxf(eff_dur, 0.01), 0.0, 1.0)
		var smooth_r := r * r * (3.0 - 2.0 * r)

		# Smooth fade in / out between shots (Shot 3 stays 0.0 fade at end for seamless 0-cut merge!)
		if r < 0.16:
			_fade_rect.color.a = 1.0 - (r / 0.16)
		elif fade_end and r > 0.86:
			_fade_rect.color.a = (r - 0.86) / 0.14
		else:
			_fade_rect.color.a = 0.0

		if _player != null and _player.camera_rig != null:
			var cur_p := p_from.lerp(p_to, smooth_r)
			_player.camera_rig.global_position = cur_p
			var cur_look := look_target
			if shot_idx == 3:
				cur_look = Vector3(-0.04, 1.06, -0.68).lerp(look_target, smooth_r)
			if cur_p.distance_squared_to(cur_look) > 0.005:
				_player.camera_rig.look_at(cur_look, Vector3.UP)
			if _player.camera_rig.camera != null:
				_player.camera_rig.camera.position = Vector3.ZERO
				_player.camera_rig.camera.fov = lerpf(fov_from, fov_to, smooth_r)

		_type_accum += step_dt
		var target_chars := _full_caption.length() if fast_mode else int(_type_accum * 26.0)
		if target_chars > _typed_chars:
			_typed_chars = mini(_full_caption.length(), target_chars)
			_caption_lbl.visible_characters = _typed_chars

		if Input.is_physical_key_pressed(KEY_SPACE):
			_skip_hold += step_dt
			if _skip_hold >= 0.38:
				_skip_requested = true
				break
		else:
			_skip_hold = maxf(0.0, _skip_hold - step_dt * 2.0)

		_boil_tick += step_dt
		if _boil_tick >= 0.166:
			_boil_tick = 0.0
			_boil_frame = (_boil_frame + 1) % 24
			queue_redraw()

		await get_tree().process_frame


func _finish_into_gameplay() -> void:
	is_playing = false
	if _door != null and _door.is_open:
		_door.set_door_open(false)
	var audio := get_node_or_null("/root/AudioSynth")
	if audio != null:
		audio.play_sfx(&"door_latch_heavy", -2.0)
	var gs := get_node_or_null("/root/GameState")
	if gs != null and not gs.shift_ended_flag:
		gs.in_game_hours = 0.0
		gs.wakefulness = gs.config.wake_max
		gs.shift_active = true
	if _player != null:
		_player.yaw = _player._seat_base_yaw
		_player.pitch = deg_to_rad(-10.0)
		if _player.hands != null:
			_player.hands.visible = true
		if _player.camera_rig != null and _player.camera_rig.camera != null:
			_player.camera_rig.camera.fov = 72.0
		_player.mode = &"WALKING" # Force clean anchor transition into SEATED
		_player.set_mode(&"SEATED")
		if _player.camera_rig != null:
			_player.camera_rig.snap_to_target()
			_player.camera_rig.update_rig(0.016, 0.0, _player.pitch, _player.yaw)
	if _hud != null:
		_hud.cold_open_active = false
		_hud._last_obj_text = ""
		_hud._refresh_vhs_objective()
	if _ftue != null and gs != null and gs.shift_mode == &"standard":
		_ftue.start_ftue()
	cold_open_finished.emit()
	queue_free()


func _draw_letterbox_and_vhs() -> void:
	var sz := size
	draw_rect(Rect2(0, 0, sz.x, 46.0), Color(0.01, 0.01, 0.015, 0.92), true)
	draw_rect(Rect2(0, sz.y - 142.0, sz.x, 142.0), Color(0.01, 0.01, 0.015, 0.86), true)
	for y in range(0, int(sz.y), 4):
		draw_line(Vector2(0, y), Vector2(sz.x, y), Color(0, 0, 0, 0.14), 1.0)
	SketchUi.draw_ink_smudge(self, Rect2(sz.x * 0.5 - 450.0, sz.y - 134.0, 900.0, 84.0), _boil_frame, 0.75)
