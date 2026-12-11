extends Node

signal sound_played(clip_id: StringName)

const THREAT_CUES := {&"breaker": &"breaker_clunk", &"incense": &"wooden_moktak", &"intrusion": &"iron_door_creak"}

const SAMPLE_RATE: int = 22050
const HALLWAY_BUS: StringName = &"World3D_Hallway"
const OCCLUDED_CUTOFF_HZ: float = 720.0
const OPEN_CUTOFF_HZ: float = 20000.0

const CLIP_BUS := {
	&"crt_hum": &"Ambient",
	&"radio_static": &"SFX",
	&"neg_coord_screech": &"SFX",
	&"phone_ring": &"SFX",
	&"door_knock": &"World3D_Hallway",
	&"iron_door_creak": &"World3D_Hallway",
	&"footstep": &"SFX",
	&"breaker_clunk": &"World3D_Hallway",
	&"match_strike": &"SFX",
	&"water_pour": &"World3D_Hallway",
	&"cig_inhale": &"SFX",
	&"tube_flicker": &"World3D_Hallway",
	&"heartbeat": &"SFX",
	&"jumpscare_burst": &"Jumpscare",
	&"morning_chime": &"Ambient",
	&"switch_click": &"SFX",
	&"crt_btn_clunk": &"SFX",
	&"paper_rustle": &"SFX",
	&"lighter_flick": &"SFX",
	&"cup_gulp": &"SFX",
	&"door_latch_heavy": &"SFX",
	&"watch_beep": &"SFX",
	&"wet_footstep": &"World3D_Hallway",
	&"wooden_moktak": &"World3D_Hallway",
	&"blip_guard": &"VoiceRadio",
	&"blip_male": &"VoiceRadio",
	&"blip_female": &"VoiceRadio",
	&"blip_anomaly": &"VoiceRadio",
}

const CLIP_DEFAULT_DB := {
	&"crt_hum": -14.0,
	&"radio_static": -10.0,
	&"neg_coord_screech": -4.0,
	&"phone_ring": -2.5,
	&"door_knock": 0.0,
	&"iron_door_creak": -2.0,
	&"footstep": -4.5,
	&"breaker_clunk": -1.0,
	&"match_strike": -2.0,
	&"water_pour": -3.5,
	&"cig_inhale": -4.0,
	&"tube_flicker": -5.0,
	&"heartbeat": -2.0,
	&"jumpscare_burst": 0.0,
	&"morning_chime": -2.0,
	&"switch_click": -2.5,
	&"crt_btn_clunk": -3.0,
	&"paper_rustle": -4.0,
	&"lighter_flick": -2.5,
	&"cup_gulp": -3.0,
	&"door_latch_heavy": -1.0,
	&"watch_beep": -9.0,
	&"wet_footstep": -2.0,
	&"wooden_moktak": -1.5,
	&"blip_guard": -8.0,
	&"blip_male": -7.0,
	&"blip_female": -7.0,
	&"blip_anomaly": -6.0,
}

const HORROR_BANK_KEYS: Array[StringName] = [
	&"ambient_pipes", &"ambient_occult", &"ambient_wind", &"tension_drone",
	&"scare_sub_01", &"scare_sub_02",
	&"scare_shriek_01", &"scare_shriek_02", &"scare_shriek_03",
	&"scare_crunch_01", &"scare_crunch_02",
	&"drowned_hiss", &"puddle_bubble", &"puddle_splash", &"ghost_whisper",
]

var clips: Dictionary = {}
var horror_bank: Dictionary = {}
var real_wav_loaded_count: int = 0
var last_pitch_played: float = 1.0
var last_scare_mix: Dictionary = {}
var world_audio_root: Node = null
var _rng := RandomNumberGenerator.new()
var _ambient_player: AudioStreamPlayer = null
var _horror_amb_player: AudioStreamPlayer = null
var _in_hallway: bool = false
var _phone_ringing: bool = false
var _phone_timer: float = 0.0
var _last_tune_sfx_ms: int = 0
var _last_channel: int = 1
var _last_tea_cups: int = 1


