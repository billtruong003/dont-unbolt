extends SceneTree


func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var player := PlayerController.new()
	root.add_child(player)
	player.set_physics_process(false)
	player.set_flashlight(true)
	t.assert_true(player.flashlight_spot.spot_angle < 25.0 and player.flashlight_spot.spot_attenuation > 1.5, "Flashlight cone is narrow with clear falloff")
	player._update_flashlight_output(0.02, 0.0)
	t.assert_true(player.flashlight_spot.light_energy >= 5.0, "Clear beam holds its focal brightness")
	player._update_flashlight_output(0.02, 0.9)
	t.assert_true(not player._is_flashlight_shining(), "High Fear can interrupt the beam")
	player._update_flashlight_output(0.18, 0.9)
	t.assert_true(player._is_flashlight_shining(), "Flashlight resumes during the same Fear state")
	var rig := Node3D.new()
	root.add_child(rig)
	var shell := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	var material := ShaderMaterial.new()
	material.shader = load("res://shaders/psx_surface.gdshader") as Shader
	mesh.material = material
	shell.mesh = mesh
	rig.add_child(shell)
	NpcActor._match_character_materials(rig)
	t.assert_eq(shell.get_instance_shader_parameter("texels_per_meter"), NpcActor.CHARACTER_TEXELS_PER_METER,
		"Character material uses the same texel density band as the environment")
	player.queue_free()
	rig.queue_free()
	await process_frame
	quit(t.finish("test_p16_flashlight_npc_tex"))
