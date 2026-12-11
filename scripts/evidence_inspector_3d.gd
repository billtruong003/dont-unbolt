class_name EvidenceInspector3D
extends Control

signal inspector_closed()

var is_open: bool = false
var current_ev_id: StringName = &""
var browse_list: Array[StringName] = []
var browse_index: int = 0
var rot_yaw: float = 0.35
var rot_pitch: float = -0.22
var cam_dist: float = 0.52

var _player: PlayerController = null
var _prev_mode: StringName = &"WALKING"
var _dragging: bool = false
var _viewport: SubViewport = null
var _vp_container: SubViewportContainer = null
var _studio_cam: Camera3D = null
var _pivot: Node3D = null
var _title_lbl: Label = null
var _story_lbl: Label = null
var _hint_lbl: Label = null
var _prev_btn: Button = null
var _next_btn: Button = null


func bind_player(p: PlayerController) -> void:
	_player = p


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()


func _build_ui() -> void:
	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.02, 0.02, 0.025, 0.80)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)

	# Upper 60%: 3D SubViewport studio for 360-degree rotating prop (centered lower above caption!)
	_vp_container = SubViewportContainer.new()
	_vp_container.anchor_left = 0.08
	_vp_container.anchor_right = 0.92
	_vp_container.anchor_top = 0.09
	_vp_container.anchor_bottom = 0.69
	_vp_container.stretch = true
	_vp_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_vp_container)

	_viewport = SubViewport.new()
	_viewport.name = "EvidenceStudioVP"
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	_viewport.size = Vector2i(760, 440)
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp_container.add_child(_viewport)

	var studio_root := Node3D.new()
	studio_root.name = "StudioRoot"
	_viewport.add_child(studio_root)

	var env := WorldEnvironment.new()
	var env_res := Environment.new()
	env_res.background_mode = Environment.BG_COLOR
	env_res.background_color = Color(0.0, 0.0, 0.0, 0.0)
	env_res.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env_res.ambient_light_color = Color(0.55, 0.56, 0.58)
	env_res.ambient_light_energy = 0.72
	env.environment = env_res
	studio_root.add_child(env)

	var key_light := DirectionalLight3D.new()
	key_light.rotation_degrees = Vector3(-32.0, 38.0, 0.0)
	key_light.light_color = Color(1.0, 0.93, 0.82)
	key_light.light_energy = 1.65
	studio_root.add_child(key_light)

	var rim_light := OmniLight3D.new()
	rim_light.position = Vector3(-0.55, 0.35, -0.45)
	rim_light.light_color = Color(0.56, 0.82, 0.76)
	rim_light.light_energy = 1.15
	rim_light.omni_range = 3.0
	studio_root.add_child(rim_light)

	_pivot = Node3D.new()
	_pivot.name = "InspectPivot"
	studio_root.add_child(_pivot)

	_studio_cam = Camera3D.new()
	_studio_cam.fov = 40.0
	_studio_cam.look_at_from_position(Vector3(0.0, 0.02, 0.62), Vector3(0.0, 0.02, 0.0), Vector3.UP)
	studio_root.add_child(_studio_cam)

	# Bottom 30%: Retro VHS ink-smudge caption box
	var caption_panel := PanelContainer.new()
	caption_panel.anchor_left = 0.12
	caption_panel.anchor_right = 0.88
	caption_panel.anchor_top = 0.67
	caption_panel.anchor_bottom = 0.95
	caption_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.05, 0.055, 0.94)
	sb.border_color = Color(0.84, 0.78, 0.62, 0.85)
	sb.set_border_width_all(2)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	caption_panel.add_theme_stylebox_override("panel", sb)
	add_child(caption_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	caption_panel.add_child(vbox)

	var header_row := HBoxContainer.new()
	vbox.add_child(header_row)

	_prev_btn = Button.new()
	_prev_btn.text = " < [A] "
	_prev_btn.pressed.connect(func() -> void: step_browse(-1))
	header_row.add_child(_prev_btn)

	_title_lbl = Label.new()
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	SketchUi.style_retro_label(_title_lbl, 18, Color(0.98, 0.90, 0.62, 1.0), 4)
	header_row.add_child(_title_lbl)

	_next_btn = Button.new()
	_next_btn.text = " [D] > "
	_next_btn.pressed.connect(func() -> void: step_browse(1))
	header_row.add_child(_next_btn)

	_story_lbl = Label.new()
	_story_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_story_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	SketchUi.style_retro_label(_story_lbl, 15, Color(0.92, 0.90, 0.84, 0.96), 2)
	vbox.add_child(_story_lbl)

	_hint_lbl = Label.new()
	_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	SketchUi.style_retro_label(_hint_lbl, 12, Color(0.72, 0.84, 0.76, 0.85), 2)
	vbox.add_child(_hint_lbl)


func open_evidence(ev_id: StringName, list_ids: Array[StringName] = []) -> void:
	browse_list = list_ids.duplicate() if not list_ids.is_empty() else [ev_id]
	browse_index = maxi(0, browse_list.find(ev_id))
	if not is_open:
		if _player != null:
			_prev_mode = _player.mode if _player.mode != &"INSPECT" else &"WALKING"
			_player.set_mode(&"INSPECT")
		is_open = true
		visible = true
		if DisplayServer.get_name() != "headless":
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		var gs := get_node_or_null("/root/GameState")
		if gs != null and gs.has_method("set_document_inspect_dilation"):
			gs.set_document_inspect_dilation(true, &"evidence")
		var eb := get_node_or_null("/root/EventBus")
		if eb != null:
			eb.document_inspect_changed.emit(true, &"evidence")
	_load_current_item()


func close_inspector() -> void:
	if not is_open:
		return
	is_open = false
	_dragging = false
	visible = false
	var gs := get_node_or_null("/root/GameState")
	if gs != null and gs.has_method("set_document_inspect_dilation"):
		gs.set_document_inspect_dilation(false, &"evidence")
	if _player != null:
		_player.set_mode(_prev_mode)
	var eb := get_node_or_null("/root/EventBus")
	if eb != null:
		eb.document_inspect_changed.emit(false, &"evidence")
	inspector_closed.emit()


func step_browse(dir: int) -> void:
	if browse_list.size() <= 1:
		return
	browse_index = posmod(browse_index + dir, browse_list.size())
	_load_current_item()


func rotate_by(dx: float, dy: float) -> void:
	rot_yaw += dx * 0.012
	rot_pitch = clampf(rot_pitch + dy * 0.012, -1.25, 1.25)
	_apply_pivot_transform()


func zoom_by(delta_dist: float) -> void:
	cam_dist = clampf(cam_dist + delta_dist, 0.30, 0.95)
	if _studio_cam != null:
		_studio_cam.position = Vector3(0.0, 0.02, cam_dist)


func _load_current_item() -> void:
	if browse_list.is_empty():
		return
	current_ev_id = browse_list[browse_index]
	var it := EvidenceCatalog.get_item(current_ev_id)
	for c in _pivot.get_children():
		c.queue_free()
	var prop := EvidenceCatalog.instantiate_evidence_mesh(current_ev_id, 0.24)
	# Compute exact transformed AABB so tall/flat items sit dead-center in viewport!
	var min_y: float = 999.0
	var max_y: float = -999.0
	var stk_b: Array[Array] = [[prop, Transform3D.IDENTITY]]
	while not stk_b.is_empty():
		var pair: Array = stk_b.pop_back()
		var nd: Node = pair[0] as Node
		var xf: Transform3D = pair[1] as Transform3D
		if nd is Node3D and nd != prop:
			xf = xf * (nd as Node3D).transform
		if nd is MeshInstance3D and (nd as MeshInstance3D).mesh != null:
			var ab := xf * (nd as MeshInstance3D).mesh.get_aabb()
			min_y = minf(min_y, ab.position.y)
			max_y = maxf(max_y, ab.end.y)
		for ch in nd.get_children():
			stk_b.append([ch, xf])
	var mid_y: float = ((min_y + max_y) * 0.5) if max_y > min_y else 0.08
	prop.position = Vector3(0.0, -mid_y - 0.01, 0.0)
	_pivot.add_child(prop)

	rot_yaw = 0.42
	rot_pitch = -0.20
	cam_dist = 0.62
	_apply_pivot_transform()
	zoom_by(0.0)

	var loc := get_node_or_null("/root/Loc")
	var is_en: bool = loc != null and loc.has_method("is_en") and bool(loc.is_en())
	var gs := get_node_or_null("/root/GameState")
	var total_owned: int = gs.collected_evidence.size() if gs != null else 1
	var title_s := str(it.get("title_en" if is_en else "title_vi", String(current_ev_id)))
	var story_s := str(it.get("story_en" if is_en else "story_vi", ""))
	_title_lbl.text = ("[ EVIDENCE %d/12 ]  %s" if is_en else "[ VẬT CHỨNG %d/12 ]  %s") % [total_owned, title_s]
	_story_lbl.text = story_s
	var multi := browse_list.size() > 1
	_prev_btn.visible = multi
	_next_btn.visible = multi
	var nav_hint := "  ·  [A / D]: %s" % ("Switch Item" if is_en else "Đổi vật chứng") if multi else ""
	_hint_lbl.text = ("[Drag LMB: Rotate 360°]  ·  [Scroll: Zoom]%s  ·  [ESC / RMB: Put on Shelf]" if is_en else "[Kéo Chuột Trái: Xoay 360°]  ·  [Cuộn: Phóng to]%s  ·  [ESC / Chuột Phải: Cất lên Kệ]") % nav_hint


func _apply_pivot_transform() -> void:
	if _pivot != null:
		_pivot.rotation = Vector3(rot_pitch, rot_yaw, 0.0)


func _process(delta: float) -> void:
	if not is_open:
		return
	var devices := get_node_or_null("/root/InputDeviceManager")
	if devices != null and devices.is_gamepad:
		var aim: Vector2 = devices.aim_axis()
		if not aim.is_zero_approx():
			rotate_by(aim.x * delta * 320.0, aim.y * delta * 320.0)
			return
	if not _dragging:
		rot_yaw += delta * 0.32
		_apply_pivot_transform()


func _input(event: InputEvent) -> void:
	if not is_open:
		return
	if PlayerController.is_back_input(event):
		close_inspector()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventJoypadButton and event.is_pressed():
		if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
			step_browse(-1 if event.is_action_pressed("ui_left") else 1)
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down"):
			zoom_by(-0.05 if event.is_action_pressed("ui_up") else 0.05)
			get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_dragging = mb.pressed
			get_viewport().set_input_as_handled()
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom_by(-0.05)
			get_viewport().set_input_as_handled()
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom_by(0.05)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _dragging:
		var mm := event as InputEventMouseMotion
		rotate_by(mm.relative.x, mm.relative.y)
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		var kc := (event as InputEventKey).physical_keycode
		if kc == KEY_E:
			close_inspector()
			get_viewport().set_input_as_handled()
		elif kc == KEY_A or kc == KEY_LEFT:
			step_browse(-1)
			get_viewport().set_input_as_handled()
		elif kc == KEY_D or kc == KEY_RIGHT:
			step_browse(1)
			get_viewport().set_input_as_handled()
