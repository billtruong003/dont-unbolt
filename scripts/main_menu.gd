class_name MainMenu
extends Control

@onready var _sketch_canvas: Control = %SketchCanvas
@onready var _title_lbl: Label = %TitleLabel
@onready var _sub_lbl: Label = %SubtitleLabel
@onready var _record_lbl: Label = %RecordLabel
@onready var _cam_clock: Label = %CamClockLabel
@onready var _cover_box: VBoxContainer = %CoverBox
@onready var _settings_box: VBoxContainer = %SettingsBox
@onready var _diff_desc: Label = %DiffDescLabel
@onready var _menu_light: OmniLight3D = get_node_or_null("MenuStage/SubViewport/MenuHallLight")
@onready var _menu_cam: Camera3D = get_node_or_null("MenuStage/SubViewport/MenuCam")

const STUDIO_NAME := "Bill The Dev Studio"
const STUDIO_URL := "https://billthedevstudio.com"
const STUDIO_HANDLE := "billthedevstudio"

var settings_open: bool = false
var credits_open: bool = false
var dlc_open: bool = false
var active_haunt: StringName = &""
var last_haunt_triggered: StringName = &""
var _manual_overlay: NoteOverlay = null
var _archive_overlay: EvidenceArchiveOverlay = null
var _credits_overlay: Control = null
var _dlc_overlay: Control = null
var _studio_footer: Label = null
var _elapsed: float = 0.0
var _boil_tick: float = 0.0
var _boil_frame: int = 0
var _hovered_btn: Button = null
var _sliders: Array[Dictionary] = []
var _dragging_slider: int = -1
var _base_cam_basis: Basis = Basis.IDENTITY
var _haunt_timer: float = 8.5
var _haunt_elapsed: float = 0.0
var _haunt_dur: float = 0.0
var _haunt_node: Node3D = null
var _haunt_light: OmniLight3D = null
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var sd := get_node_or_null("/root/ShaderDirector")
	var stage_sv := get_node_or_null("MenuStage/SubViewport")
	var bg_shell := get_node_or_null("MenuStage/SubViewport/V4HallBg")
	if bg_shell != null:
		for ch in bg_shell.get_children():
			if ch.name.begins_with("HLight_"):
				bg_shell.remove_child(ch)
				ch.free()
	if sd != null and stage_sv != null:
		sd.apply_psx_to_tree(stage_sv)
	if _menu_cam != null:
		_base_cam_basis = _menu_cam.basis.orthonormalized()
		_menu_cam.basis = _base_cam_basis
	_rng.randomize()

	SketchUi.style_title_label(_title_lbl, 38, Color(0.96, 0.21, 0.15, 1.0))
	SketchUi.style_retro_label(_sub_lbl, 14, Color(0.88, 0.84, 0.74, 0.92), 4)
	SketchUi.style_retro_label(_record_lbl, 13, Color(0.95, 0.78, 0.38, 0.94), 4)
	SketchUi.style_retro_label(_diff_desc, 13, Color(0.74, 0.84, 0.78, 0.88), 3)
	SketchUi.style_retro_label(_cam_clock, 14, Color(0.92, 0.89, 0.78, 0.92), 4)

	var all_btns: Array[Button] = [%BtnStandard, %BtnDifficulty, %BtnEndless, %BtnManual, %BtnArchive, %BtnDlc, %BtnSettings, %BtnLang, %BtnCredits, %BtnQuit, %BtnShake, %BtnSetLang, %BtnBackCover]
	for b in all_btns:
		SketchUi.style_text_button(b, 18)
		b.mouse_entered.connect(func() -> void:
			_hovered_btn = b
			_play_scribble_sfx()
			_sketch_canvas.queue_redraw()
		)
		b.focus_entered.connect(func() -> void:
			_hovered_btn = b
			_sketch_canvas.queue_redraw()
		)

	_hovered_btn = %BtnStandard
	var input_device := get_node_or_null("/root/InputDeviceManager")
	if input_device != null:
		input_device.device_changed.connect(func(using_pad: bool) -> void:
			if using_pad and get_viewport().gui_get_focus_owner() == null:
				_hovered_btn.grab_focus()
		)
	_build_sketch_sliders()
	mount_controls_button(_settings_box)
	mount_video_button(_settings_box)
	mount_accessibility_button(_settings_box)
	_sketch_canvas.draw.connect(_draw_menu_sketches)

	%BtnStandard.pressed.connect(func() -> void: _launch(&"standard", false))
	%BtnDifficulty.pressed.connect(func() -> void:
		var gs := get_node_or_null("/root/GameState")
		if gs != null and gs.has_method("cycle_difficulty"):
			gs.cycle_difficulty()
		_play_scribble_sfx()
		_refresh_texts()
	)
	%BtnEndless.pressed.connect(func() -> void: _launch(&"endless", false))
	%BtnManual.pressed.connect(func() -> void: open_manual())
	%BtnArchive.pressed.connect(func() -> void: open_archive())
	%BtnDlc.pressed.connect(func() -> void: open_dlc_drawer(true))
	%BtnSettings.pressed.connect(func() -> void: open_settings(true))
	%BtnLang.pressed.connect(_toggle_locale)
	%BtnSetLang.pressed.connect(_toggle_locale)
	%BtnCredits.pressed.connect(func() -> void: open_credits(true))
	%BtnShake.pressed.connect(func() -> void:
		var gs := get_node_or_null("/root/GameState")
		if gs != null:
			gs.user_shake_enabled = not bool(gs.user_shake_enabled)
			gs.save_settings()
		_play_scribble_sfx()
		_refresh_texts()
	)
	%BtnBackCover.pressed.connect(func() -> void: open_settings(false))
	%BtnQuit.pressed.connect(func() -> void: get_tree().quit())

	var eb := get_node_or_null("/root/EventBus")
	if eb != null and eb.has_signal("locale_changed"):
		eb.locale_changed.connect(func(_l: StringName) -> void: _refresh_texts())
	var audio := get_node_or_null("/root/AudioSynth")
	if audio != null and audio.has_method("start_menu_ambient"):
		audio.start_menu_ambient()
	_studio_footer = Label.new()
	_studio_footer.name = "StudioFooter"
	_studio_footer.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_studio_footer.offset_left = -420.0
	_studio_footer.offset_right = -24.0
	_studio_footer.offset_top = -34.0
	_studio_footer.offset_bottom = -10.0
	_studio_footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	SketchUi.style_retro_label(_studio_footer, 12, Color(0.78, 0.74, 0.66, 0.78), 3)
	_studio_footer.text = "© %s  ·  %s" % [STUDIO_NAME, STUDIO_HANDLE]
	add_child(_studio_footer)
	_refresh_texts()


