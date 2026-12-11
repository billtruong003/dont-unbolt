class_name TeaCigaretteController
extends Node

const TEA_MAX_CUPS: int = 2
const TEA_START_CUPS: int = 1
const TEA_HEAL_AMOUNT: float = 28.0
const TEA_HEAL_DURATION: float = 6.0
const TEA_FEAR_RELIEF: float = 8.0
const COFFEE_HEAL_AMOUNT: float = 35.0
const CIG_START_COUNT: int = 3
const CIG_HEAL_AMOUNT: float = 45.0
const CIG_FEAR_RELIEF: float = 18.0
const CIG_SMOKE_DURATION: float = 8.0
const COUGH_DELAY: float = 0.85

var tea_cups: int = TEA_START_CUPS
var cigs_left: int = CIG_START_COUNT
var has_bonus_coffee: bool = false
var smoke_timer: float = 0.0

var _tea_hot_remaining: float = 0.0
var _heartbeat_timer: float = 0.0
var _cough_timer: float = 0.0
var _cough: AudioStreamWAV = null
var _voice_pitch: AudioEffectPitchShift = null


func _process(delta: float) -> void:
	step(delta)


func reset_shift() -> void:
	tea_cups = TEA_START_CUPS
	cigs_left = CIG_START_COUNT
	has_bonus_coffee = false
	smoke_timer = 0.0
	_tea_hot_remaining = 0.0
	_heartbeat_timer = 0.0
	_cough_timer = 0.0
	_update_voice_pitch(0.0)
	_emit_tea()
	_emit_cig()


func drink_tea() -> bool:
	if tea_cups <= 0:
		return false
	tea_cups -= 1
	_tea_hot_remaining += TEA_HEAL_DURATION
	var gs := get_node_or_null("/root/GameState")
	if gs != null:
		gs.modify_fear(-TEA_FEAR_RELIEF, &"tea")
	var audio := get_node_or_null("/root/AudioSynth")
	if audio != null:
		audio.play_sfx(&"cup_gulp" if audio.clips.has(&"cup_gulp") else &"water_pour", -4.0)
	_emit_tea()
	return true


func grant_bonus_coffee() -> void:
	has_bonus_coffee = true


func drink_bonus_coffee() -> bool:
	if not has_bonus_coffee:
		return false
	has_bonus_coffee = false
	var gs := get_node_or_null("/root/GameState")
	if gs != null:
		gs.modify_wakefulness(COFFEE_HEAL_AMOUNT, &"iced_coffee")
		gs.modify_complain(-15.0)
		gs.modify_fear(-20.0, &"iced_coffee")
	var audio := get_node_or_null("/root/AudioSynth")
	if audio != null:
		audio.play_sfx(&"cup_gulp" if audio.clips.has(&"cup_gulp") else &"water_pour", -3.0)
	return true


func refill_from_hold(held_sec: float) -> int:
	if held_sec >= 4.0:
		tea_cups = TEA_MAX_CUPS
	elif held_sec >= 2.0:
		tea_cups = maxi(tea_cups, 1)
	_emit_tea()
	return tea_cups


func spill_half_tea() -> int:
	tea_cups = maxi(0, tea_cups - 1)
	_emit_tea()
	return tea_cups


func lose_tea() -> void:
	spill_half_tea()


func smoke_cigarette() -> bool:
	if cigs_left <= 0:
		return false
	cigs_left -= 1
	smoke_timer = CIG_SMOKE_DURATION
	_cough_timer = COUGH_DELAY
	var gs := get_node_or_null("/root/GameState")
	if gs != null:
		gs.modify_wakefulness(CIG_HEAL_AMOUNT, &"cigarette")
		gs.modify_fear(-CIG_FEAR_RELIEF, &"cigarette")
	_emit_cig()
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.smoke_started.emit(CIG_SMOKE_DURATION)
	return true


