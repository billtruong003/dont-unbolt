class_name StatusLedPanel
extends Node3D

enum State { READY, WARNING, FAILED }

const ROWS: Array[StringName] = [&"STATUS_BREAKER", &"STATUS_INCENSE", &"STATUS_DOOR"]
const COLORS: Array[Color] = [Color(0.28, 0.92, 0.52), Color(1.0, 0.63, 0.18), Color(1.0, 0.22, 0.12)]

var _lights: Array[StandardMaterial3D] = []
var _labels: Array[Label3D] = []
var _states: Array[int] = [State.READY, State.READY, State.READY]
var _defense: DefenseManager = null
var _door: DoorController = null


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		_bind_events()
		return
	var plate := BoxMesh.new()
	plate.size = Vector3(0.48, 0.285, 0.045)
	var finish := StandardMaterial3D.new()
	finish.albedo_color = Color(0.11, 0.13, 0.13)
	finish.roughness = 0.86
	_make_mesh(plate, finish, Vector3.ZERO)
	var lens := SphereMesh.new()
	lens.radius = 0.023
	lens.height = 0.046
	lens.radial_segments = 10
	lens.rings = 5
	for row: int in range(ROWS.size()):
		var y: float = 0.092 - row * 0.092
		var lamp := StandardMaterial3D.new()
		lamp.emission_enabled = true
		lamp.emission_energy_multiplier = 1.45
		_make_mesh(lens, lamp, Vector3(-0.185, y, 0.028))
		_lights.append(lamp)
		var label := Label3D.new()
		label.position = Vector3(-0.139, y, 0.032)
		label.pixel_size = 0.00135
		label.font_size = 27
		label.outline_size = 0
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		label.modulate = Color(0.92, 0.87, 0.72)
		add_child(label)
		_labels.append(label)
	_bind_events()
	_refresh_labels()
	refresh()


func _bind_events() -> void:
	var bus := get_node_or_null("/root/EventBus")
	if bus != null:
		bus.locale_changed.connect(func(_lang: StringName) -> void: _refresh_labels())
		bus.dp_state_changed.connect(func(_id: StringName, _on: bool, _life: float) -> void: refresh())
		bus.dp2_prewarning.connect(func(_sec: float) -> void: refresh())
		bus.door_knock_started.connect(func(_data: Dictionary) -> void: refresh())
		bus.door_choices_changed.connect(func(_vis: bool, _yes: String, _no: String) -> void: refresh())


func bind_systems(defense: DefenseManager, door: DoorController) -> void:
	_defense = defense
	_door = door
	if _door != null:
		_door.door_opened_changed.connect(func(_open: bool) -> void: refresh())
	refresh()


func refresh() -> void:
	if _defense != null:
		_set_state(0, State.READY if _defense.dp1_on else State.FAILED)
		var incense: int = State.WARNING if _defense.dp2_prewarn_emitted else State.READY
		_set_state(1, incense if _defense.dp2_on else State.FAILED)
	if _door != null:
		var door: int = State.READY if _door.active_case.is_empty() else State.WARNING
		_set_state(2, State.FAILED if _door.is_open else door)
	for row: int in range(_lights.size()):
		var color: Color = COLORS[_states[row]]
		_lights[row].albedo_color = color
		_lights[row].emission = color


func get_state(row: int) -> int:
	return _states[row]


func get_label(row: int) -> String:
	var loc := get_node_or_null("/root/Loc")
	return str(loc.t(ROWS[row])) if loc != null else ""


func _set_state(row: int, state: int) -> void:
	_states[row] = state


func _refresh_labels() -> void:
	for row: int in range(_labels.size()):
		_labels[row].text = get_label(row)


func _make_mesh(mesh: PrimitiveMesh, finish: Material, offset: Vector3) -> void:
	var geometry := mesh.duplicate() as PrimitiveMesh
	geometry.material = finish
	var part := MeshInstance3D.new()
	part.mesh = geometry
	part.position = offset
	add_child(part)
