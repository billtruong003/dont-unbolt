extends Node

const SAMPLE_RATE: int = 22050
const CLIP_BUS := {
	&"crt_hum": &"Ambient",
	&"radio_static": &"SFX",
	&"neg_coord_screech": &"SFX",
	&"phone_ring": &"SFX",
	&"door_knock": &"SFX",
	&"iron_door_creak": &"SFX",
	&"footstep": &"SFX",
	&"breaker_clunk": &"SFX",
	&"match_strike": &"SFX",
	&"water_pour": &"SFX",
	&"cig_inhale": &"SFX",
	&"tube_flicker": &"SFX",
	&"heartbeat": &"SFX",
	&"jumpscare_burst": &"Jumpscare",
	&"morning_chime": &"Ambient",
}

const CLIP_DEFAULT_DB := {
	&"crt_hum": -26.0,
	&"radio_static": -20.0,
	&"neg_coord_screech": -14.0,
	&"phone_ring": -11.0,
	&"door_knock": -7.0,
	&"iron_door_creak": -11.0,
	&"footstep": -15.0,
	&"breaker_clunk": -9.0,
	&"match_strike": -10.0,
	&"water_pour": -13.0,
	&"cig_inhale": -12.0,
	&"tube_flicker": -16.0,
	&"heartbeat": -11.0,
	&"jumpscare_burst": -5.0,
	&"morning_chime": -7.0,
}

var clips: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _ambient_player: AudioStreamPlayer = null
var _in_hallway: bool = false
var _phone_ringing: bool = false
var _phone_timer: float = 0.0
var _last_tune_sfx_ms: int = 0


func _ready() -> void:
	_rng.seed = 20261210
	_build_all_clips()
	_connect_events()


func _process(delta: float) -> void:
	if _phone_ringing:
		_phone_timer -= delta
		if _phone_timer <= 0.0:
			_phone_timer = 3.4
			play_sfx(&"phone_ring")


func start_shift_ambient() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if _ambient_player == null:
		_ambient_player = AudioStreamPlayer.new()
		_ambient_player.bus = &"Ambient"
		add_child(_ambient_player)
	var hum := clips.get(&"crt_hum") as AudioStreamWAV
	if hum != null:
		hum.loop_mode = AudioStreamWAV.LOOP_FORWARD
		hum.loop_begin = 0
		hum.loop_end = int(2.0 * SAMPLE_RATE)
		_ambient_player.stream = hum
		_ambient_player.volume_db = CLIP_DEFAULT_DB[&"crt_hum"]
		if not _ambient_player.playing:
			_ambient_player.play()


func stop_shift_ambient() -> void:
	_phone_ringing = false
	if _ambient_player != null and _ambient_player.playing:
		_ambient_player.stop()


func _connect_events() -> void:
	var eb := get_node_or_null("/root/EventBus")
	if eb == null:
		return
	eb.hallway_entered.connect(func(entered: bool) -> void: _in_hallway = entered)
	eb.phone_ring_changed.connect(func(r: bool) -> void:
		_phone_ringing = r
		_phone_timer = 3.4
		if r:
			play_sfx(&"phone_ring")
	)
	eb.tube_light_blinked.connect(func(off: bool) -> void:
		if off and _in_hallway:
			play_sfx(&"tube_flicker")
	)
	eb.radar_tuned.connect(func(_ch: int, _f: float, cl: float, in_neg: bool) -> void:
		var now_ms := Time.get_ticks_msec()
		if now_ms - _last_tune_sfx_ms > 280 and cl < 0.85:
			_last_tune_sfx_ms = now_ms
			var duck_db := lerpf(0.0, -14.0, cl)
			if in_neg:
				play_sfx(&"neg_coord_screech", -6.0)
			else:
				play_sfx(&"radio_static", duck_db)
	)
	eb.door_knock_started.connect(func(_c: Dictionary) -> void: play_sfx(&"door_knock"))
	eb.dp_state_changed.connect(func(dp_id: StringName, is_on: bool, _d: float) -> void:
		if not is_on and dp_id == &"dp1":
			play_sfx(&"breaker_clunk", 2.0)
	)
	eb.negative_coord_triggered.connect(func(_ch: int) -> void: play_sfx(&"neg_coord_screech"))
	eb.jumpscare_requested.connect(func(_e: StringName, _f: bool) -> void: play_sfx(&"jumpscare_burst"))
	eb.shift_ended.connect(func(eid: StringName, _s: Dictionary) -> void:
		stop_shift_ambient()
		if eid == &"dawn_6am":
			play_sfx(&"morning_chime")
	)


func play_sfx(clip_id: StringName, vol_db: float = 0.0) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var stream: AudioStream = clips.get(clip_id, null)
	if stream == null:
		return
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.bus = CLIP_BUS.get(clip_id, &"SFX")
	p.volume_db = float(CLIP_DEFAULT_DB.get(clip_id, -8.0)) + vol_db
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


