extends Node

const PSX_SURFACE_SHADER_PATH := "res://shaders/psx_surface.gdshader"
const DEBUG_PANEL_SCENE_PATH := "res://scenes/ui/shader_debug_panel.tscn"

var snap_enabled: bool = true
var affine_blend: float = 0.08
var post_enabled: bool = true
var dither_strength: float = 0.30
var gamma_val: float = 1.0
var resolution_preset: int = 2
var fast_test_mode: bool = false
var current_madness_haze: float = 0.0

var _viewport_container: SubViewportContainer = null
var _drowsy_rect: ColorRect = null
var _blood_rect: ColorRect = null
var _debug_panel: Control = null
var _psx_shader: Shader = null


func _ready() -> void:
	_psx_shader = load(PSX_SURFACE_SHADER_PATH) as Shader
	_apply_globals()
	var eb := get_node_or_null("/root/EventBus")
	if eb != null and eb.has_signal("locale_changed"):
		eb.locale_changed.connect(func(lang: StringName) -> void:
			var tree := get_tree()
			if tree != null and tree.current_scene != null:
				PsxMaterialApplier.apply_locale_textures(tree.current_scene, lang)
		)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("debug_panel"):
		toggle_debug_panel()
		get_viewport().set_input_as_handled()


func register_stage(vc: SubViewportContainer, drowsy: ColorRect = null, blood: ColorRect = null) -> void:
	_viewport_container = vc
	_drowsy_rect = drowsy
	_blood_rect = blood
	apply_resolution_preset(resolution_preset)
	set_post_enabled(post_enabled)
	set_dither_strength(dither_strength)
	var gs := get_node_or_null("/root/GameState")
	if gs != null:
		set_gamma(float(gs.user_gamma))


func apply_psx_to_tree(root: Node) -> int:
	if _psx_shader == null:
		_psx_shader = load(PSX_SURFACE_SHADER_PATH) as Shader
	return PsxMaterialApplier.apply_recursive(root, _psx_shader)


func set_snap_enabled(enabled: bool) -> void:
	snap_enabled = enabled
	_apply_globals()


func set_affine_blend(val: float) -> void:
	affine_blend = clampf(val, 0.0, 1.0)
	_apply_globals()


func set_post_enabled(enabled: bool) -> void:
	post_enabled = enabled
	if _viewport_container != null and _viewport_container.material is ShaderMaterial:
		(_viewport_container.material as ShaderMaterial).set_shader_parameter("post_enabled", enabled)


func set_dither_strength(val: float) -> void:
	dither_strength = clampf(val, 0.0, 2.0)
	if _viewport_container != null and _viewport_container.material is ShaderMaterial:
		(_viewport_container.material as ShaderMaterial).set_shader_parameter("dither_strength", dither_strength)


func set_gamma(val: float) -> void:
	gamma_val = clampf(val, 0.75, 1.40)
	if _viewport_container != null and _viewport_container.material is ShaderMaterial:
		(_viewport_container.material as ShaderMaterial).set_shader_parameter("gamma_val", gamma_val)


func apply_resolution_preset(preset_idx: int) -> void:
	resolution_preset = clampi(preset_idx, 0, 3)
	var shrinks: Array[int] = [4, 3, 2, 1]
	var snap_res: Array[Vector2] = [Vector2(240, 135), Vector2(320, 180), Vector2(360, 202), Vector2(640, 360)]
	RenderingServer.global_shader_parameter_set("psx_snap_resolution", snap_res[resolution_preset])
	if _viewport_container != null:
		_viewport_container.stretch_shrink = shrinks[resolution_preset]
		if _viewport_container.material is ShaderMaterial:
			(_viewport_container.material as ShaderMaterial).set_shader_parameter("pixel_grid_scale", float(shrinks[resolution_preset]))


func set_drowsy_fx(vignette: float, blink: float, smoke: float) -> void:
	if _drowsy_rect != null and _drowsy_rect.material is ShaderMaterial:
		var mat := _drowsy_rect.material as ShaderMaterial
		mat.set_shader_parameter("vignette_amount", clampf(vignette, 0.0, 1.0))
		mat.set_shader_parameter("blink_close", clampf(blink, 0.0, 1.0))
		mat.set_shader_parameter("smoke_obscure", clampf(smoke, 0.0, 1.0))


func set_madness_fx(amount: float) -> void:
	current_madness_haze = clampf(amount, 0.0, 1.0)
	if _drowsy_rect != null and _drowsy_rect.material is ShaderMaterial:
		(_drowsy_rect.material as ShaderMaterial).set_shader_parameter("madness_haze", current_madness_haze)


func set_blood_fx(progress: float, chroma: float) -> void:
	if _blood_rect != null and _blood_rect.material is ShaderMaterial:
		var mat := _blood_rect.material as ShaderMaterial
		mat.set_shader_parameter("blood_progress", clampf(progress, 0.0, 1.0))
		mat.set_shader_parameter("chroma_burst", clampf(chroma, 0.0, 1.0))


func toggle_debug_panel() -> void:
	if _debug_panel == null or not is_instance_valid(_debug_panel):
		var packed := load(DEBUG_PANEL_SCENE_PATH) as PackedScene
		if packed == null:
			return
		var canvas := CanvasLayer.new()
		canvas.layer = 99
		_debug_panel = packed.instantiate() as Control
		canvas.add_child(_debug_panel)
		get_tree().root.add_child(canvas)
		_debug_panel.visible = true
	else:
		_debug_panel.visible = not _debug_panel.visible


func _apply_globals() -> void:
	RenderingServer.global_shader_parameter_set("psx_snap_enabled", snap_enabled)
	RenderingServer.global_shader_parameter_set("psx_affine_blend", affine_blend)
