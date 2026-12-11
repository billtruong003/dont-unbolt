class_name RadarController
extends Node

const MIN_FREQ: float = 0.0
const MAX_FREQ: float = 100.0
const LOCK_RADIUS: float = 15.0
const NEG_HALF_WIDTH: float = 3.0
const NEG_DWELL_TRIGGER: float = 1.5
const GLITCH_DURATION: float = 12.0
const CLUE_DWELL_SEC: float = 0.65

var active_channel: int = 1
var frequency: float = 50.0
var clarity: float = 0.0
var in_negative_coord: bool = false
var glitch_timer: float = 0.0

var target_freqs: Dictionary = {} # int -> float
var neg_zones: Dictionary = {}    # int -> Array[float]
var _neg_dwell: float = 0.0
var _neg_cooldown: float = 0.0
var _drifted_4am: bool = false
var _rng := RandomNumberGenerator.new()
var _visitor: Dictionary = {}
var _focused: bool = false
var _clue_time: float = 0.0
var _hint_phase: float = 0.0
var _last_hint_channel: int = 0
@onready var _stage := get_node_or_null("../DioramaStage") as DioramaStage
@onready var _relief := get_node_or_null("../../../../../Systems/TeaCigaretteController") as TeaCigaretteController
@onready var _clue_label := get_node_or_null("../DioramaStage/SubViewport/VerificationOverlay/ClueLabel") as Label


func _ready() -> void:
	process_priority = 5
	init_seed(12345)
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.crt_glitch_requested.connect(func(sec: float) -> void: glitch_timer = maxf(glitch_timer, sec))
		eb.door_knock_started.connect(set_visitor_case)
		eb.door_decision_made.connect(func(_o: bool, _r: bool, _id: StringName) -> void: set_visitor_case({}))
		eb.shift_started.connect(func(_m: StringName, _s: int) -> void: set_visitor_case({}))
		eb.player_mode_changed.connect(func(mode: StringName) -> void: _focused = mode == &"CRT_FOCUS")


func _process(delta: float) -> void:
	step(delta)


func init_seed(seed_val: int) -> void:
	_rng.seed = seed_val
	target_freqs.clear()
	neg_zones.clear()
	_neg_dwell = 0.0
	_neg_cooldown = 0.0
	glitch_timer = 0.0
	_drifted_4am = false

	var prev_target: float = -100.0
	frequency = 50.0
	for ch in range(1, 5):
		var tf: float = _rng.randf_range(16.0, 84.0)
		var tries: int = 0
		while absf(tf - prev_target) < 15.0 and tries < 20:
			tf = _rng.randf_range(16.0, 84.0)
			tries += 1
		target_freqs[ch] = tf
		prev_target = tf

		var zones: Array[float] = []
		var zone_count: int = _rng.randi_range(1, 2)
		for _z in range(zone_count):
			for _attempt in range(30):
				var candidate: float = _rng.randf_range(6.0, 94.0)
				if absf(candidate - tf) >= 13.5 and absf(candidate - 50.0) >= 8.0:
					var overlap := false
					for existing in zones:
						if absf(candidate - existing) < 8.0:
							overlap = true
							break
					if not overlap:
						zones.append(candidate)
						break
		neg_zones[ch] = zones

	_recompute_signal()


func set_channel(ch: int) -> void:
	active_channel = clampi(ch, 1, 4)
	_neg_dwell = 0.0
	_clue_time = 0.0
	_recompute_signal()


func set_frequency(freq: float) -> void:
	frequency = clampf(freq, MIN_FREQ, MAX_FREQ)
	_recompute_signal()


func tune_frequency(delta_freq: float) -> void:
	set_frequency(frequency + delta_freq)


func get_neg_dwell_ratio() -> float:
	return clampf(_neg_dwell / NEG_DWELL_TRIGGER, 0.0, 1.0)


func apply_4am_drift() -> void:
	if _drifted_4am:
		return
	_drifted_4am = true
	for ch in range(1, 5):
		var cur: float = float(target_freqs[ch])
		var dir: float = 1.0 if _rng.randf() > 0.5 else -1.0
		var shifted: float = clampf(cur + dir * 6.0, 10.0, 90.0)
		target_freqs[ch] = shifted
	_recompute_signal()


func step(delta: float) -> void:
	if glitch_timer > 0.0:
		glitch_timer = maxf(0.0, glitch_timer - delta)
	if _neg_cooldown > 0.0:
		_neg_cooldown = maxf(0.0, _neg_cooldown - delta)
	var gs_fx := get_node_or_null("/root/GameState")
	if _stage != null and (gs_fx == null or not gs_fx.shift_ended_flag):
		_stage.update_crt_fx(get_screen_clarity(), in_negative_coord, glitch_timer)
	_update_clue(delta)
	_update_channel_hint(delta)
	_refresh_feed_header()

	if in_negative_coord and _neg_cooldown <= 0.0:
		var gs := get_node_or_null("/root/GameState")
		if gs != null and gs.shift_mode == &"standard" and gs.in_game_hours < 1.0:
			return
		_neg_dwell += delta
		if _neg_dwell > NEG_DWELL_TRIGGER:
			_trigger_negative_coord()
	else:
		_neg_dwell = maxf(0.0, _neg_dwell - delta * 2.0)