func set_master_volume(linear: float) -> void:
	var idx := AudioServer.get_bus_index(&"Master")
	if idx >= 0:
		AudioServer.set_bus_volume_db(idx, linear_to_db(clampf(linear, 0.001, 1.0)))


func export_all_wavs(res_dir: String) -> int:
	var dir := DirAccess.open("res://")
	if dir != null:
		dir.make_dir_recursive(res_dir.trim_prefix("res://"))
	var count: int = 0
	for cid in CLIP_BUS.keys():
		var wav := clips.get(cid) as AudioStreamWAV
		if wav == null:
			continue
		var path := ProjectSettings.globalize_path("%s/%s.wav" % [res_dir, str(cid)])
		if _write_wav_file(path, wav.data, SAMPLE_RATE):
			count += 1
	return count


func _build_all_clips() -> void:
	for cid in CLIP_BUS.keys():
		var ogg_path := "res://assets/audio/%s.ogg" % str(cid)
		if ResourceLoader.exists(ogg_path):
			clips[cid] = load(ogg_path)
		else:
			clips[cid] = _synth_clip(cid)


func _synth_clip(cid: StringName) -> AudioStreamWAV:
	var dur: float = 1.0
	var samples: PackedFloat32Array
	match cid:
		&"crt_hum":
			dur = 2.0
			samples = _gen_samples(dur, func(t: float, _i: int) -> float:
				return 0.75 * sin(TAU * 50.0 * t) + 0.25 * sin(TAU * 100.0 * t)
			)
		&"radio_static":
			dur = 0.28
			var lp: float = 0.0
			samples = _gen_samples(dur, func(t: float, _i: int) -> float:
				lp = lerpf(lp, _rng.randf_range(-1.0, 1.0), 0.14)
				return sin(PI * t / 0.28) * lp
			)
		&"neg_coord_screech":
			dur = 1.2
			samples = _gen_samples(dur, func(t: float, _i: int) -> float:
				var env := sin(PI * t / 1.2)
				var beat := 0.55 * sin(TAU * 110.0 * t) + 0.45 * sin(TAU * 116.5 * t) + 0.22 * sin(TAU * 330.0 * t)
				return env * beat
			)
		&"phone_ring":
			dur = 1.1
			samples = _gen_samples(dur, func(t: float, _i: int) -> float:
				var on := (t < 0.38) or (t > 0.56 and t < 0.94)
				if not on:
					return 0.0
				var mod := 0.4 + 0.6 * absf(sin(TAU * 16.0 * t))
				var bell := 0.5 * sin(TAU * 520.0 * t) + 0.35 * sin(TAU * 660.0 * t) + 0.15 * sin(TAU * 1040.0 * t)
				return mod * bell
			)
		&"door_knock":
			dur = 0.9
			var lp_k: float = 0.0
			samples = _gen_samples(dur, func(t: float, _i: int) -> float:
				lp_k = lerpf(lp_k, _rng.randf_range(-1.0, 1.0), 0.25)
				var s: float = 0.0
				for kt: float in [0.05, 0.32, 0.58]:
					var dt: float = t - kt
					if dt >= 0.0 and dt < 0.16:
						var env := exp(-dt * 24.0)
						s += env * (0.6 * sin(TAU * 82.0 * dt) + 0.25 * sin(TAU * 145.0 * dt) + 0.15 * lp_k)
				return s
			)
		&"iron_door_creak":
			dur = 0.65
			var lp_c: float = 0.0
			samples = _gen_samples(dur, func(t: float, _i: int) -> float:
				lp_c = lerpf(lp_c, _rng.randf_range(-1.0, 1.0), 0.12)
				var f := lerpf(145.0, 290.0, t / 0.65)
				var env := sin(PI * t / 0.65)
				return env * (0.55 * sin(TAU * f * t) + 0.45 * lp_c)
			)
		&"footstep":
			dur = 0.13
			var lp_f: float = 0.0
			samples = _gen_samples(dur, func(t: float, _i: int) -> float:
				lp_f = lerpf(lp_f, _rng.randf_range(-1.0, 1.0), 0.18)
				var env := exp(-t * 28.0)
				return env * (0.7 * sin(TAU * 68.0 * t) + 0.3 * lp_f)
			)
		&"breaker_clunk":
			dur = 0.4
			samples = _gen_samples(dur, func(t: float, _i: int) -> float:
				var click := exp(-t * 36.0) * sin(TAU * 150.0 * t)
				var hum := (1.0 - t / 0.4) * 0.4 * sin(TAU * 55.0 * t)
				return click + hum
			)
		&"match_strike":
			dur = 0.55
			var lp_m: float = 0.0
			samples = _gen_samples(dur, func(t: float, _i: int) -> float:
				lp_m = lerpf(lp_m, _rng.randf_range(-1.0, 1.0), 0.32)
				var scrape := exp(-t * 16.0) * lp_m
				var whoosh := sin(PI * clampf((t - 0.1) / 0.45, 0.0, 1.0)) * 0.55 * sin(TAU * 120.0 * t)
				return scrape * 0.5 + whoosh
			)
		&"water_pour":
			dur = 1.2
			var lp2: float = 0.0
			samples = _gen_samples(dur, func(t: float, _i: int) -> float:
				lp2 = lerpf(lp2, _rng.randf_range(-1.0, 1.0), 0.15)
				var env := sin(PI * t / 1.2)
				var bub := 0.3 * sin(TAU * (320.0 + 180.0 * sin(TAU * 5.0 * t)) * t)
				return env * (0.7 * lp2 + 0.3 * bub)
			)
		&"cig_inhale":
			dur = 1.0
			var lp3: float = 0.0
			samples = _gen_samples(dur, func(t: float, _i: int) -> float:
				lp3 = lerpf(lp3, _rng.randf_range(-1.0, 1.0), 0.12)
				return sin(PI * t / 1.0) * lp3
			)
		&"tube_flicker":
			dur = 0.11
			var lp_t: float = 0.0
			samples = _gen_samples(dur, func(t: float, _i: int) -> float:
				lp_t = lerpf(lp_t, _rng.randf_range(-1.0, 1.0), 0.25)
				var p2: float = exp(-maxf(0.0, t - 0.045) * 48.0) if t >= 0.045 else 0.0
				var env := exp(-t * 48.0) + p2
				return env * (0.45 * sin(TAU * 380.0 * t) + 0.55 * lp_t)
			)
		&"heartbeat":
			dur = 0.65
			samples = _gen_samples(dur, func(t: float, _i: int) -> float:
				var p1 := exp(-t * 16.0) * sin(TAU * 52.0 * t)
				var p2: float = (exp(-maxf(0.0, t - 0.22) * 16.0) * sin(TAU * 40.0 * (t - 0.22))) if t >= 0.22 else 0.0
				return p1 + 0.78 * p2
			)
		&"jumpscare_burst":
			dur = 1.0
			var lp_j: float = 0.0
			samples = _gen_samples(dur, func(t: float, _i: int) -> float:
				lp_j = lerpf(lp_j, _rng.randf_range(-1.0, 1.0), 0.4)
				var env := exp(-t * 1.6)
				var chord := sin(TAU * 155.0 * t) + sin(TAU * 164.0 * t) + 0.5 * sin(TAU * 466.0 * t)
				return env * (0.6 * (chord / 2.5) + 0.4 * lp_j)
			)
		_: # morning_chime
			dur = 2.5
			samples = _gen_samples(dur, func(t: float, _i: int) -> float:
				var env := minf(1.0, t * 8.0) * exp(-t * 0.9)
				var c := sin(TAU * 261.63 * t) + sin(TAU * 329.63 * t) + sin(TAU * 392.0 * t) + 0.6 * sin(TAU * 523.25 * t)
				return env * (c / 3.6)
			)

	return _pack_wav(samples, 0.78)