func step(delta: float) -> void:
	if delta <= 0.0:
		return
	var gs := get_node_or_null("/root/GameState")
	if _tea_hot_remaining > 0.0:
		var dt := minf(delta, _tea_hot_remaining)
		_tea_hot_remaining -= dt
		if gs != null:
			gs.modify_wakefulness(TEA_HEAL_AMOUNT * dt / TEA_HEAL_DURATION, &"tea")

	if smoke_timer > 0.0:
		smoke_timer = maxf(0.0, smoke_timer - delta)
	if _cough_timer > 0.0:
		_cough_timer = maxf(0.0, _cough_timer - delta)
		if _cough_timer == 0.0:
			_play_cough()
	_update_voice_pitch(float(gs.get_panic_intensity()) if gs != null else 0.0)
	var sd := get_node_or_null("/root/ShaderDirector")
	if sd != null and gs != null:
		var vig := clampf((50.0 - gs.wakefulness) / 50.0, 0.0, 1.0)
		var blink := 0.55 * absf(sin(Time.get_ticks_msec() * 0.0025)) if gs.wakefulness < 25.0 else 0.0
		sd.set_drowsy_fx(vig, blink, get_smoke_density())
		sd.set_madness_fx(gs.get_madness_haze())
		if gs.wakefulness < 25.0 and gs.shift_active:
			_heartbeat_timer -= delta
			if _heartbeat_timer <= 0.0:
				_heartbeat_timer = 1.45
				var audio := get_node_or_null("/root/AudioSynth")
				if audio != null:
					audio.play_sfx(&"heartbeat")
		else:
			_heartbeat_timer = 0.0


func get_smoke_density() -> float:
	return clampf(smoke_timer / 1.5, 0.0, 1.0)


func _update_voice_pitch(panic: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var bus: int = AudioServer.get_bus_index(&"VoiceRadio")
	if bus < 0:
		return
	if panic > 0.0:
		if _voice_pitch == null:
			_voice_pitch = AudioEffectPitchShift.new()
			AudioServer.add_bus_effect(bus, _voice_pitch)
		_voice_pitch.pitch_scale = lerpf(1.0, 0.66, panic)
	elif _voice_pitch != null:
		for index: int in range(AudioServer.get_bus_effect_count(bus)):
			if AudioServer.get_bus_effect(bus, index) == _voice_pitch:
				AudioServer.remove_bus_effect(bus, index)
				break
		_voice_pitch = null


func _exit_tree() -> void:
	_update_voice_pitch(0.0)


func _play_cough() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if _cough == null:
		const SAMPLE_RATE: int = 16000
		var samples := PackedByteArray()
		samples.resize(SAMPLE_RATE)
		var noise := RandomNumberGenerator.new()
		noise.seed = 13004
		var breath: float = 0.0
		for frame: int in range(SAMPLE_RATE >> 1):
			var t: float = float(frame) / SAMPLE_RATE
			var burst: float = exp(-pow((t - 0.055) / 0.038, 2.0)) + 0.7 * exp(-pow((t - 0.235) / 0.058, 2.0))
			breath = lerpf(breath, noise.randf_range(-1.0, 1.0), 0.25)
			var voiced: float = sin(TAU * (127.0 - t * 90.0) * t) * 0.27
			samples.encode_s16(frame * 2, int((breath + voiced) * burst * minf(1.0, t * 250.0) * 24000.0))
		_cough = AudioStreamWAV.new()
		_cough.format = AudioStreamWAV.FORMAT_16_BITS
		_cough.mix_rate = SAMPLE_RATE
		_cough.data = samples
	var player := AudioStreamPlayer.new()
	player.stream = _cough
	player.bus = &"SFX"
	player.volume_db = -9.0
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


func _emit_tea() -> void:
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.tea_changed.emit(tea_cups, TEA_MAX_CUPS)


func _emit_cig() -> void:
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.cigarette_changed.emit(cigs_left)
