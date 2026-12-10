class_name PsxMaterialApplier
extends RefCounted

static var _default_white_tex: ImageTexture = null


static func _get_white_tex() -> ImageTexture:
	if _default_white_tex == null:
		var img: Image = Image.create(2, 2, false, Image.FORMAT_RGBA8)
		img.fill(Color.WHITE)
		_default_white_tex = ImageTexture.create_from_image(img)
	return _default_white_tex


static func apply_recursive(root: Node, psx_shader: Shader) -> int:
	if root == null or psx_shader == null:
		return 0
	var count: int = 0
	if root is MeshInstance3D:
		count += _convert_mesh_instance(root as MeshInstance3D, psx_shader)
	for child in root.get_children():
		count += apply_recursive(child, psx_shader)
	return count


static func _convert_mesh_instance(mi: MeshInstance3D, psx_shader: Shader) -> int:
	var mesh: Mesh = mi.mesh
	if mesh == null:
		return 0
	var converted: int = 0
	for i in range(mesh.get_surface_count()):
		var src_mat: Material = mi.get_surface_override_material(i)
		if src_mat == null:
			src_mat = mesh.surface_get_material(i)
		if src_mat is ShaderMaterial:
			continue
		var sm := ShaderMaterial.new()
		sm.shader = psx_shader
		sm.set_shader_parameter("albedo_tex", _get_white_tex())
		if src_mat is StandardMaterial3D:
			var std := src_mat as StandardMaterial3D
			if std.albedo_texture != null:
				sm.set_shader_parameter("albedo_tex", std.albedo_texture)
			sm.set_shader_parameter("albedo_color", std.albedo_color)
			if std.emission_enabled:
				sm.set_shader_parameter("emission_energy", std.emission_energy_multiplier)
				if std.emission_texture != null:
					sm.set_shader_parameter("emission_tex", std.emission_texture)
				elif std.albedo_texture != null:
					sm.set_shader_parameter("emission_tex", std.albedo_texture)
			if std.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
				sm.set_shader_parameter("alpha_scissor_threshold", std.alpha_scissor_threshold)
		mi.set_surface_override_material(i, sm)
		converted += 1
	return converted