func _ready() -> void:
	_rng.seed = 20261210
	_ensure_hallway_bus()
	_ensure_jumpscare_bus()
	set_hallway_occlusion(false)
	_build_all_clips()
	_connect_events()
	var gs := get_node_or_null("/root/GameState")
	if gs != null:
		set_master_volume(float(gs.user_master_vol))
		if "user_ambient_vol" in gs:
			set_ambient_volume(float(gs.user_ambient_vol))
		if "user_sfx_vol" in gs:
			set_sfx_volume(float(gs.user_sfx_vol))
		if "user_scare_vol" in gs:
			set_scare_volume(float(gs.user_scare_vol))


func _process(delta: float) -> void:
	if _phone_ringing:
		_phone_timer -= delta
		if _phone_timer <= 0.0:
			_phone_timer = 3.4
			play_sfx(&"phone_ring")


func _ensure_jumpscare_bus() -> void:
	var idx := AudioServer.get_bus_index(&"Jumpscare")
	if idx == -1:
		AudioServer.add_bus()
		idx = AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, "Jumpscare")
		AudioServer.set_bus_send(idx, &"Master")
		AudioServer.set_bus_volume_db(idx, 0.0)


func set_scare_volume(linear: float) -> void:
	_ensure_jumpscare_bus()
	var idx := AudioServer.get_bus_index(&"Jumpscare")
	if idx >= 0:
		AudioServer.set_bus_volume_db(idx, linear_to_db(clampf(linear, 0.001, 1.25)))


func set_ambient_volume(linear: float) -> void:
	var idx := AudioServer.get_bus_index(&"Ambient")
	if idx >= 0:
		AudioServer.set_bus_volume_db(idx, linear_to_db(clampf(linear, 0.001, 1.25)))


func set_sfx_volume(linear: float) -> void:
	var db := linear_to_db(clampf(linear, 0.001, 1.25))
	for bname: StringName in [&"SFX", &"World3D_Hallway", &"VoiceRadio"]:
		var idx := AudioServer.get_bus_index(bname)
		if idx >= 0:
			AudioServer.set_bus_volume_db(idx, db)


func get_scare_bus_db() -> float:
	_ensure_jumpscare_bus()
	var idx := AudioServer.get_bus_index(&"Jumpscare")
	return AudioServer.get_bus_volume_db(idx) if idx >= 0 else 0.0


func _get_stream(clip_id: StringName) -> AudioStream:
	if clips.has(clip_id):
		return clips[clip_id] as AudioStream
	if horror_bank.has(clip_id):
		return horror_bank[clip_id] as AudioStream
	return null


func _ensure_hallway_bus() -> void:
	var idx := AudioServer.get_bus_index(HALLWAY_BUS)
	if idx == -1:
		AudioServer.add_bus()
		idx = AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, String(HALLWAY_BUS))
		AudioServer.set_bus_send(idx, &"Master")
		AudioServer.set_bus_volume_db(idx, -1.0)
	var has_lpf := false
	var has_rev := false
	for ei in range(AudioServer.get_bus_effect_count(idx)):
		var fx := AudioServer.get_bus_effect(idx, ei)
		if fx is AudioEffectLowPassFilter:
			has_lpf = true
		elif fx is AudioEffectReverb:
			has_rev = true
	if not has_lpf:
		var lpf := AudioEffectLowPassFilter.new()
		lpf.cutoff_hz = OCCLUDED_CUTOFF_HZ
		lpf.resonance = 0.45
		AudioServer.add_bus_effect(idx, lpf, 0)
	if not has_rev:
		var rev := AudioEffectReverb.new()
		rev.room_size = 0.62
		rev.damping = 0.52
		rev.wet = 0.22
		AudioServer.add_bus_effect(idx, rev)


func set_hallway_occlusion(in_hallway: bool) -> void:
	_in_hallway = in_hallway
	_ensure_hallway_bus()
	var idx := AudioServer.get_bus_index(HALLWAY_BUS)
	if idx < 0:
		return
	for ei in range(AudioServer.get_bus_effect_count(idx)):
		var fx := AudioServer.get_bus_effect(idx, ei)
		if fx is AudioEffectLowPassFilter:
			(fx as AudioEffectLowPassFilter).cutoff_hz = OPEN_CUTOFF_HZ if in_hallway else OCCLUDED_CUTOFF_HZ
			break


