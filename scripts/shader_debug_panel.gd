extends PanelContainer

@onready var _fps_label: Label = %FpsLabel
@onready var _snap_chk: CheckBox = %SnapCheck
@onready var _affine_chk: CheckBox = %AffineCheck
@onready var _post_chk: CheckBox = %PostCheck
@onready var _dither_chk: CheckBox = %DitherCheck
@onready var _res_opt: OptionButton = %ResOption
@onready var _fast_chk: CheckBox = %FastTestCheck


func _ready() -> void:
	_snap_chk.button_pressed = ShaderDirector.snap_enabled
	_affine_chk.button_pressed = ShaderDirector.affine_blend > 0.1
	_post_chk.button_pressed = ShaderDirector.post_enabled
	_dither_chk.button_pressed = ShaderDirector.dither_strength > 0.1
	_fast_chk.button_pressed = ShaderDirector.fast_test_mode

	_res_opt.clear()
	_res_opt.add_item("320x180 (4x)", 0)
	_res_opt.add_item("426x240 (3x)", 1)
	_res_opt.add_item("640x360 (2x)", 2)
	_res_opt.add_item("Native (1x)", 3)
	_res_opt.selected = ShaderDirector.resolution_preset

	_snap_chk.toggled.connect(func(on: bool) -> void: ShaderDirector.set_snap_enabled(on))
	_affine_chk.toggled.connect(func(on: bool) -> void: ShaderDirector.set_affine_blend(0.65 if on else 0.0))
	_post_chk.toggled.connect(func(on: bool) -> void: ShaderDirector.set_post_enabled(on))
	_dither_chk.toggled.connect(func(on: bool) -> void: ShaderDirector.set_dither_strength(0.85 if on else 0.0))
	_res_opt.item_selected.connect(func(idx: int) -> void: ShaderDirector.apply_resolution_preset(idx))
	_fast_chk.toggled.connect(func(on: bool) -> void: ShaderDirector.fast_test_mode = on)

	%BtnPreviewDrowsy.pressed.connect(func() -> void: ShaderDirector.set_drowsy_fx(0.8, 0.45, 0.0))
	%BtnPreviewBlood.pressed.connect(func() -> void: ShaderDirector.set_blood_fx(0.7, 0.8))
	%BtnClearFx.pressed.connect(func() -> void:
		ShaderDirector.set_drowsy_fx(0.0, 0.0, 0.0)
		ShaderDirector.set_blood_fx(0.0, 0.0)
	)


func _process(_delta: float) -> void:
	if visible:
		var fps := Engine.get_frames_per_second()
		var ms := 1000.0 / maxf(float(fps), 1.0)
		_fps_label.text = "FPS: %d (%.1f ms)" % [fps, ms]
