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
	&"crt_hum": -22.0,
	&"radio_static": -16.0,
	&"neg_coord_screech": -12.0,
	&"phone_ring": -8.0,
	&"door_knock": -6.0,
	&"iron_door_creak": -9.0,
	&"footstep": -14.0,
	&"breaker_clunk": -8.0,
	&"match_strike": -9.0,
	&"water_pour": -11.0,
	&"cig_inhale": -12.0,
	&"tube_flicker": -18.0,
	&"heartbeat": -10.0,
	&"jumpscare_burst": -4.0,
	&"morning_chime": -6.0,
}

var clips: Dictionary = {} # StringName -> AudioStream
var _players: Dictionary = {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 20261210
	_build_all_clips()
	_connect_events()


func _connect_events() -> void:
	var eb := get_node_or_null("/root/EventBus")
	if eb == null:
		return
	eb.phone_ring_changed.connect(func(r: bool) -> void:
		if r:
			play_sfx(&"phone_ring")
	)
	eb.tube_light_blinked.connect(func(off: bool) -> void:
		if off:
			play_sfx(&"tube_flicker")
	)
	eb.door_knock_started.connect(func(_c: Dictionary) -> void: play_sfx(&"door_knock"))
	eb.negative_coord_triggered.connect(func(_ch: int) -> void: play_sfx(&"neg_coord_screech"))
	eb.jumpscare_requested.connect(func(_e: StringName, _f: bool) -> void: play_sfx(&"jumpscare_burst"))
	eb.shift_ended.connect(func(eid: StringName, _s: Dictionary) -> void:
		if eid == &"dawn_6am":
			play_sfx(&"morning_chime")
	)


func play_sfx(clip_id: StringName, vol_db: float = 0.0) -> void:
	var stream: AudioStream = clips.get(clip_id, null)
	if stream == null:
		return
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.bus = CLIP_BUS.get(clip_id, &"SFX")
	p.volume_db = float(CLIP_DEFAULT_DB.get(clip_id, -6.0)) + vol_db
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
				return 0.65 * sin(TAU * 60.0 * t) + 0.35 * sin(TAU * 120.0 * t)
			)
		&"radio_static":
			dur = 2.0
			var lp: float = 0.0
			samples = _gen_samples(dur, func(_t: float, _i: int) -> float:
				lp = lerpf(lp, _rng.randf_range(-1.0, 1.0), 0.35)
				return lp
			)
		&"neg_coord_screech":
			dur = 1.5
			samples = _gen_samples(dur, func(t: float, _i: int) -> float:
				var fm := 420.0 + 95.0 * sin(TAU * 9.0 * t)
				return 0.65 * sin(TAU * fm * t) + 0.35 * sin(TAU * 55.0 * t)
			)
		&"phone_ring":
			dur = 1.2
			samples = _gen_samples(dur, func(t: float, _i: int) -> float:
				var on := (t < 0.4) or (t > 0.6 and t < 1.0)
				if not on:
					return 0.0
				var mod := 0.5 + 0.5 * sin(TAU * 20.0 * t)
				return mod * (0.5 * sin(TAU * 440.0 * t) + 0.5 * sin(TAU * 480.0 * t))
			)
		&"door_knock":
			dur = 0.9
			samples = _gen_samples(dur, func(t: float, _i: int) -> float:
				var s: float = 0.0
				for kt: float in [0.05, 0.32, 0.58]:
					var dt: float = t - kt
					if dt >= 0.0 and dt < 0.14:
						var env := exp(-dt * 28.0)
						s += env * (0.7 * sin(TAU * 110.0 * dt) + 0.3 * _rng.randf_range(-1.0, 1.0))
				return s
			)
		&"iron_door_creak":
			dur = 0.65
			samples = _gen_samples(dur, func(t: float, _i: int) -> float:
				var f := lerpf(280.0, 620.0, t / 0.65)
				var env := sin(PI * t / 0.65)
				return env * (0.65 * sin(TAU * f * t) + 0.35 * _rng.randf_range(-0.5, 0.5))
			)
		&"footstep":
			dur = 0.14
			samples = _gen_samples(dur, func(t: float, _i: int) -> float:
				var env := exp(-t * 24.0)
				return env * (0.65 * sin(TAU * 85.0 * t) + 0.35 * _rng.randf_range(-1.0, 1.0))
			)
		&"breaker_clunk":
			dur = 0.4
			samples = _gen_samples(dur, func(t: float, _i: int) -> float:
				var click := exp(-t * 40.0) * sin(TAU * 180.0 * t)
				var hum := (1.0 - t / 0.4) * 0.45 * sin(TAU * 60.0 * t)
				return click + hum
			)
		&"match_strike":
			dur = 0.55
			samples = _gen_samples(dur, func(t: float, _i: int) -> float:
				var scrape := exp(-t * 14.0) * _rng.randf_range(-1.0, 1.0)
				var whoosh := sin(PI * clampf((t - 0.1) / 0.45, 0.0, 1.0)) * 0.55 * sin(TAU * 140.0 * t)
				return scrape * 0.6 + whoosh
			)
		&"water_pour":
			dur = 1.5
			var lp2: float = 0.0
			samples = _gen_samples(dur, func(t: float, _i: int) -> float:
				lp2 = lerpf(lp2, _rng.randf_range(-1.0, 1.0), 0.22)
				var bub := 0.4 * sin(TAU * (450.0 + 300.0 * sin(TAU * 6.0 * t)) * t)
				return 0.6 * lp2 + 0.4 * bub
			)
		&"cig_inhale":
			dur = 1.1
			var lp3: float = 0.0
			samples = _gen_samples(dur, func(t: float, _i: int) -> float:
				lp3 = lerpf(lp3, _rng.randf_range(-1.0, 1.0), 0.18)
				return sin(PI * t / 1.1) * lp3
			)
		&"tube_flicker":
			dur = 0.12
			samples = _gen_samples(dur, func(t: float, _i: int) -> float:
				var p2: float = exp(-maxf(0.0, t - 0.05) * 45.0) if t >= 0.05 else 0.0
				var env := exp(-t * 45.0) + p2
				return env * 0.55 * sin(TAU * 680.0 * t)
			)
		&"heartbeat":
			dur = 0.6
			samples = _gen_samples(dur, func(t: float, _i: int) -> float:
				var p1 := exp(-t * 18.0) * sin(TAU * 55.0 * t)
				var p2: float = (exp(-maxf(0.0, t - 0.22) * 18.0) * sin(TAU * 42.0 * (t - 0.22))) if t >= 0.22 else 0.0
				return p1 + 0.8 * p2
			)
		&"jumpscare_burst":
			dur = 1.1
			samples = _gen_samples(dur, func(t: float, _i: int) -> float:
				var env := exp(-t * 1.4)
				var chord := sin(TAU * 233.0 * t) + sin(TAU * 247.0 * t) + 0.7 * sin(TAU * 1100.0 * t)
				return env * (0.55 * (chord / 2.7) + 0.45 * _rng.randf_range(-1.0, 1.0))
			)
		_: # morning_chime
			dur = 2.5
			samples = _gen_samples(dur, func(t: float, _i: int) -> float:
				var env := minf(1.0, t * 8.0) * exp(-t * 0.9)
				var c := sin(TAU * 261.63 * t) + sin(TAU * 329.63 * t) + sin(TAU * 392.0 * t) + 0.6 * sin(TAU * 523.25 * t)
				return env * (c / 3.6)
			)

	return _pack_wav(samples, 0.82)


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
	f.store_16(1) # PCM
	f.store_16(1) # mono
	f.store_32(sr)
	f.store_32(sr * 2)
	f.store_16(2)
	f.store_16(16)
	f.store_buffer("data".to_ascii_buffer())
	f.store_32(data_size)
	f.store_buffer(pcm)
	f.close()
	return true