func get_hallway_lowpass_cutoff() -> float:
	var idx := AudioServer.get_bus_index(HALLWAY_BUS)
	if idx < 0:
		return 0.0
	for ei in range(AudioServer.get_bus_effect_count(idx)):
		var fx := AudioServer.get_bus_effect(idx, ei)
		if fx is AudioEffectLowPassFilter:
			return (fx as AudioEffectLowPassFilter).cutoff_hz
	return 0.0


func set_ambient_duck(ducked: bool) -> void:
	for bname: StringName in [&"Ambient", HALLWAY_BUS]:
		var idx := AudioServer.get_bus_index(bname)
		if idx >= 0:
			var base_db := -4.0 if bname == &"Ambient" else -1.0
			AudioServer.set_bus_volume_db(idx, -38.0 if ducked else base_db)


func start_menu_ambient() -> void:
	if DisplayServer.get_name() == "headless":
		return
	set_ambient_duck(false)
	if _horror_amb_player == null:
		_horror_amb_player = AudioStreamPlayer.new()
		_horror_amb_player.bus = &"Ambient"
		add_child(_horror_amb_player)
	_set_horror_ambient_bed(&"ambient_wind", -7.5)


func start_shift_ambient() -> void:
	if DisplayServer.get_name() == "headless":
		return
	set_ambient_duck(false)
	if _ambient_player == null:
		_ambient_player = AudioStreamPlayer.new()
		_ambient_player.bus = &"Ambient"
		add_child(_ambient_player)
	var hum := clips.get(&"crt_hum") as AudioStreamWAV
	if hum != null:
		hum.loop_mode = AudioStreamWAV.LOOP_FORWARD
		hum.loop_begin = 0
		hum.loop_end = maxi(1, int(hum.data.size() / 2) - 32)
		_ambient_player.stream = hum
		_ambient_player.volume_db = CLIP_DEFAULT_DB[&"crt_hum"]
		if not _ambient_player.playing:
			_ambient_player.play()
	if _horror_amb_player == null:
		_horror_amb_player = AudioStreamPlayer.new()
		_horror_amb_player.bus = &"Ambient"
		add_child(_horror_amb_player)
	_set_horror_ambient_bed(&"ambient_wind", -6.5)


func _set_horror_ambient_bed(bed_id: StringName, vol_db: float) -> void:
	if DisplayServer.get_name() == "headless" or _horror_amb_player == null:
		return
	var bed := horror_bank.get(bed_id) as AudioStreamWAV
	if bed == null:
		return
	bed.loop_mode = AudioStreamWAV.LOOP_FORWARD
	bed.loop_begin = 0
	bed.loop_end = maxi(1, int(bed.data.size() / 2) - 32)
	if _horror_amb_player.stream != bed or not _horror_amb_player.playing:
		_horror_amb_player.stream = bed
		_horror_amb_player.volume_db = vol_db
		_horror_amb_player.play()


func stop_shift_ambient() -> void:
	_phone_ringing = false
	set_ambient_duck(false)
	if _ambient_player != null and _ambient_player.playing:
		_ambient_player.stop()
	if _horror_amb_player != null and _horror_amb_player.playing:
		_horror_amb_player.stop()


