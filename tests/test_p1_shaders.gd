extends SceneTree

func _initialize() -> void:
	var t := GdTestRunner.new()

	var shader_paths: Array[String] = [
		"res://shaders/psx_surface.gdshader",
		"res://shaders/psx_post.gdshader",
		"res://shaders/drowsy_eyelids.gdshader",
		"res://shaders/blood_threshold.gdshader",
		"res://shaders/flashlight_beam.gdshader",
	]
	for p in shader_paths:
		var s := load(p) as Shader
		t.assert_true(s != null and not s.code.is_empty(), "Shader loaded: " + p)

	var psx_shader := load("res://shaders/psx_surface.gdshader") as Shader
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	var std := StandardMaterial3D.new()
	std.albedo_color = Color(0.8, 0.4, 0.2, 1.0)
	box.material = std
	mi.mesh = box

	var converted := PsxMaterialApplier.apply_recursive(mi, psx_shader)
	t.assert_eq(converted, 1, "PsxMaterialApplier converted 1 surface")
	var mat := mi.get_surface_override_material(0)
	t.assert_true(mat is ShaderMaterial, "Override material is ShaderMaterial")
	mi.free()

	var panel_scene := load("res://scenes/ui/shader_debug_panel.tscn") as PackedScene
	t.assert_true(panel_scene != null, "shader_debug_panel.tscn loaded")

	var sd_script := load("res://autoload/ShaderDirector.gd") as GDScript
	t.assert_true(sd_script != null, "ShaderDirector.gd loaded")

	var exit_code := t.finish("test_p1_shaders")
	quit(exit_code)