func open_archive() -> void:
	if _archive_overlay == null:
		_archive_overlay = EvidenceArchiveOverlay.new()
		_archive_overlay.name = "EvidenceArchiveOverlay"
		add_child(_archive_overlay)
	_archive_overlay.open_archive()


func open_credits(open_flag: bool) -> void:
	credits_open = open_flag
	if not open_flag:
		if _credits_overlay != null:
			_credits_overlay.visible = false
		return
	if _credits_overlay != null:
		remove_child(_credits_overlay)
		_credits_overlay.queue_free()
	_build_credits_overlay()
	_credits_overlay.visible = true
	_play_scribble_sfx()


func open_dlc_drawer(open_flag: bool) -> void:
	dlc_open = open_flag
	if not open_flag:
		if _dlc_overlay != null:
			_dlc_overlay.visible = false
		return
	if _dlc_overlay != null:
		_dlc_overlay.queue_free()
		_dlc_overlay = null
	_build_dlc_overlay()
	_dlc_overlay.visible = true
	_play_scribble_sfx()


func _build_dlc_overlay() -> void:
	_dlc_overlay = Control.new()
	_dlc_overlay.name = "DlcOverlay"
	_dlc_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dlc_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_dlc_overlay)

	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.02, 0.02, 0.025, 0.86)
	_dlc_overlay.add_child(bg)

	var card := PanelContainer.new()
	card.anchor_left = 0.20
	card.anchor_right = 0.80
	card.anchor_top = 0.16
	card.anchor_bottom = 0.84
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.055, 0.055, 0.06, 0.96)
	sb.border_color = Color(0.84, 0.72, 0.42, 0.90)
	sb.set_border_width_all(2)
	sb.content_margin_left = 26
	sb.content_margin_right = 26
	sb.content_margin_top = 20
	sb.content_margin_bottom = 20
	card.add_theme_stylebox_override("panel", sb)
	_dlc_overlay.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	var h := Label.new()
	h.text = _t(&"DLC_HEADING")
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	SketchUi.style_retro_label(h, 19, Color(0.96, 0.82, 0.46, 1.0), 4)
	vb.add_child(h)

	var dm := get_node_or_null("/root/DlcManager")
	var dlcs: Array = dm.loaded_dlcs if dm != null else []
	if dlcs.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		SketchUi.style_retro_label(empty_lbl, 14, Color(0.88, 0.85, 0.78, 0.94), 2)
		empty_lbl.text = _t(&"DLC_EMPTY")
		vb.add_child(empty_lbl)
	else:
		var loc := get_node_or_null("/root/Loc")
		var is_en: bool = loc != null and loc.has_method("is_en") and bool(loc.is_en())
		for rec in dlcs:
			var did: StringName = rec["id"] as StringName
			var btn := Button.new()
			btn.text = "> " + str(rec.get("title_en" if is_en else "title_vi", String(did)))
			SketchUi.style_text_button(btn, 16)
			btn.pressed.connect(func() -> void:
				if dm != null:
					dm.launch_dlc(did)
			)
			vb.add_child(btn)

	var close_btn := Button.new()
	close_btn.text = _t(&"MENU_CLOSE")
	SketchUi.style_text_button(close_btn, 15)
	close_btn.pressed.connect(func() -> void: open_dlc_drawer(false))
	vb.add_child(close_btn)