func _connect_events() -> void:
	var eb := get_node_or_null("/root/EventBus")
	if eb == null:
		return
	eb.shift_started.connect(func(_m: StringName, _s: int) -> void:
		_last_tea_cups = 1
		set_hallway_occlusion(false)
		set_ambient_duck(false)
	)
	eb.hallway_entered.connect(func(entered: bool) -> void: set_hallway_occlusion(entered))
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
	eb.radar_tuned.connect(func(ch: int, _f: float, cl: float, in_neg: bool) -> void:
		if ch != _last_channel:
			_last_channel = ch
			play_sfx(&"crt_btn_clunk")
		var now_ms := Time.get_ticks_msec()
		if now_ms - _last_tune_sfx_ms > 280 and cl < 0.85:
			_last_tune_sfx_ms = now_ms
			var duck_db := lerpf(0.0, -14.0, cl)
			if in_neg:
				play_sfx(&"neg_coord_screech", -6.0)
			else:
				play_sfx(&"radio_static", duck_db)
	)
	eb.document_inspect_changed.connect(func(_open: bool, _k: StringName) -> void:
		play_sfx(&"paper_rustle")
	)
	eb.tea_changed.connect(func(cups: int, _max_c: int) -> void:
		if cups < _last_tea_cups and not _in_hallway:
			play_sfx(&"cup_gulp")
		_last_tea_cups = cups
	)
	eb.smoke_started.connect(func(_d: float) -> void:
		play_sfx(&"lighter_flick")
		play_sfx(&"cig_inhale", -2.0)
	)
	eb.door_knock_started.connect(func(_c: Dictionary) -> void:
		play_sfx_3d(&"door_knock", Vector3(0.0, 1.45, -2.02), 2.0)
	)
	eb.dp_state_changed.connect(func(dp_id: StringName, is_on: bool, _d: float) -> void:
		if not is_on and dp_id == &"dp1":
			play_sfx_3d(&"breaker_clunk", Vector3(-3.75, 1.30, -13.65), 3.0)
		elif not is_on and dp_id == &"dp2":
			play_sfx_3d(&"puddle_bubble", Vector3(5.20, 0.35, -7.85), 2.5)
			_set_horror_ambient_bed(&"ambient_occult", -4.5)
		elif is_on and dp_id == &"dp2":
			_set_horror_ambient_bed(&"ambient_pipes" if _in_hallway else &"ambient_wind", -6.5)
	)
	eb.negative_coord_triggered.connect(func(_ch: int) -> void: play_sfx_varied(&"neg_coord_screech", 0.0, 0.88, 1.12))
	eb.jumpscare_requested.connect(func(ent: StringName, _f: bool) -> void: play_layered_jumpscare(ent))
	eb.shift_ended.connect(func(eid: StringName, _s: Dictionary) -> void:
		stop_shift_ambient()
		if eid == &"dawn_6am":
			play_sfx(&"morning_chime")
	)


func play_sfx(clip_id: StringName, vol_db: float = 0.0) -> void:
	play_sfx_varied(clip_id, vol_db, 1.0, 1.0)


func play_threat_cue(threat: StringName) -> void:
	if THREAT_CUES.has(threat):
		play_sfx(THREAT_CUES[threat], -4.0)



func play_sfx_varied(clip_id: StringName, vol_db: float = 0.0, pitch_min: float = 0.88, pitch_max: float = 1.12) -> float:
	sound_played.emit(clip_id)
	var chosen_pitch: float = 1.0 if absf(pitch_max - pitch_min) < 0.001 else _rng.randf_range(pitch_min, pitch_max)
	last_pitch_played = chosen_pitch
	if DisplayServer.get_name() == "headless":
		return chosen_pitch
	var stream: AudioStream = _get_stream(clip_id)
	if stream == null:
		return chosen_pitch
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.bus = CLIP_BUS.get(clip_id, &"SFX")
	p.pitch_scale = chosen_pitch
	p.volume_db = float(CLIP_DEFAULT_DB.get(clip_id, -10.0)) + vol_db
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
	return chosen_pitch


func play_layered_jumpscare(style: StringName = &"mimic") -> Dictionary:
	var subs: Array[StringName] = [&"scare_sub_01", &"scare_sub_02"]
	var crunches: Array[StringName] = [&"scare_crunch_01", &"scare_crunch_02"]
	var shrieks: Array[StringName] = [&"scare_shriek_01", &"scare_shriek_02", &"scare_shriek_03"]
	var sub_id: StringName = subs[_rng.randi_range(0, subs.size() - 1)]
	var crunch_id: StringName = crunches[_rng.randi_range(0, crunches.size() - 1)]
	var shriek_id: StringName = shrieks[_rng.randi_range(0, shrieks.size() - 1)]
	var sub_pitch := _rng.randf_range(0.86, 1.06)
	var crunch_pitch := _rng.randf_range(0.85, 1.18)
	var shriek_pitch := _rng.randf_range(0.80, 1.22)
	var d1_ms := _rng.randi_range(10, 26)
	var d2_ms := _rng.randi_range(24, 48)
	last_scare_mix = {
		"style": style,
		"sub": sub_id,
		"crunch": crunch_id,
		"shriek": shriek_id,
		"sub_pitch": sub_pitch,
		"crunch_pitch": crunch_pitch,
		"shriek_pitch": shriek_pitch,
		"crunch_delay_ms": d1_ms,
		"shriek_delay_ms": d2_ms,
	}
	if DisplayServer.get_name() == "headless":
		return last_scare_mix
	_spawn_bus_layer(sub_id, &"Jumpscare", -3.5, sub_pitch, 0.0)
	_spawn_bus_layer(crunch_id, &"Jumpscare", -4.5, crunch_pitch, float(d1_ms) * 0.001)
	_spawn_bus_layer(shriek_id, &"Jumpscare", -3.0, shriek_pitch, float(d2_ms) * 0.001)
	return last_scare_mix


