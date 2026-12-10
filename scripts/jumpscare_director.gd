class_name JumpscareDirector
extends Node3D

const ENTITY_MODELS := {
	&"mimic": "res://assets/models/characters/zombie.glb",
	&"sleeper": "res://assets/models/characters/cultist.glb",
	&"shrine_keeper": "res://assets/models/characters/SM_JV_Character_Yokai_Onryo_A.glb",
	&"drowned": "res://assets/models/characters/hooded_figure.glb",
	&"glitch": "res://assets/models/characters/mannequin.glb",
}

var _player: PlayerController = null
var _social: SocialDeduction = null
var _dm: DefenseManager = null
var _busy: bool = false
var _mesh_instance: Node3D = null


func bind_refs(player: PlayerController, social: SocialDeduction, dm: DefenseManager) -> void:
	_player = player
	_social = social
	_dm = dm


func _ready() -> void:
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.jumpscare_requested.connect(trigger_jumpscare)


func trigger_jumpscare(entity_id: StringName, fatal: bool) -> void:
	if _busy:
		return
	_busy = true
	var prev_mode := _player.mode if _player != null else &"SEATED"
	if _player != null:
		_player.set_mode(&"JUMPSCARE")
		if _player.camera_rig != null:
			_player.camera_rig.add_trauma(0.95)

	_spawn_entity(entity_id)
	var sd := get_node_or_null("/root/ShaderDirector")
	if sd != null:
		var blood_amt := 0.88 if (entity_id == &"mimic" or entity_id == &"drowned") else 0.35
		sd.set_blood_fx(blood_amt, 0.9)

	await get_tree().create_timer(1.0).timeout
	_clear_entity()
	if sd != null:
		sd.set_blood_fx(0.0, 0.0)

	_busy = false
	if fatal:
		var gs := get_node_or_null("/root/GameState")
		if gs != null:
			gs.end_shift(&"caught", {"entity": entity_id})
	else:
		_handle_nonfatal(entity_id, prev_mode)


func _handle_nonfatal(entity_id: StringName, prev_mode: StringName) -> void:
	if entity_id == &"sleeper" and _social != null:
		_social.add_sleeper_curse()
		if _dm != null:
			_dm.trip_dp(&"dp1" if randf() < 0.5 else &"dp2")
		var eb := get_node_or_null("/root/EventBus")
		if eb != null:
			eb.sleeper_reality_shifted.emit("No da vao trong roi. Luot go cua tiep theo CHAC CHAN LA GIA.")
	if _player != null:
		if entity_id == &"drowned":
			_player.global_position = Vector3(0.0, 0.0, 0.25)
			_player.set_mode(&"SEATED")
		else:
			_player.set_mode(&"SEATED" if prev_mode == &"JUMPSCARE" else prev_mode)


func _spawn_entity(entity_id: StringName) -> void:
	_clear_entity()
	var path: String = str(ENTITY_MODELS.get(entity_id, ENTITY_MODELS[&"mimic"]))
	var packed := load(path) as PackedScene
	if packed == null or _player == null or _player.camera_rig == null:
		return
	_mesh_instance = packed.instantiate() as Node3D
	_player.camera_rig.camera.add_child(_mesh_instance)
	_mesh_instance.position = Vector3(0.0, -1.35, -0.95)
	_mesh_instance.rotation_degrees = Vector3(0.0, 180.0, 0.0)


func _clear_entity() -> void:
	if _mesh_instance != null and is_instance_valid(_mesh_instance):
		_mesh_instance.queue_free()
		_mesh_instance = null