func _build_credits_overlay() -> void:
	_credits_overlay = Control.new()
	_credits_overlay.name = "CreditsOverlay"
	_credits_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_credits_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_credits_overlay)

	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.02, 0.02, 0.025, 0.86)
	_credits_overlay.add_child(bg)

	var card := PanelContainer.new()
	card.anchor_left = 0.20
	card.anchor_right = 0.80
	card.anchor_top = 0.14
	card.anchor_bottom = 0.86
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.055, 0.055, 0.96)
	sb.border_color = Color(0.84, 0.24, 0.18, 0.92)
	sb.set_border_width_all(2)
	sb.content_margin_left = 28
	sb.content_margin_right = 28
	sb.content_margin_top = 22
	sb.content_margin_bottom = 22
	card.add_theme_stylebox_override("panel", sb)
	_credits_overlay.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	var h := Label.new()
	h.text = _t(&"GAME_TITLE")
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	SketchUi.style_retro_label(h, 20, Color(0.96, 0.28, 0.22, 1.0), 4)
	vb.add_child(h)

	var body := Label.new()
	body.name = "CreditsBody"
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	SketchUi.style_retro_label(body, 14, Color(0.92, 0.89, 0.80, 0.96), 2)
	body.text = _t(&"MENU_CREDITS_BODY") % [STUDIO_NAME, STUDIO_NAME]
	vb.add_child(body)

	var attribution := ScrollContainer.new()
	attribution.name = "Attribution"
	attribution.size_flags_vertical = Control.SIZE_EXPAND_FILL
	attribution.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	attribution.hide()
	vb.add_child(attribution)
	var license_text := Label.new()
	license_text.name = "LicenseText"
	license_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	license_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	SketchUi.style_retro_label(license_text, 12, Color(0.92, 0.89, 0.80, 0.96), 2)
	license_text.text = _t(&"MENU_ATTRIBUTION_BODY") + Engine.get_license_text()
	attribution.add_child(license_text)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)
	vb.add_child(row)

	var link_btn := Button.new()
	link_btn.name = "StudioLink"
	link_btn.text = _t(&"MENU_STUDIO_SITE")
	SketchUi.style_text_button(link_btn, 15)
	link_btn.pressed.connect(func() -> void:
		if DisplayServer.get_name() != "headless":
			OS.shell_open(STUDIO_URL)
	)
	row.add_child(link_btn)

	var attribution_btn := Button.new()
	attribution_btn.name = "AttributionButton"
	attribution_btn.text = _t(&"MENU_ATTRIBUTION")
	SketchUi.style_text_button(attribution_btn, 15)
	attribution_btn.pressed.connect(func() -> void:
		var show_attribution := not attribution.visible
		attribution.visible = show_attribution
		body.visible = not show_attribution
		link_btn.visible = not show_attribution
		attribution_btn.text = _t(&"MENU_ATTRIBUTION_BACK" if show_attribution else &"MENU_ATTRIBUTION")
	)
	row.add_child(attribution_btn)

	var close_btn := Button.new()
	close_btn.text = _t(&"MENU_CLOSE")
	SketchUi.style_text_button(close_btn, 15)
	close_btn.pressed.connect(func() -> void: open_credits(false))
	row.add_child(close_btn)


func open_manual() -> void:
	if _manual_overlay == null:
		var packed := load("res://scenes/ui/note_overlay.tscn") as PackedScene
		if packed != null:
			_manual_overlay = packed.instantiate() as NoteOverlay
			add_child(_manual_overlay)
	if _manual_overlay != null:
		_manual_overlay.open_manual_page(true)


func open_settings(open_flag: bool) -> void:
	settings_open = open_flag
	_cover_box.visible = not open_flag
	_settings_box.visible = open_flag
	_hovered_btn = %BtnBackCover if open_flag else %BtnStandard
	if DisplayServer.get_name() != "headless":
		_hovered_btn.grab_focus()
	_play_scribble_sfx()
	_refresh_texts()
	_sketch_canvas.queue_redraw()


static func mount_video_button(holder: Control) -> void:
	_mount_settings_button(holder, "VideoOptions", &"SET_VIDEO", _open_video_window)


static func mount_accessibility_button(holder: Control) -> void:
	_mount_settings_button(holder, "AccessibilityOptions", &"SET_ACCESSIBILITY", _open_accessibility_window)


static func _open_accessibility_window(origin: Button) -> void:
	var loc := origin.get_node_or_null("/root/Loc")
	var gs := origin.get_node_or_null("/root/GameState")
	if loc == null or gs == null:
		return
	var dialog := AcceptDialog.new()
	dialog.name = "AccessibilitySettings"
	dialog.title = loc.t(&"SET_ACCESSIBILITY")
	dialog.ok_button_text = loc.t(&"MENU_CLOSE")
	dialog.process_mode = Node.PROCESS_MODE_ALWAYS
	var items := VBoxContainer.new()
	items.custom_minimum_size.x = 420.0
	items.add_theme_constant_override("separation", 7)
	dialog.add_child(items)
	origin.add_child(dialog)
	_add_control_option(items, loc.t(&"SET_SHOW_PROMPTS"), gs.user_show_prompts, func(value: bool) -> void:
		gs.user_show_prompts = value
		gs.save_settings()
	)
	_add_range_option(items, loc.t(&"SET_SUBTITLE_SIZE"), 14.0, 26.0, 1.0, gs.user_subtitle_size, func(value: float) -> void:
		gs.user_subtitle_size = int(value)
		gs.save_settings()
	)
	_add_range_option(items, loc.t(&"SET_SUBTITLE_BG"), 0.0, 1.0, 0.05, gs.user_subtitle_bg, func(value: float) -> void:
		gs.user_subtitle_bg = value
		gs.save_settings()
	)
	_add_control_option(items, loc.t(&"SET_SFX_CAPTIONS"), gs.user_sfx_captions, func(value: bool) -> void:
		gs.user_sfx_captions = value
		gs.save_settings()
	)
	dialog.close_requested.connect(dialog.queue_free)
	dialog.confirmed.connect(dialog.queue_free)
	_apply_retro_dialog_theme(dialog)
	dialog.popup_centered()


static func mount_controls_button(holder: Control) -> void:
	_mount_settings_button(holder, "ControlsOptions", &"SET_CONTROLS", _open_controls_window)


