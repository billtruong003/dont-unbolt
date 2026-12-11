class_name VerifyPhone
extends Node

const GameStateScript = preload("res://autoload/GameState.gd")
const CONNECT_SEC: float = 1.35

var _door: DoorController = null
var _call_timer: float = 0.0
var _called_case: Dictionary = {}
var _call_seed: int = 0


func bind_door(door: DoorController) -> void:
	_door = door


func call_current_apartment() -> bool:
	var gs := get_node_or_null("/root/GameState") as GameStateScript
	if gs == null or not gs.shift_active or _door == null:
		return false
	if _call_timer > 0.0:
		return true
	if not gs.permits_phone_verification():
		_speak(&"VERIFY_PHONE_LOCKED")
	elif _door.active_case.is_empty():
		_speak(&"VERIFY_PHONE_NO_VISITOR")
	elif bool(_door.active_case.get("phone_checked", false)):
		_speak(&"VERIFY_PHONE_ALREADY")
	elif not gs.spend_verification_call():
		_speak(&"VERIFY_PHONE_EMPTY")
	else:
		_call_seed = gs.seed_val
		_called_case = _door.active_case
		_call_timer = CONNECT_SEC
		var audio := get_node_or_null("/root/AudioSynth")
		if audio != null:
			audio.play_sfx(&"phone_ring", -5.0)
	return true


func _process(delta: float) -> void:
	if _call_timer <= 0.0:
		return
	_call_timer = maxf(0.0, _call_timer - delta)
	if _call_timer > 0.0:
		return
	var gs := get_node_or_null("/root/GameState") as GameStateScript
	var same_shift: bool = gs != null and gs.shift_active and _call_seed == gs.seed_val
	if same_shift and _door != null and is_same(_door.active_case, _called_case):
		_called_case["phone_checked"] = true
		var found_home: bool = not bool(_called_case.get("is_real", false))
		_speak(&"VERIFY_PHONE_HOME" if found_home else &"VERIFY_PHONE_OUT")
	_called_case = {}


func _speak(key: StringName) -> void:
	var loc := get_node_or_null("/root/Loc")
	var eb := get_node_or_null("/root/EventBus")
	if eb != null and loc != null:
		var priority: int = VisualVoiceBox.P0_CRITICAL if key in [&"VERIFY_PHONE_HOME", &"VERIFY_PHONE_OUT"] else VisualVoiceBox.P1_STORY
		eb.voice_requested.emit(loc.t(&"VERIFY_PHONE"), loc.t(key), priority, &"blip_male", 4.0)
