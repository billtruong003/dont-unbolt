extends SceneTree


func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var gs := root.get_node("GameState")
	gs.start_shift(&"standard", 16001)
	gs.play_cold_open = false
	var scene := (load("res://scenes/apartment_shift.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	var world := scene.get_node("SubViewportContainer/SubViewport")
	for path: String in ["V4GroundShell", "SafeRoom/SecurityDesk", "LobbyLeft/WaterCooler", "GarageDP1/DefenseBreaker", "StairwellDP2/DefenseIncense"]:
		var group := world.get_node(path)
		var surfaces: int = 0
		for mesh: MeshInstance3D in group.find_children("*", "MeshInstance3D", true, false):
			var density: Variant = mesh.get_instance_shader_parameter("texels_per_meter")
			if density is float and is_equal_approx(density, 48.0):
				surfaces += 1
		t.assert_true(surfaces > 0, "%s has material instances targeting 48 texels per meter" % path)
	var surface := load("res://shaders/psx_surface.gdshader") as Shader
	t.assert_true(surface.code.contains("dFdx(v_world_position)") and surface.code.contains("max(density_lod, distance_lod)"),
		"Render sampling uses physical derivatives and preserves distance mip filtering")
	gs.shift_active = false
	scene.queue_free()
	await process_frame
	quit(t.finish("test_p16_texel_density"))
