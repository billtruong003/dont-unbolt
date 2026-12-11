class_name SfxCaptionsUi
extends PanelContainer

const CAPTIONS := {
	&"door_knock": &"SFX_CAPTION_KNOCK", &"phone_ring": &"SFX_CAPTION_PHONE",
	&"breaker_clunk": &"SFX_CAPTION_BREAKER", &"wooden_moktak": &"SFX_CAPTION_INCENSE",
	&"iron_door_creak": &"SFX_CAPTION_CREAK", &"puddle_bubble": &"SFX_CAPTION_PUDDLE",
	&"radio_static": &"SFX_CAPTION_STATIC", &"wet_footstep": &"SFX_CAPTION_STEPS",
}
const CAPTION_SEC: float = 2.6
var _label: Label = null
var _active: StringName = &""
var _remaining: float = 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	offset_left = 24.0
	offset_right = 320.0
	offset_top = -122.0
	offset_bottom = -80.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.03, 0.03, 0.035, 0.86)
	style.set_content_margin_all(8.0)
	add_theme_stylebox_override("panel", style)
	_label = Label.new()
	SketchUi.style_retro_label(_label, 14, Color(0.96, 0.91, 0.78), 2)
	add_child(_label)
	visible = false
	var audio := get_node_or_null("/root/AudioSynth")
	if audio != null:
		audio.sound_played.connect(show_caption)
	var bus := get_node_or_null("/root/EventBus")
	if bus != null:
		bus.locale_changed.connect(func(_lang: StringName) -> void: _refresh_text())


func show_caption(clip: StringName) -> void:
	if not CAPTIONS.has(clip) or not _enabled():
		return
	_active = CAPTIONS[clip]
	_remaining = CAPTION_SEC
	visible = true
	_refresh_text()


func _enabled() -> bool:
	var gs := get_node_or_null("/root/GameState")
	return gs != null and gs.shift_active and gs.user_sfx_captions


func _refresh_text() -> void:
	var loc := get_node_or_null("/root/Loc")
	if loc != null and not _active.is_empty():
		_label.text = loc.t(_active)


func _process(delta: float) -> void:
	if _remaining <= 0.0:
		return
	_remaining = maxf(0.0, _remaining - delta)
	visible = _remaining > 0.0 and _enabled()
