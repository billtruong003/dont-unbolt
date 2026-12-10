class_name MainMenu
extends Control

@onready var _record_label: Label = %RecordLabel
@onready var _vol_slider: HSlider = %VolSlider
@onready var _sens_slider: HSlider = %SensSlider


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var gs := get_node_or_null("/root/GameState")
	if gs != null:
		var best: float = gs.load_best_record()
		_record_label.text = "Kỷ lục Vô Tận: %.1f giờ" % best

	%BtnStandard.pressed.connect(func() -> void: _launch(&"standard", false))
	%BtnFullMoon.pressed.connect(func() -> void: _launch(&"full_moon", false))
	%BtnEndless.pressed.connect(func() -> void: _launch(&"endless", false))
	%BtnFastTest.pressed.connect(func() -> void: _launch(&"standard", true))
	%BtnQuit.pressed.connect(func() -> void: get_tree().quit())

	_vol_slider.value_changed.connect(func(v: float) -> void:
		var audio := get_node_or_null("/root/AudioSynth")
		if audio != null:
			audio.set_master_volume(v)
	)
	_sens_slider.value_changed.connect(func(_v: float) -> void: pass)


func _launch(mode: StringName, fast: bool) -> void:
	var sd := get_node_or_null("/root/ShaderDirector")
	if sd != null:
		sd.fast_test_mode = fast
	var gs := get_node_or_null("/root/GameState")
	if gs != null:
		gs.start_shift(mode)
	get_tree().change_scene_to_file("res://scenes/apartment_shift.tscn")