func _spawn_bus_layer(cid: StringName, bus_name: StringName, db: float, pitch: float, delay_sec: float) -> void:
	var stream := _get_stream(cid)
	if stream == null or not is_inside_tree():
		return
	if delay_sec > 0.002:
		await get_tree().create_timer(delay_sec).timeout
		if not is_inside_tree():
			return
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.bus = bus_name
	p.volume_db = db
	p.pitch_scale = pitch
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


func play_sfx_3d(clip_id: StringName, world_pos: Vector3, vol_db: float = 0.0, pitch_jitter: float = 0.06) -> void:
	sound_played.emit(clip_id)
	if DisplayServer.get_name() == "headless":
		return
	if world_audio_root == null or not is_instance_valid(world_audio_root) or not world_audio_root.is_inside_tree():
		play_sfx_varied(clip_id, vol_db, 1.0 - pitch_jitter, 1.0 + pitch_jitter)
		return
	var stream: AudioStream = _get_stream(clip_id)
	if stream == null:
		return
	var p3 := AudioStreamPlayer3D.new()
	p3.stream = stream
	p3.bus = HALLWAY_BUS
	p3.unit_size = 6.5
	p3.max_distance = 24.0
	p3.pitch_scale = _rng.randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter) if pitch_jitter > 0.001 else 1.0
	p3.volume_db = float(CLIP_DEFAULT_DB.get(clip_id, -10.0)) + vol_db
	world_audio_root.add_child(p3)
	p3.global_position = world_pos
	p3.finished.connect(p3.queue_free)
	p3.play()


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
	real_wav_loaded_count = 0
	for cid in CLIP_BUS.keys():
		var wav_path := "res://assets/audio/%s.wav" % str(cid)
		var loaded := _load_wav_from_disk(wav_path)
		if loaded != null:
			clips[cid] = loaded
			real_wav_loaded_count += 1
		else:
			clips[cid] = _synth_clip(cid)
	horror_bank.clear()
	for hid in HORROR_BANK_KEYS:
		var h_path := "res://assets/audio/%s.wav" % str(hid)
		var h_wav := _load_wav_from_disk(h_path)
		if h_wav != null:
			horror_bank[hid] = h_wav
			real_wav_loaded_count += 1