static func _mount_settings_button(holder: Control, node_name: String, label_key: StringName, open_window: Callable) -> void:
	var loc := holder.get_node_or_null("/root/Loc")
	if loc == null:
		return
	var button := Button.new()
	button.name = node_name
	button.text = loc.t(label_key)
	SketchUi.style_text_button(button, 15)
	holder.add_child(button)
	button.pressed.connect(open_window.bind(button))
	var bus := holder.get_node_or_null("/root/EventBus")
	if bus != null:
		var refresh_text := func(_lang: StringName) -> void:
			button.text = loc.t(label_key)
		bus.locale_changed.connect(refresh_text)
		var disconnect_refresh := func() -> void:
			if is_instance_valid(bus) and bus.locale_changed.is_connected(refresh_text):
				bus.locale_changed.disconnect(refresh_text)
		button.tree_exiting.connect(disconnect_refresh, CONNECT_ONE_SHOT)


static func _open_video_window(origin: Button) -> void:
	var loc := origin.get_node_or_null("/root/Loc")
	var gs := origin.get_node_or_null("/root/GameState")
	if loc == null or gs == null:
		return
	var dialog := AcceptDialog.new()
	dialog.name = "VideoSettings"
	dialog.title = loc.t(&"SET_VIDEO")
	dialog.ok_button_text = loc.t(&"MENU_CLOSE")
	dialog.process_mode = Node.PROCESS_MODE_ALWAYS
	var items := VBoxContainer.new()
	items.custom_minimum_size.x = 420.0
	items.add_theme_constant_override("separation", 7)
	dialog.add_child(items)
	origin.add_child(dialog)
	_add_range_option(items, loc.t(&"SET_FOV"), 60.0, 100.0, 1.0, gs.user_fov, func(value: float) -> void:
		gs.user_fov = value
		_commit_video(gs, false)
	)
	_add_range_option(items, loc.t(&"SET_PSX_STRENGTH"), 0.0, 1.0, 0.05, gs.user_psx_intensity, func(value: float) -> void:
		gs.user_psx_intensity = value
		_commit_video(gs, false)
	)
	_add_control_option(items, loc.t(&"SET_REDUCE_FLASH"), gs.user_reduce_flashing, func(value: bool) -> void:
		gs.user_reduce_flashing = value
		_commit_video(gs, false)
	)
	_add_control_option(items, loc.t(&"SET_FULLSCREEN"), gs.user_fullscreen, func(value: bool) -> void:
		gs.user_fullscreen = value
		_commit_video(gs, true)
	)
	_add_control_option(items, loc.t(&"SET_VSYNC"), gs.user_vsync, func(value: bool) -> void:
		gs.user_vsync = value
		_commit_video(gs, false)
	)
	var fps_label := Label.new()
	fps_label.text = loc.t(&"SET_FPS_CAP")
	items.add_child(fps_label)
	var limit := OptionButton.new()
	for fps: int in [0, 30, 60, 90, 120, 144, 240]:
		limit.add_item(loc.t(&"SET_FPS_UNLIMITED") if fps == 0 else str(fps), fps)
		if fps == gs.user_frame_cap:
			limit.select(limit.item_count - 1)
	items.add_child(limit)
	limit.item_selected.connect(func(index: int) -> void:
		gs.user_frame_cap = limit.get_item_id(index)
		_commit_video(gs, false)
	)
	dialog.close_requested.connect(dialog.queue_free)
	dialog.confirmed.connect(dialog.queue_free)
	_apply_retro_dialog_theme(dialog)
	dialog.popup_centered()


static func _add_range_option(items: VBoxContainer, caption: String, low: float, high: float, step: float, initial: float, update: Callable) -> void:
	var label := Label.new()
	label.text = "%s   %s" % [caption, initial]
	items.add_child(label)
	var range_slider := HSlider.new()
	range_slider.min_value = low
	range_slider.max_value = high
	range_slider.step = step
	range_slider.value = initial
	items.add_child(range_slider)
	range_slider.value_changed.connect(func(value: float) -> void:
		label.text = "%s   %s" % [caption, value]
		update.call(value)
	)


static func _commit_video(gs: Node, change_window: bool) -> void:
	gs.apply_video_settings(change_window)
	gs.save_settings()


static func _apply_retro_dialog_theme(dialog: AcceptDialog) -> void:
	var theme := Theme.new()
	var font := SketchUi.get_retro_font()
	if font != null:
		theme.default_font = font
	theme.default_font_size = 14
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color(0.06, 0.055, 0.05, 0.97)
	panel.border_color = Color(0.55, 0.48, 0.36, 0.85)
	panel.set_border_width_all(2)
	panel.set_content_margin_all(14)
	var btn := StyleBoxFlat.new()
	btn.bg_color = Color(0.12, 0.10, 0.085, 1.0)
	btn.border_color = Color(0.62, 0.54, 0.40, 0.85)
	btn.set_border_width_all(1)
	btn.set_content_margin_all(6)
	var btn_hover := btn.duplicate() as StyleBoxFlat
	btn_hover.bg_color = Color(0.22, 0.16, 0.12, 1.0)
	btn_hover.border_color = Color(0.92, 0.78, 0.52, 1.0)
	theme.set_stylebox("panel", "AcceptDialog", panel)
	theme.set_stylebox("embedded_border", "Window", panel)
	theme.set_stylebox("embedded_unfocused_border", "Window", panel)
	theme.set_color("title_color", "Window", Color(0.94, 0.86, 0.70))
	theme.set_color("font_color", "Label", Color(0.90, 0.84, 0.72))
	theme.set_color("font_color", "CheckButton", Color(0.90, 0.84, 0.72))
	theme.set_color("font_color", "Button", Color(0.94, 0.86, 0.70))
	theme.set_color("font_hover_color", "Button", Color(1.0, 0.92, 0.74))
	theme.set_stylebox("normal", "Button", btn)
	theme.set_stylebox("hover", "Button", btn_hover)
	theme.set_stylebox("pressed", "Button", btn_hover)
	theme.set_stylebox("focus", "Button", btn_hover)
	theme.set_stylebox("normal", "OptionButton", btn)
	theme.set_stylebox("hover", "OptionButton", btn_hover)
	dialog.theme = theme
	var ok_btn := dialog.get_ok_button()
	if ok_btn != null:
		SketchUi.style_text_button(ok_btn, 14)


