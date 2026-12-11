class_name PsxMaterialApplier
extends RefCounted

static var _default_grain_tex: ImageTexture = null


static func _get_active_lang() -> StringName:
	var loop := Engine.get_main_loop()
	if loop is SceneTree:
		var loc := (loop as SceneTree).root.get_node_or_null("Loc")
		if loc != null and "lang" in loc:
			return loc.lang as StringName
	return &"vi"


static func resolve_locale_texture(tex: Texture2D, lang: StringName) -> Texture2D:
	if tex == null or tex.resource_path.is_empty():
		return tex
	var p: String = tex.resource_path
	var base_p: String = p.substr(0, p.length() - 7) + ".png" if p.ends_with("_EN.png") else p
	if lang == &"en":
		var en_p: String = base_p.get_basename() + "_EN.png"
		if ResourceLoader.exists(en_p):
			var en_tex := load(en_p) as Texture2D
			if en_tex != null:
				return en_tex
	elif p != base_p and ResourceLoader.exists(base_p):
		var vi_tex := load(base_p) as Texture2D
		if vi_tex != null:
			return vi_tex
	return tex


static func apply_locale_textures(root: Node, lang: StringName) -> int:
	if root == null:
		return 0
	var swapped: int = 0
	if root is MeshInstance3D:
		var mi := root as MeshInstance3D
		if mi.mesh != null:
			for i in range(mi.mesh.get_surface_count()):
				var mat: Material = mi.get_surface_override_material(i)
				if mat == null:
					mat = mi.mesh.surface_get_material(i)
				if mat is ShaderMaterial:
					var sm := mat as ShaderMaterial
					var cur := sm.get_shader_parameter("albedo_tex") as Texture2D
					var next_t := resolve_locale_texture(cur, lang)
					if next_t != null and next_t != cur:
						sm.set_shader_parameter("albedo_tex", next_t)
						swapped += 1
				elif mat is StandardMaterial3D:
					var std := mat as StandardMaterial3D
					var next_std := resolve_locale_texture(std.albedo_texture, lang)
					if next_std != null and next_std != std.albedo_texture:
						var dup := std.duplicate() as StandardMaterial3D
						dup.albedo_texture = next_std
						mi.set_surface_override_material(i, dup)
						swapped += 1
	for child in root.get_children():
		swapped += apply_locale_textures(child, lang)
	return swapped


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
	if DisplayServer.get_name() == "headless" and mi.skin != null:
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
			if check_std.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
				continue
			if check_std.emission_enabled and check_std.albedo_texture == null:
				continue

		var sm := ShaderMaterial.new()
		sm.shader = psx_shader
		var tex_w := 32
		var is_char_surface := false
		sm.set_shader_parameter("albedo_tex", _get_grain_tex())
		if src_mat is StandardMaterial3D:
			var std := src_mat as StandardMaterial3D
			var tex_path := ""
			if std.albedo_texture != null:
				var loc_tex := resolve_locale_texture(std.albedo_texture, _get_active_lang())
				sm.set_shader_parameter("albedo_tex", loc_tex)
				tex_w = loc_tex.get_width()
				tex_path = loc_tex.resource_path
			var tag := (std.resource_name + " " + tex_path).to_lower()
			is_char_surface = tag.contains("npc_") or tag.contains("mon_")
			var tint := _resolve_character_tint(tag, std.albedo_color)
			sm.set_shader_parameter("albedo_color", tint)
			if tag.contains("pinpointeyes") or tag.contains("redeye"):
				sm.set_shader_parameter("emission_tex", _get_grain_tex())
				sm.set_shader_parameter("emission_energy", 1.8)
			elif std.emission_enabled:
				sm.set_shader_parameter("emission_energy", std.emission_energy_multiplier)
				if std.emission_texture != null:
					sm.set_shader_parameter("emission_tex", std.emission_texture)
				elif std.albedo_texture != null:
					sm.set_shader_parameter("emission_tex", std.albedo_texture)
			if std.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or tag.contains("hair_01_rgba"):
				var cut := std.alpha_scissor_threshold if std.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR else 0.35
				sm.set_shader_parameter("alpha_scissor_threshold", cut)

		if tex_w >= 900 or is_char_surface:
			sm.set_shader_parameter("texel_snap_size", 0.0)
		elif tex_w <= 64 and max_extent >= 3.0 and (mi.name.contains("Floor") or mi.get_parent().name.contains("Floor")):
			sm.set_shader_parameter("uv_scale", Vector2(2.0, 2.0))
		elif tex_w >= 384:
			sm.set_shader_parameter("texel_snap_size", 192.0)

		mi.set_surface_override_material(i, sm)
		converted += 1
	return converted