func get_screen_clarity() -> float:
	var gs := get_node_or_null("/root/GameState")
	var panic: float = gs.get_panic_intensity() if gs != null else 0.0
	var smoke: float = _relief.get_smoke_density() if _relief != null else 0.0
	return clampf(clarity * (1.0 - 0.85 * panic) - 0.45 * smoke, 0.0, 1.0)


func set_visitor_case(data: Dictionary) -> void:
	_visitor = data
	_clue_time = 0.0


func inspect_channel_clue() -> StringName:
	if not _focused or clarity < 0.85 or get_screen_clarity() < 0.55 or in_negative_coord or glitch_timer > 0.0:
		return &""
	if int(_visitor.get("verification_stage", 0)) < ShiftConfig.VerificationStage.CRT:
		return &""
	var door := get_node_or_null("../../IronDoor") as DoorController
	if door != null and not is_same(door.active_case, _visitor):
		return &""
	return NpcCatalog.get_cctv_clue(active_channel, _visitor)


func _update_clue(delta: float) -> void:
	var key: StringName = inspect_channel_clue()
	_clue_time = _clue_time + delta if not key.is_empty() else 0.0
	var visible_clue: bool = _clue_time >= CLUE_DWELL_SEC
	if visible_clue:
		_visitor["tv_checked"] = true
	if _clue_label != null:
		_clue_label.visible = visible_clue
		if visible_clue:
			var loc := get_node_or_null("/root/Loc")
			if loc != null:
				_clue_label.text = loc.t(key)


func _refresh_feed_header() -> void:
	if _stage == null or _stage._osd_cam_lbl == null:
		return
	var loc := get_node_or_null("/root/Loc")
	if loc != null:
		var key := &"CCTV_NEGATIVE" if _stage._neg_subliminal > 0.35 else StringName("CCTV_FEED_%d" % active_channel)
		_stage._osd_cam_lbl.text = loc.t(key)
		if _stage._neg_subliminal > 0.35:
			_stage._osd_time_lbl.text = "%.2f MHz" % -frequency
		elif not loc.is_en():
			_stage._osd_time_lbl.text = _stage._osd_time_lbl.text.replace("REC", "GHI")


func get_hint_channel() -> int:
	var gs := get_node_or_null("/root/GameState")
	if gs == null or gs.get_verification_stage() != ShiftConfig.VerificationStage.CRT:
		return 0
	if _visitor.is_empty() or bool(_visitor.get("tv_checked", false)):
		return 0
	var door := get_node_or_null("../../IronDoor") as DoorController
	if door != null and not is_same(door.active_case, _visitor):
		return 0
	var npc := _visitor.get("npc") as NpcProfile
	return npc.cam_channel if npc != null else 0


func _update_channel_hint(delta: float) -> void:
	if _stage == null:
		return
	var hint: int = get_hint_channel()
	if hint == 0 and _last_hint_channel == 0:
		return
	_stage.update_tuner_hardware(active_channel, frequency, clarity, in_negative_coord)
	_last_hint_channel = hint
	if hint > 0 and hint <= _stage._btn_mats.size():
		_hint_phase = fmod(_hint_phase + delta, 2.0)
		var tint: Color = _stage._btn_mats[hint - 1].albedo_color
		var pulse: float = 0.25 + 0.35 * (0.5 + 0.5 * sin(_hint_phase * PI))
		_stage._btn_mats[hint - 1].albedo_color = tint.lerp(Color(0.95, 0.82, 0.32), pulse)


func _trigger_negative_coord() -> void:
	_neg_dwell = 0.0
	_neg_cooldown = 8.0
	glitch_timer = GLITCH_DURATION
	var gs := get_node_or_null("/root/GameState")
	if gs != null:
		gs.neg_coord_hits += 1
		gs.modify_wakefulness(-20.0, &"negative_coord")
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.negative_coord_triggered.emit(active_channel)
		eb.crt_glitch_requested.emit(GLITCH_DURATION)


func _recompute_signal() -> void:
	var target: float = float(target_freqs.get(active_channel, 50.0))
	var dist: float = absf(frequency - target)
	var sweet_mult: float = 1.0
	var gs := get_node_or_null("/root/GameState")
	if gs != null and gs.has_method("get_diff_param"):
		sweet_mult = float(gs.get_diff_param("radar_sweet_mult", 1.0))
	var eff_radius: float = maxf(6.0, LOCK_RADIUS * sweet_mult)
	clarity = clampf(1.0 - dist / eff_radius, 0.0, 1.0)
	in_negative_coord = false
	var zones: Array = neg_zones.get(active_channel, [])
	for z in zones:
		if absf(frequency - float(z)) <= NEG_HALF_WIDTH:
			in_negative_coord = true
			break
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.radar_tuned.emit(active_channel, frequency, clarity, in_negative_coord)