static func _open_controls_window(origin: Button) -> void:
	var loc := origin.get_node_or_null("/root/Loc")
	var devices := origin.get_node_or_null("/root/InputDeviceManager")
	if loc == null or devices == null:
		return
	var dialog := AcceptDialog.new()
	dialog.name = "ControlsSettings"
	dialog.title = loc.t(&"SET_CONTROLS")
	dialog.ok_button_text = loc.t(&"MENU_CLOSE")
	dialog.process_mode = Node.PROCESS_MODE_ALWAYS
	var items := VBoxContainer.new()
	items.custom_minimum_size.x = 420.0
	items.add_theme_constant_override("separation", 6)
	dialog.add_child(items)
	origin.add_child(dialog)
	_add_control_option(items, loc.t(&"SET_INVERT_Y"), devices.invert_y, func(value: bool) -> void:
		devices.invert_y = value
		devices.save_controls()
	)
	_add_control_option(items, loc.t(&"SET_TOGGLE_SPRINT"), devices.sprint_toggle, func(value: bool) -> void:
		devices.sprint_toggle = value
		devices.save_controls()
	)
	_add_control_option(items, loc.t(&"SET_TOGGLE_WATCH"), devices.watch_toggle, func(value: bool) -> void:
		devices.watch_toggle = value
		devices.save_controls()
	)
	var sensitivity := Label.new()
	sensitivity.text = loc.t(&"SET_PAD_SENS")
	items.add_child(sensitivity)
	var slider := HSlider.new()
	slider.min_value = 0.35
	slider.max_value = 2.5
	slider.step = 0.05
	slider.value = devices.aim_sensitivity
	items.add_child(slider)
	slider.value_changed.connect(func(value: float) -> void:
		devices.aim_sensitivity = value
		devices.save_controls()
	)
	for action: StringName in devices.REMAPPABLE:
		_add_binding_row(items, loc, devices, action)
	dialog.close_requested.connect(dialog.queue_free)
	dialog.confirmed.connect(dialog.queue_free)
	_apply_retro_dialog_theme(dialog)
	dialog.popup_centered()


static func _add_control_option(parent: VBoxContainer, title: String, checked: bool, update: Callable) -> void:
	var toggle := CheckButton.new()
	toggle.text = title
	toggle.button_pressed = checked
	toggle.toggled.connect(update)
	parent.add_child(toggle)


static func _add_binding_row(parent: VBoxContainer, loc: Node, devices: Node, action: StringName) -> void:
	var button := Button.new()
	var caption: String = loc.t(StringName("SET_CONTROL_%s" % action))
	button.text = _key_setting_label(action, caption)
	parent.add_child(button)
	button.pressed.connect(func() -> void:
		button.set_meta("capturing", true)
		button.text = loc.t(&"SET_PRESS_KEY")
	)
	button.gui_input.connect(func(event: InputEvent) -> void:
		var key := event as InputEventKey
		if not button.has_meta("capturing") or key == null or not key.pressed or key.echo:
			return
		button.accept_event()
		if key.physical_keycode == KEY_ESCAPE or devices.remap_key(action, key.physical_keycode):
			button.remove_meta("capturing")
			button.text = _key_setting_label(action, caption)
			devices.save_controls()
		else:
			button.text = loc.t(&"SET_KEY_BUSY")
	)


static func _key_setting_label(action: StringName, caption: String) -> String:
	for event: InputEvent in InputMap.action_get_events(action):
		if event is InputEventKey:
			return "%s  [%s]" % [caption, OS.get_keycode_string((event as InputEventKey).physical_keycode)]
	return caption


func _toggle_locale() -> void:
	var loc := get_node_or_null("/root/Loc")
	if loc != null and loc.has_method("toggle_lang"):
		loc.toggle_lang()
	_play_scribble_sfx()
	_refresh_texts()


func _play_scribble_sfx() -> void:
	var audio := get_node_or_null("/root/AudioSynth")
	if audio != null:
		audio.play_sfx_varied(&"paper_rustle", -4.0, 0.95, 1.25)