func _load_wav_from_disk(res_path: String) -> AudioStreamWAV:
	if not FileAccess.file_exists(res_path):
		return null
	var raw := FileAccess.get_file_as_bytes(res_path)
	if raw.size() <= 44:
		return null
	if raw.slice(0, 4).get_string_from_ascii() != "RIFF":
		return null
	var pos: int = 12
	var sr: int = SAMPLE_RATE
	var chans: int = 1
	var pcm := PackedByteArray()
	while pos + 8 <= raw.size():
		var chunk_id := raw.slice(pos, pos + 4).get_string_from_ascii()
		var chunk_sz := raw.decode_u32(pos + 4)
		pos += 8
		if pos + chunk_sz > raw.size():
			break
		if chunk_id == "fmt " and chunk_sz >= 16:
			chans = raw.decode_u16(pos + 2)
			sr = raw.decode_u32(pos + 4)
		elif chunk_id == "data":
			pcm = raw.slice(pos, pos + chunk_sz)
			break
		pos += chunk_sz + (chunk_sz % 2)
	if pcm.is_empty():
		return null
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sr
	wav.stereo = (chans > 1)
	wav.data = pcm
	return wav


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
				return env * (0.55 * sin(TAU * 110.0 * t) + 0.45 * sin(TAU * 116.5 * t) + 0.22 * sin(TAU * 330.0 * t))
			)
		&"phone_ring":
			dur = 1.1
			samples = _gen_samples(dur, func(t: float, _i: int) -> float:
				if not ((t < 0.38) or (t > 0.56 and t < 0.94)):
					return 0.0
				var mod := 0.4 + 0.6 * absf(sin(TAU * 16.0 * t))
				return mod * (0.5 * sin(TAU * 520.0 * t) + 0.35 * sin(TAU * 660.0 * t) + 0.15 * sin(TAU * 1040.0 * t))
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
						s += exp(-dt * 24.0) * (0.6 * sin(TAU * 82.0 * dt) + 0.25 * sin(TAU * 145.0 * dt) + 0.15 * lp_k)
				return s
			)
		&"iron_door_creak":
			dur = 0.65
			var lp_c: float = 0.0
			samples = _gen_samples(dur, func(t: float, _i: int) -> float:
				lp_c = lerpf(lp_c, _rng.randf_range(-1.0, 1.0), 0.12)
				var f := lerpf(145.0, 290.0, t / 0.65)
				return sin(PI * t / 0.65) * (0.55 * sin(TAU * f * t) + 0.45 * lp_c)
			)
		&"footstep":
			dur = 0.13
			var lp_f: float = 0.0
			samples = _gen_samples(dur, func(t: float, _i: int) -> float:
				lp_f = lerpf(lp_f, _rng.randf_range(-1.0, 1.0), 0.18)
				return exp(-t * 28.0) * (0.7 * sin(TAU * 68.0 * t) + 0.3 * lp_f)
			)
		&"breaker_clunk":
			dur = 0.40
			samples = _gen_samples(dur, func(t: float, _i: int) -> float:
				return exp(-t * 36.0) * sin(TAU * 150.0 * t) + (1.0 - t / 0.4) * 0.4 * sin(TAU * 55.0 * t)
			)
		&"match_strike":
			dur = 0.55
			var lp_m: float = 0.0
			samples = _gen_samples(dur, func(t: float, _i: int) -> float:
				lp_m = lerpf(lp_m, _rng.randf_range(-1.0, 1.0), 0.32)
				var whoosh := sin(PI * clampf((t - 0.1) / 0.45, 0.0, 1.0)) * 0.55 * sin(TAU * 120.0 * t)
				return exp(-t * 16.0) * lp_m * 0.5 + whoosh
			)
		&"water_pour":
			dur = 1.2
			var lp2: float = 0.0
			samples = _gen_samples(dur, func(t: float, _i: int) -> float:
				lp2 = lerpf(lp2, _rng.randf_range(-1.0, 1.0), 0.15)
				var bub := 0.3 * sin(TAU * (320.0 + 180.0 * sin(TAU * 5.0 * t)) * t)
				return sin(PI * t / 1.2) * (0.7 * lp2 + 0.3 * bub)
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
				return (exp(-t * 48.0) + p2) * (0.45 * sin(TAU * 380.0 * t) + 0.55 * lp_t)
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
				var chord := sin(TAU * 155.0 * t) + sin(TAU * 164.0 * t) + 0.5 * sin(TAU * 466.0 * t)
				return exp(-t * 1.6) * (0.6 * (chord / 2.5) + 0.4 * lp_j)
			)
		&"switch_click":
			dur = 0.08
			var lp_sw: float = 0.0
			samples = _gen_samples(dur, func(t: float, _i: int) -> float:
				lp_sw = lerpf(lp_sw, _rng.randf_range(-1.0, 1.0), 0.35)
				return exp(-t * 46.0) * (0.65 * sin(TAU * 430.0 * t) + 0.35 * lp_sw)
			)
		&"crt_btn_clunk":
			dur = 0.09
			samples = _gen_samples(dur, func(t: float, _i: int) -> float:
				var c1 := exp(-t * 42.0) * sin(TAU * 195.0 * t)
				var c2: float = exp(-maxf(0.0, t - 0.036) * 48.0) * sin(TAU * 335.0 * (t - 0.036)) if t >= 0.036 else 0.0
				return c1 + 0.72 * c2
			)
		&"paper_rustle":
			dur = 0.22
			var lp_pr: float = 0.0
			samples = _gen_samples(dur, func(t: float, _i: int) -> float:
				lp_pr = lerpf(lp_pr, _rng.randf_range(-1.0, 1.0), 0.24)
				var env := sin(PI * t / 0.22) * (0.65 + 0.35 * sin(TAU * 14.0 * t))
				return env * lp_pr
			)
		&"lighter_flick":
			dur = 0.30
			var lp_lf: float = 0.0
			samples = _gen_samples(dur, func(t: float, _i: int) -> float:
				lp_lf = lerpf(lp_lf, _rng.randf_range(-1.0, 1.0), 0.38)
				var spark: float = exp(-t * 36.0) * (0.5 * sin(TAU * 1650.0 * t) + 0.5 * lp_lf) if t < 0.08 else 0.0
				var flame: float = sin(PI * clampf((t - 0.05) / 0.25, 0.0, 1.0)) * 0.55 * lp_lf
				return spark + flame
			)
		&"cup_gulp":
			dur = 0.55
			samples = _gen_samples(dur, func(t: float, _i: int) -> float:
				var g1: float = sin(PI * clampf((t - 0.04) / 0.17, 0.0, 1.0)) * sin(TAU * lerpf(165.0, 105.0, clampf((t - 0.04) / 0.17, 0.0, 1.0)) * t)
				var g2: float = sin(PI * clampf((t - 0.28) / 0.19, 0.0, 1.0)) * sin(TAU * lerpf(155.0, 96.0, clampf((t - 0.28) / 0.19, 0.0, 1.0)) * t)
				return g1 + 0.85 * g2
			)
		&"door_latch_heavy":
			dur = 0.48
			var lp_dl: float = 0.0
			samples = _gen_samples(dur, func(t: float, _i: int) -> float:
				lp_dl = lerpf(lp_dl, _rng.randf_range(-1.0, 1.0), 0.28)
				var thud := exp(-t * 18.0) * (0.7 * sin(TAU * 62.0 * t) + 0.3 * lp_dl)
				var bolt: float = exp(-maxf(0.0, t - 0.21) * 28.0) * (0.55 * sin(TAU * 280.0 * (t - 0.21)) + 0.45 * lp_dl) if t >= 0.21 else 0.0
				return thud + 0.8 * bolt
			)
		&"watch_beep":
			dur = 0.075
			samples = _gen_samples(dur, func(t: float, _i: int) -> float:
				return sin(PI * t / 0.075) * sin(TAU * 2400.0 * t)
			)
		&"wet_footstep":
			dur = 0.18
			var lp_wf: float = 0.0
			samples = _gen_samples(dur, func(t: float, _i: int) -> float:
				lp_wf = lerpf(lp_wf, _rng.randf_range(-1.0, 1.0), 0.30)
				var slap := exp(-t * 22.0) * (0.45 * sin(TAU * 76.0 * t) + 0.55 * lp_wf * (0.6 + 0.4 * sin(TAU * 420.0 * t)))
				return slap
			)
		&"wooden_moktak":
			dur = 0.24
			samples = _gen_samples(dur, func(t: float, _i: int) -> float:
				var env := exp(-t * 16.5)
				return env * (0.62 * sin(TAU * 392.0 * t) + 0.28 * sin(TAU * 588.0 * t) + 0.10 * sin(TAU * 820.0 * t))
			)
		&"blip_guard":
			dur = 0.07
			samples = _gen_samples(dur, func(t: float, _i: int) -> float:
				return sin(PI * t / 0.07) * (0.72 * sin(TAU * 132.0 * t) + 0.28 * sin(TAU * 264.0 * t))
			)
		&"blip_male":
			dur = 0.07
			samples = _gen_samples(dur, func(t: float, _i: int) -> float:
				return sin(PI * t / 0.07) * (0.68 * sin(TAU * 164.0 * t) + 0.32 * sin(TAU * 328.0 * t))
			)
		&"blip_female":
			dur = 0.07
			samples = _gen_samples(dur, func(t: float, _i: int) -> float:
				return sin(PI * t / 0.07) * (0.68 * sin(TAU * 220.0 * t) + 0.32 * sin(TAU * 440.0 * t))
			)
		&"blip_anomaly":
			dur = 0.08
			samples = _gen_samples(dur, func(t: float, _i: int) -> float:
				return sin(PI * t / 0.08) * (0.48 * sin(TAU * 78.0 * t) + 0.42 * sin(TAU * 83.5 * t) + 0.20 * sin(TAU * 195.0 * t))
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
