class_name Interactable
extends Area3D

signal interacted(actor: Node)
signal interact_started(actor: Node)
signal interact_progressed(ratio: float)
signal interact_canceled()

@export var prompt_text: String = "[E] Tương tác"
@export var hold_duration: float = 0.0
@export var enabled: bool = true
@export var decay_on_cancel: bool = false
@export var decay_rate: float = 0.30
@export var highlight_target: NodePath = NodePath("")

const SIBLING_VISUAL_MAP := {
	"NoteInteract": "NotePaper",
	"TeaInteract": "CoffeeMug",
	"ThermosInteract": "Kettle",
	"CigInteract": "CigPack",
	"PhoneInteract": "RotaryPhone",
	"FlashlightInteract": "FlashlightProp",
	"LogbookInteract": "LogbookProp",
	"FanInteract": "DeskFan",
	"AlarmInteract": "AlarmPanel",
	"LampInteract": "DeskLamp",
	"ChairInteract": "OfficeChair",
	"CoffeeInteract": "BonusCoffeeCup",
	"ElevatorInteract": "Elevator",
	"MailboxesInteract": "Mailboxes",
}

const EXCLUDED_MESH_NAMES := ["ScreenQuad", "MirrorSurface", "GlintDot", "SwitchLocatorLed", "BloodStain", "WatchScreenQuad"]
static var _shared_outline_mat: ShaderMaterial = null

var banked_ratio: float = 0.0
var is_hovered: bool = false
var _being_held: bool = false
var _precheck: Callable = Callable()
var _visual_meshes: Array[MeshInstance3D] = []
var _meshes_resolved: bool = false


func _ready() -> void:
	collision_layer = 4
	collision_mask = 0
	monitoring = false
	monitorable = true


func _process(delta: float) -> void:
	if not _being_held and decay_on_cancel and banked_ratio > 0.0:
		banked_ratio = maxf(0.0, banked_ratio - decay_rate * delta)
		interact_progressed.emit(banked_ratio)


func set_hold_precheck(fn: Callable) -> void:
	_precheck = fn


func can_interact(_ctx: Dictionary = {}) -> bool:
	return enabled


func set_hovered(hovered: bool) -> void:
	if is_hovered == hovered:
		return
	is_hovered = hovered
	if not _meshes_resolved:
		_visual_meshes = _resolve_visual_meshes()
		for mi in _visual_meshes:
			SmoothOutlineBaker.ensure_smooth_normals(mi)
		_meshes_resolved = true
	var mat := _get_outline_material() if hovered else null
	for mi in _visual_meshes:
		if is_instance_valid(mi):
			mi.material_overlay = mat


static func _get_outline_material() -> ShaderMaterial:
	if _shared_outline_mat == null:
		var sh := load("res://shaders/hover_outline.gdshader") as Shader
		if sh != null:
			var sm := ShaderMaterial.new()
			sm.shader = sh
			_shared_outline_mat = sm
	return _shared_outline_mat


func _resolve_visual_meshes() -> Array[MeshInstance3D]:
	var root_target: Node = null
	if not highlight_target.is_empty():
		root_target = get_node_or_null(highlight_target)
	var parent_n := get_parent()
	if root_target == null and parent_n != null:
		if SIBLING_VISUAL_MAP.has(name):
			root_target = parent_n.get_node_or_null(String(SIBLING_VISUAL_MAP[name]))
		elif not (parent_n.name in ["SecurityDesk", "SafeRoom", "LobbyLeft", "GarageDP1", "StairwellDP2", "SubViewport"]):
			root_target = parent_n
	var out: Array[MeshInstance3D] = []
	if root_target == null:
		return out
	var stk: Array[Node] = [root_target]
	while not stk.is_empty():
		var cur: Node = stk.pop_back()
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			if not (mi.name in EXCLUDED_MESH_NAMES) and mi.mesh != null:
				out.append(mi)
		for ch in cur.get_children():
			stk.append(ch)
	return out


func on_interact_start(actor: Node) -> void:
	if _precheck.is_valid() and not bool(_precheck.call(actor)):
		_being_held = false
		return
	_being_held = hold_duration > 0.0
	interact_started.emit(actor)
	if hold_duration <= 0.0:
		on_interact_complete(actor)


func on_interact_progress(t: float) -> void:
	if not _being_held and _precheck.is_valid():
		return
	banked_ratio = clampf(t, 0.0, 1.0)
	interact_progressed.emit(banked_ratio)


func on_interact_complete(actor: Node) -> void:
	if hold_duration > 0.0 and not _being_held and _precheck.is_valid():
		return
	_being_held = false
	banked_ratio = 0.0
	interacted.emit(actor)


func on_interact_cancel() -> void:
	_being_held = false
	if not decay_on_cancel:
		banked_ratio = 0.0
	interact_canceled.emit()