func _build_sketch_sliders() -> void:
	var gs := get_node_or_null("/root/GameState")
	var defs: Array[Array] = [
		[&"SET_MASTER_VOL", 0.0, 1.0, float(gs.user_master_vol) if gs != null else 0.85, "master"],
		[&"SET_AMBIENT_VOL", 0.0, 1.0, float(gs.user_ambient_vol) if (gs != null and "user_ambient_vol" in gs) else 0.80, "ambient"],
		[&"SET_SFX_VOL", 0.0, 1.0, float(gs.user_sfx_vol) if (gs != null and "user_sfx_vol" in gs) else 0.90, "sfx"],
		[&"SET_SCARE_VOL", 0.0, 1.2, float(gs.user_scare_vol) if (gs != null and "user_scare_vol" in gs) else 0.90, "scare"],
		[&"SET_MOUSE_SENS", 0.3, 2.2, clampf(float(gs.user_mouse_sens) / 0.0022, 0.3, 2.2) if gs != null else 1.0, "sens"],
		[&"SET_GAMMA", 0.75, 1.35, float(gs.user_gamma) if gs != null else 1.0, "gamma"],
	]
	for idx in range(defs.size()):
		var d: Array = defs[idx]
		var row := VBoxContainer.new()
		row.add_theme_constant_override("separation", 3)
		var lbl := Label.new()
		SketchUi.style_retro_label(lbl, 14, Color(0.90, 0.87, 0.78, 0.95), 4)
		row.add_child(lbl)
		var track := Control.new()
		track.custom_minimum_size = Vector2(360.0, 26.0)
		track.focus_mode = Control.FOCUS_ALL
		track.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		row.add_child(track)
		_settings_box.add_child(row)
		_settings_box.move_child(row, idx)
		var entry := {"key": d[0], "min": float(d[1]), "max": float(d[2]), "val": float(d[3]), "id": str(d[4]), "lbl": lbl, "track": track, "hot": false}
		_sliders.append(entry)
		var s_idx := idx
		track.mouse_entered.connect(func() -> void: _sliders[s_idx]["hot"] = true; track.queue_redraw())
		track.mouse_exited.connect(func() -> void: _sliders[s_idx]["hot"] = false; track.queue_redraw())
		track.focus_entered.connect(track.queue_redraw)
		track.focus_exited.connect(track.queue_redraw)
		track.gui_input.connect(func(ev: InputEvent) -> void: _on_slider_input(s_idx, ev))
		track.draw.connect(func() -> void:
			var e: Dictionary = _sliders[s_idx]
			var ratio := (float(e["val"]) - float(e["min"])) / maxf(0.001, float(e["max"]) - float(e["min"]))
			SketchUi.draw_sketch_slider(track, Rect2(Vector2.ZERO, track.size), ratio, _boil_frame, track.has_focus() or bool(e["hot"]) or _dragging_slider == s_idx)
		)


func _on_slider_input(idx: int, ev: InputEvent) -> void:
	var track := _sliders[idx]["track"] as Control
	if ev.is_action_pressed(&"ui_left") or ev.is_action_pressed(&"ui_right"):
		var values: Dictionary = _sliders[idx]
		var fraction: float = inverse_lerp(float(values["min"]), float(values["max"]), float(values["val"]))
		_set_slider_from_x(idx, fraction + (0.05 if ev.is_action_pressed(&"ui_right") else -0.05))
		track.accept_event()
		return
	if ev is InputEventMouseButton:
		var mb := ev as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_dragging_slider = idx if mb.pressed else -1
			if mb.pressed:
				_set_slider_from_x(idx, mb.position.x / maxf(1.0, track.size.x))
	elif ev is InputEventMouseMotion and _dragging_slider == idx:
		var mm := ev as InputEventMouseMotion
		_set_slider_from_x(idx, mm.position.x / maxf(1.0, track.size.x))


func _set_slider_from_x(idx: int, ratio: float) -> void:
	var e: Dictionary = _sliders[idx]
	var v := lerpf(float(e["min"]), float(e["max"]), clampf(ratio, 0.0, 1.0))
	e["val"] = v
	var gs := get_node_or_null("/root/GameState")
	var audio := get_node_or_null("/root/AudioSynth")
	match str(e["id"]):
		"master":
			if audio != null:
				audio.set_master_volume(v)
			if gs != null:
				gs.user_master_vol = v
				gs.save_settings()
		"ambient":
			if audio != null and audio.has_method("set_ambient_volume"):
				audio.set_ambient_volume(v)
			if gs != null:
				gs.user_ambient_vol = v
				gs.save_settings()
		"sfx":
			if audio != null and audio.has_method("set_sfx_volume"):
				audio.set_sfx_volume(v)
			if gs != null:
				gs.user_sfx_vol = v
				gs.save_settings()
		"scare":
			if audio != null and audio.has_method("set_scare_volume"):
				audio.set_scare_volume(v)
			if gs != null:
				gs.user_scare_vol = v
				gs.save_settings()
		"sens":
			if gs != null:
				gs.set_mouse_sensitivity(v)
		"gamma":
			if gs != null:
				gs.set_gamma(v)
	_refresh_slider_labels()
	(e["track"] as Control).queue_redraw()


func _t(k: StringName) -> String:
	var loc := get_node_or_null("/root/Loc")
	return str(loc.t(k)) if loc != null else String(k)



