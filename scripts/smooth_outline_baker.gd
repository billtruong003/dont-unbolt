class_name SmoothOutlineBaker
extends RefCounted

static var _baked_cache: Dictionary = {}
static var last_bake_us: int = 0
static var baked_mesh_count: int = 0


static func ensure_smooth_normals(mi: MeshInstance3D) -> bool:
	if mi == null or mi.mesh == null:
		return false
	if mi.has_meta("smooth_normals_baked"):
		return true
	var src := mi.mesh
	var src_id := src.get_instance_id()
	if _baked_cache.has(src_id):
		var cached := _baked_cache[src_id] as ArrayMesh
		if cached != null:
			mi.mesh = cached
			mi.set_meta("smooth_normals_baked", true)
			return true

	var t0 := Time.get_ticks_usec()
	var dst := ArrayMesh.new()
	var surf_cnt := src.get_surface_count()
	if surf_cnt <= 0:
		return false

	for si in range(surf_cnt):
		var arrays := src.surface_get_arrays(si)
		if arrays.is_empty():
			continue
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var norms: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		if verts.is_empty() or norms.size() != verts.size():
			continue

		# Adaptive AABB-proportional spatial hash so tiny/large GLB models merge split hard edges cleanly!
		var ab := src.get_aabb()
		var cell: float = clampf(ab.get_longest_axis_size() * 0.0025, 0.0004, 0.008)
		var inv_cell: float = 1.0 / cell
		var accum: Dictionary = {}
		for i in range(verts.size()):
			var v := verts[i]
			var key := Vector3i(roundi(v.x * inv_cell), roundi(v.y * inv_cell), roundi(v.z * inv_cell))
			if accum.has(key):
				accum[key] = (accum[key] as Vector3) + norms[i]
			else:
				accum[key] = norms[i]

		var custom0 := PackedFloat32Array()
		custom0.resize(verts.size() * 4)
		for i in range(verts.size()):
			var v := verts[i]
			var key := Vector3i(roundi(v.x * inv_cell), roundi(v.y * inv_cell), roundi(v.z * inv_cell))
			var sn := (accum[key] as Vector3).normalized()
			if sn.length_squared() < 0.01:
				sn = norms[i]
			var base := i * 4
			custom0[base] = sn.x
			custom0[base + 1] = sn.y
			custom0[base + 2] = sn.z
			custom0[base + 3] = 1.0

		var new_arrays := arrays.duplicate()
		new_arrays[Mesh.ARRAY_CUSTOM0] = custom0
		var flags: int = Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
		var ptype: Mesh.PrimitiveType = (src as ArrayMesh).surface_get_primitive_type(si) if src is ArrayMesh else Mesh.PRIMITIVE_TRIANGLES
		dst.add_surface_from_arrays(ptype, new_arrays, [], {}, flags)
		var smat := src.surface_get_material(si)
		if smat == null:
			smat = mi.get_surface_override_material(si)
		if smat == null:
			smat = StandardMaterial3D.new()
		dst.surface_set_material(dst.get_surface_count() - 1, smat)

	if dst.get_surface_count() == 0:
		return false

	var saved_ov: Array[Material] = []
	for si in range(surf_cnt):
		saved_ov.append(mi.get_surface_override_material(si))
	_baked_cache[src_id] = dst
	if DisplayServer.get_name() != "headless":
		mi.mesh = dst
		for si in range(mini(saved_ov.size(), dst.get_surface_count())):
			if saved_ov[si] != null:
				mi.set_surface_override_material(si, saved_ov[si])
	mi.set_meta("smooth_normals_baked", true)
	last_bake_us = Time.get_ticks_usec() - t0
	baked_mesh_count = _baked_cache.size()
	return true
