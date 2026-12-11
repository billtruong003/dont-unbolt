class_name EvidenceShelf3D
extends Node3D

const SHELF_GLB_PATH := "res://assets/models_v4/props/saferoom/H16_EvidenceShelf_VN.glb"
const SHELF_TIERS_Y: Array[float] = [1.16, 0.80, 0.42]
const SLOT_X: Array[float] = [-0.27, -0.09, 0.09, 0.27]

var shelf_model: Node3D = null
var interactable: Interactable = null
var placed_count: int = 0

var _items_root: Node3D = null
var _inspector: EvidenceInspector3D = null


func bind_inspector(insp: EvidenceInspector3D) -> void:
	_inspector = insp


func _ready() -> void:
	name = "EvidenceShelf"
	_mount_shelf_glb()
	_items_root = Node3D.new()
	_items_root.name = "CollectedItemsRoot"
	add_child(_items_root)
	_build_interactable()

	var eb := get_node_or_null("/root/EventBus")
	if eb != null and eb.has_signal("evidence_collected"):
		eb.evidence_collected.connect(func(_id: StringName, _tot: int, _run: int) -> void:
			refresh_collected_items()
		)
	refresh_collected_items()


func _mount_shelf_glb() -> void:
	var ps := load(SHELF_GLB_PATH) as PackedScene
	if ps != null:
		shelf_model = ps.instantiate() as Node3D
		shelf_model.name = "H16_EvidenceShelf_VN"
		add_child(shelf_model)
		var sd := get_node_or_null("/root/ShaderDirector")
		if sd != null:
			sd.apply_psx_to_tree(shelf_model)
	else:
		shelf_model = Node3D.new()
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.80, 1.35, 0.34)
		mi.mesh = bm
		mi.position = Vector3(0.0, 0.675, 0.0)
		shelf_model.add_child(mi)
		add_child(shelf_model)


func _build_interactable() -> void:
	interactable = Interactable.new()
	interactable.name = "ShelfInteract"
	interactable.prompt_text = "[E] Xem Kệ Vật Chứng"
	if shelf_model != null:
		interactable.highlight_target = NodePath("../" + String(shelf_model.name))
	var col := CollisionShape3D.new()
	var shp := BoxShape3D.new()
	shp.size = Vector3(0.86, 1.40, 0.44)
	col.shape = shp
	col.position = Vector3(0.0, 0.70, 0.02)
	interactable.add_child(col)
	add_child(interactable)
	interactable.interacted.connect(_on_interacted)


func refresh_collected_items() -> void:
	if _items_root == null:
		return
	for c in _items_root.get_children():
		c.queue_free()
	placed_count = 0
	var gs := get_node_or_null("/root/GameState")
	var owned: Array = gs.collected_evidence if (gs != null and "collected_evidence" in gs) else []

	for idx in range(mini(owned.size(), 12)):
		var ev_id: StringName = owned[idx] as StringName
		var tier: int = idx / 4
		var col_i: int = idx % 4
		var prop := EvidenceCatalog.instantiate_evidence_mesh(ev_id, 0.145)
		prop.position = Vector3(SLOT_X[col_i], SHELF_TIERS_Y[tier], 0.03)
		prop.rotation_degrees.y = float((idx * 23) % 40) - 20.0
		_items_root.add_child(prop)
		placed_count += 1

	if interactable != null:
		var loc := get_node_or_null("/root/Loc")
		var is_en: bool = loc != null and loc.has_method("is_en") and bool(loc.is_en())
		interactable.prompt_text = ("[E] Inspect Evidence Shelf (%d/12)" if is_en else "[E] Soi Kệ Vật Chứng (%d/12)") % placed_count


func _on_interacted(_actor: Node) -> void:
	var gs := get_node_or_null("/root/GameState")
	var owned: Array[StringName] = []
	if gs != null and "collected_evidence" in gs:
		for item in gs.collected_evidence:
			owned.append(item as StringName)
	if owned.is_empty():
		var eb := get_node_or_null("/root/EventBus")
		var loc := get_node_or_null("/root/Loc")
		if eb != null:
			var msg: String = str(loc.tr_pair(
				"Kệ gỗ còn trống trơn... Ra hành lang, sảnh chờ hoặc nhà xe tìm các vật chứng lấp lánh mang về đây soi kỹ.",
				"The wooden shelf is still empty... Search the hallway, lobby, and garage for glinting evidence to inspect here."
			)) if loc != null else "Kệ gỗ còn trống trơn..."
			eb.voice_requested.emit("Bảo Vệ", msg, VisualVoiceBox.P2_THOUGHT, &"blip_guard", 4.2)
		return
	if _inspector != null:
		_inspector.open_evidence(owned[0], owned)