func _refresh_texts() -> void:
	var gs := get_node_or_null("/root/GameState")
	_title_lbl.text = _t(&"GAME_TITLE")
	_sub_lbl.text = _t(&"GAME_SUBTITLE")
	var best: float = gs.load_best_record() if gs != null else 0.0
	var end_cnt: int = gs.unlocked_endings.size() if (gs != null and "unlocked_endings" in gs) else 0
	_record_lbl.text = _t(&"MENU_RECORD") % [end_cnt, best]

	var diff: StringName = gs.difficulty if gs != null else &"normal"
	var diff_key: StringName = &"DIFF_EASY" if diff == &"easy" else (&"DIFF_HARD" if diff == &"hard" else &"DIFF_NORMAL")

	%BtnStandard.text = _t(&"MENU_PLAY") + "  (00:00 - 06:00)"
	%BtnDifficulty.text = "%s: [ %s ]" % [_t(&"MENU_DIFFICULTY"), _t(diff_key)]
	var diff_profile: Dictionary = gs.DIFF_PROFILES.get(diff, {}) if gs != null else {}
	_diff_desc.text = "  ↳ " + ShiftConfig.format_difficulty(diff_profile, _t(&"DIFF_DESC_FMT"))
	%BtnEndless.text = _t(&"MENU_ENDLESS")
	%BtnManual.text = _t(&"MENU_MANUAL")
	var ev_cnt: int = gs.collected_evidence.size() if (gs != null and "collected_evidence" in gs) else 0
	%BtnArchive.text = "%s  [ %d / %d ]" % [_t(&"MENU_ARCHIVE"), ev_cnt, EvidenceCatalog.TOTAL_COUNT]
	var dlc_m := get_node_or_null("/root/DlcManager")
	var dlc_cnt: int = dlc_m.loaded_dlcs.size() if dlc_m != null else 0
	%BtnDlc.text = "%s  [ %d ]" % [_t(&"MENU_DLC"), dlc_cnt]
	%BtnSettings.text = _t(&"MENU_SETTINGS")
	%BtnLang.text = _t(&"MENU_LANGUAGE")
	%BtnCredits.text = _t(&"MENU_CREDITS")
	%BtnQuit.text = _t(&"MENU_QUIT")

	var shake_on := gs == null or bool(gs.user_shake_enabled)
	%BtnShake.text = "%s: [ %s ]" % [_t(&"SET_SHAKE"), _t(&"SET_ON") if shake_on else _t(&"SET_OFF")]
	%BtnSetLang.text = _t(&"MENU_LANGUAGE")
	%BtnBackCover.text = _t(&"MENU_BACK")
	_refresh_slider_labels()
	_sketch_canvas.queue_redraw()


func _refresh_slider_labels() -> void:
	for e in _sliders:
		var lbl := e["lbl"] as Label
		var v := float(e["val"])
		var val_txt := "%.2fx" % v if str(e["id"]) in ["sens", "gamma"] else "%d%%" % int(roundf(v * 100.0))
		lbl.text = "%s   [%s]" % [_t(e["key"] as StringName), val_txt]


func _process(delta: float) -> void:
	if DisplayServer.get_name() != "headless" and Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_elapsed += delta
	_boil_tick += delta
	if _boil_tick >= 0.166:
		_boil_tick = 0.0
		_boil_frame = (_boil_frame + 1) % 32
		_sketch_canvas.queue_redraw()
		if settings_open:
			for e in _sliders:
				(e["track"] as Control).queue_redraw()
	if _menu_cam != null and DisplayServer.get_name() != "headless":
		var vp_sz := get_viewport_rect().size
		if vp_sz.x > 1.0 and vp_sz.y > 1.0:
			var mp := get_viewport().get_mouse_position()
			var nx := clampf((mp.x / vp_sz.x) * 2.0 - 1.0, -1.0, 1.0)
			var ny := clampf((mp.y / vp_sz.y) * 2.0 - 1.0, -1.0, 1.0)
			var target_b := (_base_cam_basis * Basis(Vector3.UP, deg_to_rad(-nx * 4.2)) * Basis(Vector3.RIGHT, deg_to_rad(-ny * 2.4))).orthonormalized()
			_menu_cam.basis = _menu_cam.basis.orthonormalized().slerp(target_b, minf(1.0, delta * 3.5))
	_update_menu_hauntings(delta)
	if _menu_light != null and active_haunt != &"red_eyeless_flash":
		_menu_light.light_color = Color(0.64, 0.86, 0.76, 1.0)
		var flick := (sin(_elapsed * 17.0) + sin(_elapsed * 31.0)) < -1.65
		_menu_light.light_energy = 0.16 if flick else 1.28
	if _cam_clock != null:
		var sec := int(floorf(_elapsed)) % 60
		var blink_dot := "●" if int(_elapsed * 2.0) % 2 == 0 else "○"
		_cam_clock.text = _t(&"MENU_CCTV_OSD") % [blink_dot, sec]


func _unhandled_input(event: InputEvent) -> void:
	if settings_open and event.is_action_pressed("ui_cancel"):
		open_settings(false)
		get_viewport().set_input_as_handled()


func _draw_menu_sketches() -> void:
	SketchUi.draw_ink_smudge(_sketch_canvas, Rect2(38, 42, 636, 626), _boil_frame, 0.85)
	# Hand-scratched crimson double rule beneath Slab-Serif Horror Title (no button chevron)
	var tw := clampf(_title_lbl.get_minimum_size().x + 8.0, 290.0, 540.0)
	var title_rect := Rect2(_title_lbl.global_position, Vector2(tw, _title_lbl.size.y + 4.0))
	SketchUi.draw_title_double_rule(_sketch_canvas, title_rect, _boil_frame, Color(0.88, 0.14, 0.12, 0.94))

	if _hovered_btn != null and _hovered_btn.is_visible_in_tree():
		var r := Rect2(_hovered_btn.global_position, _hovered_btn.size)
		SketchUi.draw_boiling_underline(_sketch_canvas, r, _boil_frame, Color(0.96, 0.25, 0.18, 0.95))


