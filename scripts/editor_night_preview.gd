@tool
class_name EditorNightPreview
extends Node3D

const PSX_SHADER_PATH := "res://shaders/psx_surface.gdshader"
const BLENDER_PREVIEW_LIGHT_PREFIX := "HLight_"

@export var preview_night_in_editor: bool = true:
	set(value):
		preview_night_in_editor = value
		if Engine.is_editor_hint():
			refresh_editor_wysiwyg()

@export var override_shirt_tint: Color = Color(1.0, 1.0, 1.0, 0.0):
	set(value):
		override_shirt_tint = value
		if Engine.is_editor_hint():
			refresh_editor_wysiwyg()

@export var override_hair_tint: Color = Color(1.0, 1.0, 1.0, 0.0):
	set(value):
		override_hair_tint = value
		if Engine.is_editor_hint():
			refresh_editor_wysiwyg()


func _ready() -> void:
	if Engine.is_editor_hint() and preview_night_in_editor:
		call_deferred("refresh_editor_wysiwyg")


func refresh_editor_wysiwyg(target_root: Node = null) -> int:
	var root_node: Node = target_root
	if root_node == null:
		root_node = get_parent() if get_parent() != null else self
	if root_node == null:
		return 0
	var hidden_lights := _set_blender_lights_hidden(root_node, preview_night_in_editor)
	var converted := 0
	if preview_night_in_editor and DisplayServer.get_name() != "headless":
		var sh := load(PSX_SHADER_PATH) as Shader
		if sh != null:
			converted = PsxMaterialApplier.apply_recursive(root_node, sh)
			if override_shirt_tint.a > 0.01 or override_hair_tint.a > 0.01:
				_apply_artist_tint_overrides(root_node)
	return hidden_lights + converted


func _set_blender_lights_hidden(node: Node, hide_flag: bool) -> int:
	var count: int = 0
	for ch in node.get_children():
		if ch is Node3D and ch.name.begins_with(BLENDER_PREVIEW_LIGHT_PREFIX):
			(ch as Node3D).visible = not hide_flag
			count += 1
		count += _set_blender_lights_hidden(ch, hide_flag)
	return count


func _apply_artist_tint_overrides(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			for i in range(mi.mesh.get_surface_count()):
				var sm := mi.get_surface_override_material(i) as ShaderMaterial
				var src := mi.mesh.surface_get_material(i)
				if sm != null and src != null:
					var tag := src.resource_name.to_lower()
					if override_hair_tint.a > 0.01 and tag.contains("hair"):
						sm.set_shader_parameter("albedo_color", Color(override_hair_tint.r, override_hair_tint.g, override_hair_tint.b, 1.0))
					elif override_shirt_tint.a > 0.01 and (tag.contains("shirt") or tag.contains("raglan") or tag.contains("tshirt")):
						sm.set_shader_parameter("albedo_color", Color(override_shirt_tint.r, override_shirt_tint.g, override_shirt_tint.b, 1.0))
	for ch in node.get_children():
		_apply_artist_tint_overrides(ch)
