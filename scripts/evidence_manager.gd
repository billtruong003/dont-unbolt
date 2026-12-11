class_name EvidenceManager
extends Node

var spawned_items: Array[Dictionary] = []
var _pickup_nodes: Array[Node3D] = []
var _world_root: Node = null
var _note: NoteOverlay = null
var _inspector_3d: EvidenceInspector3D = null
var _player: PlayerController = null
var _pulse_t: float = 0.0
var _glint_dots: Array[MeshInstance3D] = []


func bind_refs(world_root: Node, note: NoteOverlay, player: PlayerController) -> void:
	_world_root = world_root
	_note = note
	_player = player


func bind_inspector(insp: EvidenceInspector3D) -> void:
	_inspector_3d = insp


func spawn_for_shift(seed_val: int, count: int = 5) -> Array[Dictionary]:
	clear_spawned()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val ^ 0x5EED93
	var gs := get_node_or_null("/root/GameState")
	var owned: Array = gs.collected_evidence if (gs != null and "collected_evidence" in gs) else []

	var uncollected: Array[Dictionary] = []
	var collected: Array[Dictionary] = []
	for it in EvidenceCatalog.ITEMS:
		if owned.has(it["id"]):
			collected.append(it)
		else:
			uncollected.append(it)
	_shuffle_arr(uncollected, rng)
	_shuffle_arr(collected, rng)

	var pool: Array[Dictionary] = []
	pool.append_array(uncollected)
	pool.append_array(collected)

	var spots := EvidenceCatalog.SPAWN_SPOTS.duplicate()
	_shuffle_arr(spots, rng)

	var pick_n := mini(count, mini(pool.size(), spots.size()))
	for i in range(pick_n):
		var it: Dictionary = pool[i]
		var sp: Dictionary = spots[i]
		var entry := {"item": it, "spot": sp, "collected": false}
		spawned_items.append(entry)
		_spawn_3d_pickup(entry)
	return spawned_items


func clear_spawned() -> void:
	for n in _pickup_nodes:
		if is_instance_valid(n):
			n.queue_free()
	_pickup_nodes.clear()
	_glint_dots.clear()
	spawned_items.clear()


func _spawn_3d_pickup(entry: Dictionary) -> void:
	if _world_root == null:
		return
	var it: Dictionary = entry["item"]
	var sp: Dictionary = entry["spot"]
	var ev_id: StringName = it["id"] as StringName

	var root_n := Node3D.new()
	root_n.name = "EvidencePickup_%s" % String(ev_id)
	root_n.position = sp["pos"] as Vector3

	# Real 3D Evidence prop mesh (auto-loads EV_01..12.glb with fallback placeholder)
	var body := EvidenceCatalog.instantiate_evidence_mesh(ev_id, 0.24)
	body.rotation_degrees.y = float(hash(String(ev_id)) % 75) - 35.0
	root_n.add_child(body)
	var sd := get_node_or_null("/root/ShaderDirector")
	if sd != null:
		sd.apply_psx_to_tree(body)

	# Classic Resident Evil PS1 subtle warm-gold reflection glint!
	var glint := MeshInstance3D.new()
	glint.name = "GlintDot"
	var gmesh := SphereMesh.new()
	gmesh.radius = 0.032
	gmesh.height = 0.064
	var gmat := StandardMaterial3D.new()
	gmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gmat.albedo_color = Color(1.0, 0.90, 0.52, 0.92)
	gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gmesh.material = gmat
	glint.mesh = gmesh
	glint.position = Vector3(0.0, 0.14, 0.0)
	root_n.add_child(glint)
	_glint_dots.append(glint)

	var inter := Interactable.new()
	inter.name = "Interact"
	var loc := get_node_or_null("/root/Loc")
	var is_en := bool(loc.is_en()) if (loc != null and loc.has_method("is_en")) else false
	var title_s := str(it["title_en"] if is_en else it["title_vi"])
	inter.prompt_text = ("[E] Inspect Evidence: %s" if is_en else "[E] Nhặt Vật Chứng: %s") % title_s
	var col := CollisionShape3D.new()
	var shp := BoxShape3D.new()
	shp.size = Vector3(0.55, 0.45, 0.55)
	col.shape = shp
	inter.add_child(col)
	root_n.add_child(inter)

	inter.interacted.connect(func(_a: Node) -> void:
		_collect_entry(entry, root_n)
	)
	_world_root.add_child(root_n)
	_pickup_nodes.append(root_n)


func collect_by_id(ev_id: StringName) -> bool:
	for idx in range(spawned_items.size()):
		var entry: Dictionary = spawned_items[idx]
		if (entry["item"] as Dictionary)["id"] == ev_id and not bool(entry["collected"]):
			var node_ref: Node3D = _pickup_nodes[idx] if idx < _pickup_nodes.size() else null
			_collect_entry(entry, node_ref)
			return true
	return false


func _collect_entry(entry: Dictionary, pickup_node: Node3D) -> void:
	if bool(entry["collected"]):
		return
	entry["collected"] = true
	var it: Dictionary = entry["item"]
	var ev_id: StringName = it["id"] as StringName
	var gs := get_node_or_null("/root/GameState")
	if gs != null and gs.has_method("collect_evidence"):
		gs.collect_evidence(ev_id)
	if pickup_node != null and is_instance_valid(pickup_node):
		pickup_node.visible = false
		var inter := pickup_node.get_node_or_null("Interact") as Interactable
		if inter != null:
			inter.enabled = false
	if _inspector_3d != null and DisplayServer.get_name() != "headless":
		_inspector_3d.open_evidence(ev_id, [ev_id])
	elif _note != null and _note.has_method("open_evidence_item"):
		_note.open_evidence_item(it)


func _process(delta: float) -> void:
	_pulse_t += delta
	var fl_boost := 1.45 if (_player != null and _player.flashlight_on) else 0.72
	var s := (0.65 + 0.35 * sin(_pulse_t * 4.2)) * fl_boost
	for g in _glint_dots:
		if is_instance_valid(g) and g.get_parent() != null and (g.get_parent() as Node3D).visible:
			g.scale = Vector3(s, s, s)


func _shuffle_arr(arr: Array, rng: RandomNumberGenerator) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: Variant = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp
