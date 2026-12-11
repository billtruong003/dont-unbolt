class_name TeaCigaretteController
extends Node

const TEA_MAX_CUPS: int = 2
const TEA_START_CUPS: int = 1
const TEA_HEAL_AMOUNT: float = 28.0
const TEA_HEAL_DURATION: float = 6.0
const COFFEE_HEAL_AMOUNT: float = 35.0
const CIG_START_COUNT: int = 3
const CIG_HEAL_AMOUNT: float = 45.0
const CIG_SMOKE_DURATION: float = 8.0

var tea_cups: int = TEA_START_CUPS
var cigs_left: int = CIG_START_COUNT
var has_bonus_coffee: bool = false
var smoke_timer: float = 0.0

var _tea_hot_remaining: float = 0.0
var _tea_hot_rate: float = TEA_HEAL_AMOUNT / TEA_HEAL_DURATION
var _heartbeat_timer: float = 0.0


func _process(delta: float) -> void:
	step(delta)


func reset_shift() -> void:
	tea_cups = TEA_START_CUPS
	cigs_left = CIG_START_COUNT
	has_bonus_coffee = false
	smoke_timer = 0.0
	_tea_hot_remaining = 0.0
	_heartbeat_timer = 0.0
	_emit_tea()
	_emit_cig()


func drink_tea() -> bool:
	if tea_cups <= 0:
		return false
	tea_cups -= 1
	_tea_hot_remaining = TEA_HEAL_DURATION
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
	var gs := get_node_or_null("/root/GameState")
	if gs != null:
		gs.modify_wakefulness(CIG_HEAL_AMOUNT, &"cigarette")
		gs.modify_fear(-32.0, &"cigarette")
	var audio := get_node_or_null("/root/AudioSynth")
	if audio != null:
		if audio.clips.has(&"lighter_flick"):
			audio.play_sfx(&"lighter_flick", -4.0)
		audio.play_sfx(&"cig_inhale")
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
			gs.modify_wakefulness(_tea_hot_rate * dt, &"tea")

	if smoke_timer > 0.0:
		smoke_timer = maxf(0.0, smoke_timer - delta)
	var sd := get_node_or_null("/root/ShaderDirector")
	if sd != null and gs != null:
		var vig := clampf((50.0 - gs.wakefulness) / 50.0, 0.0, 1.0)
		var blink := 0.55 * absf(sin(Time.get_ticks_msec() * 0.0025)) if gs.wakefulness < 25.0 else 0.0
		var smoke := clampf(smoke_timer / 1.5, 0.0, 1.0)
		sd.set_drowsy_fx(vig, blink, smoke)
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


func _emit_tea() -> void:
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.tea_changed.emit(tea_cups, TEA_MAX_CUPS)


func _emit_cig() -> void:
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.cigarette_changed.emit(cigs_left)
