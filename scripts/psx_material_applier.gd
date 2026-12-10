class_name PsxMaterialApplier
extends RefCounted

static var _default_grain_tex: ImageTexture = null


static func _get_grain_tex() -> ImageTexture:
	if _default_grain_tex == null:
		var img: Image = Image.create(32, 32, false, Image.FORMAT_RGBA8)
		var rng := RandomNumberGenerator.new()
		rng.seed = 40499
		for y in range(32):
			for x in range(32):
				var v := rng.randf_range(0.88, 1.0)
				img.set_pixel(x, y, Color(v, v, v, 1.0))
		img.generate_mipmaps()
		_default_grain_tex = ImageTexture.create_from_image(img)
	return _default_grain_tex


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
	if mi.material_override is ShaderMaterial:
		return 0
	var mesh_aabb := mesh.get_aabb()
	var max_extent := maxf(mesh_aabb.size.x, maxf(mesh_aabb.size.y, mesh_aabb.size.z))
	var converted: int = 0
	for i in range(mesh.get_surface_count()):
		var src_mat: Material = mi.get_surface_override_material(i)
		if src_mat == null:
			src_mat = mesh.surface_get_material(i)
		if src_mat is ShaderMaterial:
			continue
		if src_mat is StandardMaterial3D:
			var check_std := src_mat as StandardMaterial3D
			# Keep unshaded/emissive indicator LEDs & glowing pupils intact
			if check_std.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
				continue
			if check_std.emission_enabled and check_std.albedo_texture == null:
				continue

		var sm := ShaderMaterial.new()
		sm.shader = psx_shader
		var tex_w := 32
		sm.set_shader_parameter("albedo_tex", _get_grain_tex())
		if src_mat is StandardMaterial3D:
			var std := src_mat as StandardMaterial3D
			if std.albedo_texture != null:
				sm.set_shader_parameter("albedo_tex", std.albedo_texture)
				tex_w = std.albedo_texture.get_width()
			sm.set_shader_parameter("albedo_color", std.albedo_color)
			if std.emission_enabled:
				sm.set_shader_parameter("emission_energy", std.emission_energy_multiplier)
				if std.emission_texture != null:
					sm.set_shader_parameter("emission_tex", std.emission_texture)
				elif std.albedo_texture != null:
					sm.set_shader_parameter("emission_tex", std.albedo_texture)
			if std.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				var cut := std.alpha_scissor_threshold if std.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR else 0.35
				sm.set_shader_parameter("alpha_scissor_threshold", cut)

		# V4 1024x1024 pre-dithered pixel atlases use 1:1 nearest texels (0.0 snap);
		# mid-res single-object textures (384..899px) snap to 192; tiny 64px tiles repeat 2x2.
		if tex_w >= 900:
			sm.set_shader_parameter("texel_snap_size", 0.0)
			sm.set_shader_parameter("filter_nearest_mipmap", true)
		elif tex_w <= 64 and max_extent >= 3.0 and (mi.name.contains("Floor") or mi.get_parent().name.contains("Floor")):
			sm.set_shader_parameter("uv_scale", Vector2(2.0, 2.0))
		elif tex_w >= 384:
			sm.set_shader_parameter("texel_snap_size", 192.0)

		mi.set_surface_override_material(i, sm)
		converted += 1
	return converted