func _gen_samples(dur: float, fn: Callable) -> PackedFloat32Array:
	var n: int = int(dur * float(SAMPLE_RATE))
	var arr := PackedFloat32Array()
	arr.resize(n)
	for i in range(n):
		arr[i] = float(fn.call(float(i) / float(SAMPLE_RATE), i))
	return arr


func _pack_wav(samples: PackedFloat32Array, target_peak: float) -> AudioStreamWAV:
	var n := samples.size()
	var mean: float = 0.0
	for i in range(n):
		mean += samples[i]
	mean /= float(maxi(n, 1))

	var max_abs: float = 0.0001
	for i in range(n):
		samples[i] -= mean
		max_abs = maxf(max_abs, absf(samples[i]))
	var scale: float = target_peak / max_abs

	var pcm := PackedByteArray()
	pcm.resize(n * 2)
	for i in range(n):
		var v: int = clampi(int(roundf(samples[i] * scale * 32767.0)), -32767, 32767)
		pcm[i * 2] = v & 0xFF
		pcm[i * 2 + 1] = (v >> 8) & 0xFF

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = pcm
	return wav


func _write_wav_file(path: String, pcm: PackedByteArray, sr: int) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	var data_size := pcm.size()
	f.store_buffer("RIFF".to_ascii_buffer())
	f.store_32(36 + data_size)
	f.store_buffer("WAVE".to_ascii_buffer())
	f.store_buffer("fmt ".to_ascii_buffer())
	f.store_32(16)
	f.store_16(1)
	f.store_16(1)
	f.store_32(sr)
	f.store_32(sr * 2)
	f.store_16(2)
	f.store_16(16)
	f.store_buffer("data".to_ascii_buffer())
	f.store_32(data_size)
	f.store_buffer(pcm)
	f.close()
	return true
