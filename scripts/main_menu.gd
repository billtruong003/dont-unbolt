class_name MainMenu
extends Control

@onready var _record_label: Label = %RecordLabel
@onready var _vol_slider: HSlider = %VolSlider
@onready var _sens_slider: HSlider = %SensSlider
@onready var _gamma_slider: HSlider = get_node_or_null("%GammaSlider")
@onready var _cam_clock: Label = get_node_or_null("%CamClockLabel")
@onready var _menu_light: OmniLight3D = get_node_or_null("MenuStage/SubViewport/MenuHallLight")

var _t: float = 0.0


func _ready() -> void:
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
	var gs := get_node_or_null("/root/GameState")
	if gs != null:
		var best: float = gs.load_best_record()
		_record_label.text = "Kỷ lục Ca Vô Tận: %.1f giờ" % best
		_vol_slider.value = float(gs.user_master_vol)
		_sens_slider.value = clampf(float(gs.user_mouse_sens) / 0.0022, 0.3, 2.2)
		if _gamma_slider != null:
			_gamma_slider.value = float(gs.user_gamma)

	%BtnStandard.pressed.connect(func() -> void: _launch(&"standard", false))
	%BtnFullMoon.pressed.connect(func() -> void: _launch(&"full_moon", false))
	%BtnEndless.pressed.connect(func() -> void: _launch(&"endless", false))
	%BtnFastTest.pressed.connect(func() -> void: _launch(&"standard", true))
	%BtnQuit.pressed.connect(func() -> void: get_tree().quit())

	_vol_slider.value_changed.connect(func(v: float) -> void:
		var audio := get_node_or_null("/root/AudioSynth")
		if audio != null:
			audio.set_master_volume(v)
		if gs != null:
			gs.user_master_vol = v
			gs.save_settings()
	)
	_sens_slider.value_changed.connect(func(v: float) -> void:
		if gs != null:
			gs.set_mouse_sensitivity(v)
	)
	if _gamma_slider != null:
		_gamma_slider.value_changed.connect(func(v: float) -> void:
			if gs != null:
				gs.set_gamma(v)
		)


func _process(delta: float) -> void:
	if DisplayServer.get_name() != "headless" and Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_t += delta
	if _menu_light != null:
		var flick := (sin(_t * 17.0) + sin(_t * 31.0)) < -1.65
		_menu_light.light_energy = 0.18 if flick else 1.35
	if _cam_clock != null:
		var sec := int(floorf(_t)) % 60
		var blink_dot := "●" if int(_t * 2.0) % 2 == 0 else "○"
		_cam_clock.text = "CAM-02 [HÀNH LANG TRỆT]   %s REC   23:58:%02d" % [blink_dot, sec]


func _launch(mode: StringName, fast: bool) -> void:
	var sd := get_node_or_null("/root/ShaderDirector")
	if sd != null:
		sd.fast_test_mode = fast
	var gs := get_node_or_null("/root/GameState")
	if gs != null:
		gs.play_cold_open = not fast
		gs.start_shift(mode)
	get_tree().change_scene_to_file("res://scenes/apartment_shift.tscn")