static func _resolve_character_tint(tag: String, base_col: Color) -> Color:
	if not tag.contains("npc_") and not tag.contains("mon_"):
		return base_col
	# If GLB already exported a custom non-white baseColorFactor (e.g. Prop_ShakerNeon, Prop_RedBand), keep it!
	if absf(base_col.r - 1.0) > 0.04 or absf(base_col.g - 1.0) > 0.04 or absf(base_col.b - 1.0) > 0.04:
		return base_col

	# 1. Hair (npc_hair_01_rgba is untinted platinum greyscale [237,237,237])
	if tag.contains("hair"):
		if tag.contains("dinam"):
			return Color(0.42, 0.43, 0.46, 1.0) # Salt-and-pepper elder silver-grey
		if tag.contains("chutu"):
			return Color(0.18, 0.17, 0.17, 1.0) # Middle-aged pepper-charcoal
		if tag.contains("mon_"):
			return Color(0.05, 0.055, 0.06, 1.0) # Wet matted horror black
		return Color(0.08, 0.07, 0.06, 1.0) # Natural Vietnamese jet-black hair

	# 2. Skin (balance strong linear red channel in npc_body textures toward natural Vietnamese olive-beige)
	if tag.contains("npc_body_"):
		if tag.contains("chutu"):
			return Color(0.82, 0.88, 0.90, 1.0)
		return Color(0.86, 0.94, 0.98, 1.0)

	# 3. Untinted *_bw_c clothing, caps, and backpacks per Vietnamese resident
	if tag.contains("dinam"):
		if tag.contains("raglan"):
			return Color(0.46, 0.56, 0.52, 1.0) # Elder pastel jade-teal ao ba ba home blouse
	elif tag.contains("hoanggymer"):
		if tag.contains("tshirt"):
			return Color(0.18, 0.24, 0.32, 1.0) # Charcoal-navy athletic tee
		if tag.contains("breeches"):
			return Color(0.15, 0.16, 0.19, 1.0) # Dark gym track pants
	elif tag.contains("chilan"):
		if tag.contains("raglan"):
			return Color(0.76, 0.15, 0.16, 1.0) # Crimson Red blouse (matches CH-3 & RULE_NO_RED_2AM!)
		if tag.contains("skirt"):
			return Color(0.14, 0.16, 0.23, 1.0) # Dark navy office skirt
		if tag.contains("shoe"):
			return Color(0.16, 0.12, 0.11, 1.0)
	elif tag.contains("anhhaushipper"):
		if tag.contains("shirtrolled"):
			return Color(0.13, 0.48, 0.28, 1.0) # Vietnamese ride/food shipper emerald jacket
		if tag.contains("cap"):
			return Color(0.11, 0.38, 0.22, 1.0) # Matching dark green shipper cap
		if tag.contains("backpack"):
			return Color(0.56, 0.32, 0.14, 1.0) # Warm brown-orange thermal delivery pack
	elif tag.contains("chutuxeom"):
		if tag.contains("shirtrolled"):
			return Color(0.35, 0.39, 0.24, 1.0) # Traditional Saigon Xe Om faded army-olive shirt
		if tag.contains("cap"):
			return Color(0.26, 0.30, 0.19, 1.0) # Worn olive-drab driver cap
		if tag.contains("pants_02"):
			return Color(0.21, 0.19, 0.17, 1.0) # Dark brown-charcoal trousers
	elif tag.contains("emminhsinhvien"):
		if tag.contains("raglan"):
			return Color(0.22, 0.40, 0.54, 1.0) # Vintage petrol-blue student raglan
		if tag.contains("backpack"):
			return Color(0.18, 0.20, 0.19, 1.0) # Dark charcoal canvas backpack & straps
	elif tag.contains("sinhvienbachkhoa"):
		if tag.contains("hust_longbao") or tag.contains("raglan"):
			return Color(0.84, 0.82, 0.80, 1.0) # Keep HUST red/cream jacket natural without white sleeve glare
		if tag.contains("backpack"):
			return Color(0.13, 0.15, 0.20, 1.0) # Dark navy laptop backpack & shoulder straps

	return base_col