func trigger_haunt(kind: StringName) -> bool:
	_clear_haunt()
	var sv := get_node_or_null("MenuStage/SubViewport")
	if sv == null:
		return false
	active_haunt = kind
	last_haunt_triggered = kind
	_haunt_elapsed = 0.0
	var model_path := ""
	match kind:
		&"ceiling_crawler":
			model_path = "res://assets/models_v4/monsters_rigged/MON_02_CrawlerAnomaly_Rigged.glb"
			_haunt_dur = 4.4
		&"red_eyeless_flash":
			model_path = "res://assets/models_v4/monsters_rigged/MON_04_MimicTwisted_Rigged.glb"
			_haunt_dur = 0.62
		&"doorway_peek":
			model_path = "res://assets/models_v4/monsters_rigged/MON_01_TheDrowned_Rigged.glb"
			_haunt_dur = 3.4
		_:
			active_haunt = &""
			return false
	var packed := load(model_path) as PackedScene
	if packed == null:
		active_haunt = &""
		return false
	_haunt_node = Node3D.new()
	_haunt_node.name = "MenuHauntEntity"
	sv.add_child(_haunt_node)
	var inst := packed.instantiate() as Node3D
	_haunt_node.add_child(inst)
	var sd := get_node_or_null("/root/ShaderDirector")
	if sd != null:
		sd.apply_psx_to_tree(inst)
	var ap := inst.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap != null and not ap.get_animation_list().is_empty():
		ap.play(ap.get_animation_list()[0])
	_haunt_light = OmniLight3D.new()
	_haunt_node.add_child(_haunt_light)
	if kind == &"ceiling_crawler":
		_haunt_node.position = Vector3(-1.35, 2.58, -3.75)
		_haunt_node.rotation_degrees = Vector3(0.0, 90.0, 180.0)
		_haunt_node.scale = Vector3(0.88, 0.88, 0.88)
		_haunt_light.light_color = Color(0.55, 0.82, 0.72)
		_haunt_light.light_energy = 0.95
		_haunt_light.omni_range = 3.0
		_haunt_light.position = Vector3(0.0, 0.55, 0.45)
	elif kind == &"red_eyeless_flash":
		_haunt_node.position = Vector3(0.18, 0.14, -3.85)
		_haunt_node.rotation.y = PI
		_haunt_light.light_color = Color(1.0, 0.08, 0.06)
		_haunt_light.light_energy = 4.6
		_haunt_light.omni_range = 3.4
		_haunt_light.position = Vector3(0.0, 1.05, 0.55)
		var audio := get_node_or_null("/root/AudioSynth")
		if audio != null:
			audio.play_sfx_varied(&"tube_flicker", -11.0, 0.78, 0.92)
	elif kind == &"doorway_peek":
		_haunt_node.position = Vector3(0.76, 0.0, -2.52)
		_haunt_node.rotation.y = PI
		_haunt_light.light_color = Color(0.58, 0.84, 0.92)
		_haunt_light.light_energy = 1.35
		_haunt_light.omni_range = 2.6
		_haunt_light.position = Vector3(-0.32, 1.38, 0.45)
	return true


func _update_menu_hauntings(delta: float) -> void:
	if active_haunt == &"":
		_haunt_timer -= delta
		if _haunt_timer <= 0.0:
			var pool: Array[StringName] = [&"ceiling_crawler", &"red_eyeless_flash", &"doorway_peek"]
			pool.erase(last_haunt_triggered)
			trigger_haunt(pool[_rng.randi_range(0, pool.size() - 1)])
			_haunt_timer = _rng.randf_range(12.5, 19.5)
		return
	_haunt_elapsed += delta
	var r := clampf(_haunt_elapsed / maxf(_haunt_dur, 0.01), 0.0, 1.0)
	if _haunt_node != null and is_instance_valid(_haunt_node):
		if active_haunt == &"ceiling_crawler":
			_haunt_node.position.x = lerpf(-1.35, 1.42, r)
			_haunt_node.position.z = lerpf(-3.85, -3.10, r)
			_haunt_node.position.y = 2.58 + sin(_haunt_elapsed * 9.0) * 0.04
		elif active_haunt == &"red_eyeless_flash":
			var flash_on := (_haunt_elapsed < 0.24) or (_haunt_elapsed > 0.34 and _haunt_elapsed < 0.56)
			_haunt_node.visible = flash_on
			if _menu_light != null:
				_menu_light.light_color = Color(0.98, 0.09, 0.08, 1.0) if flash_on else Color(0.18, 0.22, 0.20, 1.0)
				_menu_light.light_energy = 2.35 if flash_on else 0.08
		elif active_haunt == &"doorway_peek":
			var px := lerpf(0.78, 0.34, clampf(r / 0.35, 0.0, 1.0)) if r < 0.35 else (0.34 if r < 0.74 else lerpf(0.34, 0.80, (r - 0.74) / 0.26))
			_haunt_node.position.x = px
	if _haunt_elapsed >= _haunt_dur:
		_clear_haunt()


func _clear_haunt() -> void:
	active_haunt = &""
	if _haunt_node != null and is_instance_valid(_haunt_node):
		_haunt_node.queue_free()
	_haunt_node = null
	_haunt_light = null
	if _menu_light != null:
		_menu_light.light_color = Color(0.64, 0.86, 0.76, 1.0)


func _launch(mode: StringName, fast: bool) -> void:
	var sd := get_node_or_null("/root/ShaderDirector")
	if sd != null:
		sd.fast_test_mode = fast
	var gs := get_node_or_null("/root/GameState")
	if gs != null:
		gs.play_cold_open = not fast
		gs.start_shift(mode)
	get_tree().change_scene_to_file("res://scenes/apartment_shift.tscn")
